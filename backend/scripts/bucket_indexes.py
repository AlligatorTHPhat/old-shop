"""Read-only index inventory/verification for every active bucket site and graph."""

import argparse
import json

from app.buckets.db import one, rows, transaction
from app.core.config import settings
from app.services.index_config import DATABASE_DIR, IndexCatalog, load_catalog
from app.services.index_mongo import plan_mongo
from app.services.index_postgres import plan_postgres
from app.services.mongo import get_database


def verify(explain=False):
    base = load_catalog()
    extra = load_catalog(DATABASE_DIR / "indexing/bucket.json")
    snapshot = load_catalog(DATABASE_DIR / f"indexing/snapshots/{extra.revision}.json")
    if snapshot.digest() != extra.digest():
        raise ValueError("Bucket index catalog changed without a release snapshot")
    with transaction() as core:
        sites = [None] + [
            r["site_id"] for r in rows(core, "SELECT site_id FROM site_registry WHERE active ORDER BY site_id")
        ]
    reports = {}
    for sid in sites:
        selected = [i for i in base.postgresql if sid is None or i.table in ("product", "product_image")]
        selected += [
            i
            for i in extra.postgresql
            if (sid is None and i.name != "product_bucket_date")
            or (sid is not None and i.table != "catalogue_directory")
        ]
        catalog = IndexCatalog(schema_version=1, revision=extra.revision, postgresql=selected, mongodb=[])
        with transaction(sid) as connection:
            report = plan_postgres(connection, catalog)
            binding = one(
                connection, "SELECT sha256,base_sha256 FROM bucket_index_release WHERE revision=%s", (extra.revision,)
            )
            report["catalog_binding"] = (
                "matched"
                if binding and binding["sha256"] == extra.digest() and binding["base_sha256"] == base.digest()
                else "conflict"
            )
            if explain and sid is not None:
                report["query_plan"] = rows(
                    connection,
                    (
                        "EXPLAIN (ANALYZE,BUFFERS,FORMAT JSON) SELECT product_id FROM product WHERE NOT "
                        "is_deleted AND bucket_id=ANY(%s) ORDER BY created_at DESC,product_id LIMIT 20"
                    ),
                    (list(range(256)),),
                )[0]
        reports[sid or "core"] = report
    mongo_catalog = IndexCatalog(
        schema_version=1, revision=extra.revision, postgresql=[], mongodb=[*base.mongodb, *extra.mongodb]
    )
    reports["mongo"] = plan_mongo(get_database(), mongo_catalog)
    graph = {"result": "disabled"}
    if settings.GRAPH_ENABLED:
        from app.services.neo4j import driver

        indexes = [
            dict(r)
            for r in driver()
            .execute_query(
                "SHOW INDEXES YIELD name,state,type,labelsOrTypes,properties,options "
                "RETURN name,state,type,labelsOrTypes,properties,options",
                # Driver returns engine metadata; no application document values are read.
                database_=settings.NEO4J_DATABASE,
            )
            .records
        ]
        expected = {
            "bucket_user_key",
            "bucket_product_key",
            "bucket_image_key",
            "bucket_category_key",
            "bucket_order_key",
            "bucket_orderitem_key",
            "bucket_review_key",
            "image_metadata_text",
        }
        constraints = [
            dict(r)
            for r in driver()
            .execute_query(
                "SHOW CONSTRAINTS YIELD name,type,labelsOrTypes,properties RETURN name,type,labelsOrTypes,properties",
                database_=settings.NEO4J_DATABASE,
            )
            .records
        ]
        labels = {
            "bucket_user_key": "User",
            "bucket_product_key": "Product",
            "bucket_image_key": "Image",
            "bucket_category_key": "Category",
            "bucket_order_key": "Order",
            "bucket_orderitem_key": "OrderItem",
            "bucket_review_key": "Review",
        }
        constraint_map = {row["name"]: row for row in constraints}
        problems = [
            name
            for name, label in labels.items()
            if name not in constraint_map
            or constraint_map[name]["properties"] != ["key"]
            or constraint_map[name]["labelsOrTypes"] != [label]
            or constraint_map[name]["type"] not in {"UNIQUENESS", "NODE_PROPERTY_UNIQUENESS"}
        ]
        image_index = next((i for i in indexes if i["name"] == "image_metadata_text"), {})
        if image_index.get("type") != "FULLTEXT" or sorted(image_index.get("properties") or []) != [
            "search_text",
            "search_text_folded",
        ]:
            problems.append("image_metadata_text_definition")
        if (
            image_index.get("labelsOrTypes") != ["Image"]
            or image_index.get("options", {}).get("indexConfig", {}).get("fulltext.analyzer")
            != "standard-no-stop-words"
        ):
            problems.append("image_metadata_text_analyzer_or_label")
        graph = {
            "result": "PASS"
            if not problems and expected.issubset({i["name"] for i in indexes if i["state"] == "ONLINE"})
            else "FAIL",
            "indexes": indexes,
            "constraints": constraints,
            "problems": problems,
        }
    ok = (
        all(
            all(i["status"] == "matched" for i in r["indexes"]) and r.get("catalog_binding", "matched") == "matched"
            for r in reports.values()
        )
        and graph["result"] != "FAIL"
    )
    return {"result": "PASS" if ok else "FAIL", "read_only": True, "scopes": reports, "neo4j": graph}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--explain", action="store_true")
    result = verify(parser.parse_args().explain)
    print(json.dumps(result, default=str))
    raise SystemExit(0 if result["result"] == "PASS" else 1)
