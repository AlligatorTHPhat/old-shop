"""Verify cloned SQL/Mongo/object storage and rebuild a separate graph generation."""

import json
import sys
from pathlib import Path

from fastapi.testclient import TestClient
from psycopg2 import sql
from sqlalchemy.engine import make_url

from app.buckets.db import execute, one, site_urls, transaction
from app.core.config import settings


def verify(report):
    if not make_url(settings.DATABASE_URL).database.startswith("bucket_restore_"):
        raise ValueError("This command only accepts cloned rehearsal databases")
    with transaction() as core:
        for sid, url in site_urls().items():
            database = make_url(url).database
            if not database.startswith("bucket_restore_"):
                raise ValueError("All owner targets must be restored databases")
            name = f"bucket_report_{sid.lower()}"
            if one(core, "SELECT 1 FROM pg_foreign_server WHERE srvname=%s", (name,)):
                execute(
                    core,
                    sql.SQL("ALTER SERVER {} OPTIONS(SET dbname {})").format(
                        sql.Identifier(name), sql.Literal(database)
                    ),
                )
    from app.buckets.projection import rebuild
    from app.main import app
    from scripts.bucket_fdw import configure
    from scripts.verify_seed import verify as verify_data

    configure()
    rebuild(settings.GRAPH_GENERATION)
    checks = verify_data(include_graph=True)
    if not checks["ok"]:
        raise ValueError(f"Restored invariants failed: {checks['errors'][:20]}")
    with TestClient(app) as client:
        assert client.get("/health/ready").status_code == 200
        response = client.get("/api/v1/products", params={"limit": 1})
        assert response.status_code == 200 and response.json()
        product = response.json()[0]
        assert client.get(f"/api/v1/products/{product['product_id']}").status_code == 200
        for key in report["media"]:
            if key.startswith("videos/"):
                part = client.get("/media/" + key, headers={"Range": "bytes=0-31"})
                assert part.status_code == 206 and len(part.content) == 32
                break
    return {"result": "PASS", "graph_generation": settings.GRAPH_GENERATION, "data": checks, "http": True}


if __name__ == "__main__":
    print(json.dumps(verify(json.loads(Path(sys.argv[1]).read_text()))))
