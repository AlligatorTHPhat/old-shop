"""HTTP failure assertions for an isolated stack; no external services or payments."""

import argparse
import json
import time
from urllib.error import HTTPError
from urllib.request import urlopen


def request(path, expected=200):
    try:
        response = urlopen("http://backend:8000" + path, timeout=30)
    except HTTPError as error:
        response = error
    with response:
        body = response.read()
        assert response.code == expected, (path, response.code, expected)
        return json.loads(body) if body else None


def probe(mode):
    if mode == "ready":
        request("/health/ready")
        assert request("/health/capabilities")["graph"]["status"] == "up"
    elif mode == "graph-down":
        request("/health/ready")
        assert request("/health/capabilities")["graph"]["status"] == "down"
        request("/api/v1/images/search?q=alphaonly", 503)
        # Mongo projection must continue while graph is unavailable.
        from app.buckets.db import one, transaction
        from app.services.mongo import get_database

        with transaction() as core:
            fid = one(
                core,
                "INSERT INTO system_feedback(guest_email,subject,content) "
                "VALUES('probe@example.com','Probe','Synthetic outage probe') RETURNING feedback_id",
            )["feedback_id"]
        deadline = time.monotonic() + 40
        while not get_database().contact_messages.find_one({"feedback_id": fid}):
            if time.monotonic() > deadline:
                raise AssertionError("Mongo delivery stopped with graph outage")
            time.sleep(1)
    elif mode == "minio-down":
        assert request("/health/ready", 503)["minio"] == "down"
    elif mode == "mongo-down":
        assert request("/health/ready", 503)["mongo"] == "down"
        request("/api/v1/images/search?q=alphaonly", 503)
    elif mode == "site-down":
        assert request("/health/ready", 503)["catalogue_sites"] == "down"
        from fastapi import HTTPException

        from app.buckets.db import one, transaction

        try:
            with transaction() as core:
                one(core, "SELECT count(*) FROM bucket_reporting.product")
        except HTTPException as error:
            assert error.status_code == 503
        else:
            raise AssertionError("FDW reported complete data with an unavailable site")
    elif mode == "worker-down":
        from app.buckets.db import execute, transaction

        with transaction() as core:
            execute(
                core, "UPDATE bucket_worker_state SET updated_at=now()-interval '3 minutes' WHERE name='projection'"
            )
        request("/health/ready")
        assert request("/health/capabilities")["worker"]["status"] == "down"
    elif mode == "core-down":
        assert request("/health/ready", 503)["database"] == "down"
    return {"probe": mode, "result": "PASS"}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "mode", choices=["ready", "graph-down", "minio-down", "mongo-down", "site-down", "worker-down", "core-down"]
    )
    print(json.dumps(probe(parser.parse_args().mode)))
