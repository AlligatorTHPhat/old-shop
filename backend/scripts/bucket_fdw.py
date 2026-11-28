"""Provision a read-only FDW reporting surface for the active bucket owners."""

import json
import os

from psycopg2 import sql
from sqlalchemy.engine import make_url

from app.buckets.db import execute, one, rows, site_urls, transaction
from app.services.allocation import load_contract


def reader(connection, password):
    if not one(connection, "SELECT 1 FROM pg_roles WHERE rolname='bucket_reporter'"):
        execute(connection, sql.SQL("CREATE ROLE bucket_reporter LOGIN PASSWORD {}").format(sql.Literal(password)))
    else:
        execute(connection, sql.SQL("ALTER ROLE bucket_reporter PASSWORD {}").format(sql.Literal(password)))
    execute(connection, "ALTER ROLE bucket_reporter SET statement_timeout='10s'")


def configure():
    password = os.environ.get("BUCKET_REPORT_PASSWORD")
    if not password:
        raise ValueError("Configure a dedicated BUCKET_REPORT_PASSWORD")
    with transaction() as core:
        sites = [r["site_id"] for r in rows(core, "SELECT site_id FROM site_registry WHERE active ORDER BY site_id")]
    for sid in sites:
        with transaction(sid) as site:
            identity = one(site, "SELECT * FROM bucket_installation")
            if identity["site_id"] != sid or identity["contract_digest"] != load_contract().digest():
                raise ValueError("Reporting site identity mismatch")
            reader(site, password)
            execute(site, "GRANT USAGE ON SCHEMA public TO bucket_reporter")
            execute(
                site,
                "GRANT SELECT ON v_bucket_product,v_bucket_report_identity,v_bucket_report_lease TO bucket_reporter",
            )
    with transaction() as core:
        execute(core, "CREATE EXTENSION IF NOT EXISTS postgres_fdw")
        execute(core, "CREATE SCHEMA IF NOT EXISTS bucket_reporting")
        execute(core, "REVOKE ALL ON SCHEMA bucket_reporting FROM PUBLIC")
        reader(core, password)
        unions = []
        identities = []
        leases = []
        for sid in sites:
            url = make_url(site_urls()[sid])
            server = f"bucket_report_{sid.lower()}"
            schema = f"bucket_report_{sid.lower()}"
            options = sql.SQL("OPTIONS(host {},port {},dbname {},connect_timeout '3')").format(
                sql.Literal(url.host), sql.Literal(str(url.port or 5432)), sql.Literal(url.database)
            )
            if not one(core, "SELECT 1 FROM pg_foreign_server WHERE srvname=%s", (server,)):
                execute(
                    core,
                    sql.SQL("CREATE SERVER {} FOREIGN DATA WRAPPER postgres_fdw ").format(sql.Identifier(server))
                    + options,
                )
            else:
                # Endpoint changes require an explicit migration, not a silent redirect.
                actual = one(core, "SELECT srvoptions FROM pg_foreign_server WHERE srvname=%s", (server,))["srvoptions"]
                required = {f"host={url.host}", f"port={url.port or 5432}", f"dbname={url.database}"}
                if not required.issubset(set(actual)):
                    raise ValueError("Reporting endpoint changed; review FDW server migration")
            execute(
                core, sql.SQL("DROP USER MAPPING IF EXISTS FOR CURRENT_USER SERVER {}").format(sql.Identifier(server))
            )
            execute(
                core,
                sql.SQL(
                    "CREATE USER MAPPING FOR CURRENT_USER SERVER {} OPTIONS(user 'bucket_reporter',password {})"
                ).format(sql.Identifier(server), sql.Literal(password)),
            )
            execute(core, sql.SQL("CREATE SCHEMA IF NOT EXISTS {}").format(sql.Identifier(schema)))
            execute(core, sql.SQL("REVOKE ALL ON SCHEMA {} FROM PUBLIC").format(sql.Identifier(schema)))
            for table in ("v_bucket_product", "v_bucket_report_identity", "v_bucket_report_lease"):
                if not one(core, "SELECT to_regclass(%s) AS relation", (f"{schema}.{table}",))["relation"]:
                    execute(
                        core,
                        sql.SQL("IMPORT FOREIGN SCHEMA public LIMIT TO({}) FROM SERVER {} INTO {}").format(
                            sql.Identifier(table), sql.Identifier(server), sql.Identifier(schema)
                        ),
                    )
            unions.append(sql.SQL("SELECT * FROM {}.v_bucket_product").format(sql.Identifier(schema)))
            identities.append(sql.SQL("SELECT * FROM {}.v_bucket_report_identity").format(sql.Identifier(schema)))
            leases.append(sql.SQL("SELECT * FROM {}.v_bucket_report_lease").format(sql.Identifier(schema)))
        execute(
            core,
            sql.SQL("""CREATE OR REPLACE FUNCTION bucket_reporting.complete() RETURNS boolean
          LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,public AS $$
          BEGIN IF EXISTS(SELECT 1 FROM public.bucket_assignment WHERE state<>'active') THEN
          RAISE EXCEPTION 'reporting_mapping_moving'; END IF;
          IF EXISTS(SELECT 1 FROM public.site_registry s CROSS JOIN public.bucket_installation c
            LEFT JOIN ({identities}) i ON i.site_id=s.site_id AND i.core_instance_id=c.instance_id
            AND i.dataset_id=c.dataset_id AND i.contract_digest=c.contract_digest
            WHERE s.active AND i.site_id IS NULL) THEN RAISE EXCEPTION 'reporting_identity_mismatch'; END IF;
          IF EXISTS(SELECT 1 FROM public.bucket_assignment b LEFT JOIN ({leases}) l
            ON l.site_id=b.owner_site_id AND l.bucket_id=b.bucket_id AND l.ownership_epoch=b.ownership_epoch
            AND l.state='active' WHERE l.bucket_id IS NULL) THEN RAISE EXCEPTION 'reporting_lease_mismatch'; END IF;
          RETURN true; END $$""").format(
                identities=sql.SQL(" UNION ALL ").join(identities), leases=sql.SQL(" UNION ALL ").join(leases)
            ),
        )
        execute(core, "REVOKE ALL ON FUNCTION bucket_reporting.complete() FROM PUBLIC")
        execute(
            core,
            sql.SQL(
                "CREATE OR REPLACE VIEW bucket_reporting.product AS SELECT p.* FROM ({}) p JOIN "
                "public.bucket_assignment b ON b.bucket_id=p.bucket_id AND b.owner_site_id=p.site_id "
                "AND b.ownership_epoch=p.ownership_epoch JOIN public.catalogue_directory d ON "
                "d.product_id=p.product_id AND d.lifecycle='active' WHERE bucket_reporting.complete()"
            ).format(sql.SQL(" UNION ALL ").join(unions)),
        )
        execute(core, "GRANT USAGE ON SCHEMA bucket_reporting TO bucket_reporter")
        execute(core, "GRANT SELECT ON bucket_reporting.product TO bucket_reporter")
        execute(core, "GRANT EXECUTE ON FUNCTION bucket_reporting.complete() TO bucket_reporter")
        count = one(core, "SELECT count(*) AS count FROM bucket_reporting.product")["count"]
    return {"read_only": True, "sites": sites, "products": count}


if __name__ == "__main__":
    print(json.dumps(configure()))
