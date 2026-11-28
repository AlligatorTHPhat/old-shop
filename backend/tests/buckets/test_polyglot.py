"""Integration against the isolated bucket + MinIO + Mongo + Neo4j stack."""

import os
import uuid

import psycopg2
import pytest
from fastapi.testclient import TestClient
from sqlalchemy.engine import make_url

from app.buckets import catalogue, projection
from app.buckets.db import execute, one, product_route, rows, transaction
from app.buckets.documents import core_incremental, product_document
from app.buckets.maintenance import cleanup
from app.core.config import settings
from app.main import app
from app.services.mongo import get_database
from app.services.storage import get_storage
from tests.buckets.test_buckets_integration import uid

pytestmark = pytest.mark.skipif(
    not settings.BUCKET_MODE or settings.STORAGE_BACKEND != "minio", reason="Requires the isolated MinIO bucket stack"
)


def test_seed_video_is_served_from_minio_and_json_normalization_is_shared():
    with transaction() as core:
        pids = [
            r["product_id"]
            for r in rows(core, "SELECT product_id FROM catalogue_directory ORDER BY product_id LIMIT 20")
        ]
    product = next(p for p in (catalogue.get(pid, public=False) for pid in pids) if p.get("video_url"))
    doc = product_document(product)
    assert doc["dimensions"] == {"length": 20.0, "width": 10.0, "height": 5.0, "unit": "cm"}
    assert doc["condition"]["grade"] == product["condition_rating"]
    assert doc["video_url"] == product["video_url"]
    with TestClient(app) as client:
        head = client.head(product["video_url"])
        assert head.status_code == 200
        assert head.headers["content-type"] == "video/mp4"
        part = client.get(product["video_url"], headers={"Range": "bytes=0-31"})
        assert part.status_code == 206 and len(part.content) == 32


def test_core_contact_read_model_updates_and_preserves_attachments():
    with transaction() as core:
        row = one(
            core,
            (
                "INSERT INTO system_feedback(user_id,subject,content) VALUES(%s,'Test','Private "
                "message') RETURNING feedback_id"
            ),
            (uid(4),),
        )
    fid = row["feedback_id"]
    for _ in range(20):
        core_incremental(1000)
        if get_database().contact_messages.find_one({"feedback_id": fid}):
            break
    doc = get_database().contact_messages.find_one({"feedback_id": fid})
    assert doc and doc["content"] == "Message retained in PostgreSQL"
    get_database().contact_messages.update_one({"feedback_id": fid}, {"$set": {"attachments": []}})
    with transaction() as core:
        execute(core, "UPDATE system_feedback SET status=1 WHERE feedback_id=%s", (fid,))
    core_incremental(1000)
    assert get_database().contact_messages.find_one({"feedback_id": fid})["status"] == 1


def test_cleanup_checks_other_owner_sites_before_deleting_shared_object():
    storage = get_storage()
    path = f"products/polyglot-test/{uuid.uuid4().hex}.jpg"
    storage.put(path, b"shared fixture")
    first = catalogue.create(
        uid(3), dict(category_id=1, title="Shared object one", price=100000, quantity=1, status=1), str(uuid.uuid4())
    )
    with transaction() as core:
        seller = one(
            core,
            (
                "SELECT d.seller_id FROM catalogue_directory d JOIN bucket_assignment b "
                "USING(bucket_id) WHERE b.owner_site_id<>%s LIMIT 1"
            ),
            (product_route(first["product_id"]).site_id,),
        )["seller_id"]
    second = catalogue.create(
        seller, dict(category_id=1, title="Shared object two", price=100000, quantity=1, status=1), str(uuid.uuid4())
    )
    assert product_route(first["product_id"]).site_id != product_route(second["product_id"]).site_id
    for p in (first, second):
        catalogue.add_images(p["product_id"], [f"/media/{path}"])
        projection.mongo_product(catalogue.get(p["product_id"]))
    for p in (first, second):
        image = catalogue.get(p["product_id"])["product_images"][0]
        catalogue.delete_image(p["product_id"], image["image_id"])
        for _ in range(2):
            projection.incremental(1000)
        if p is first:
            assert storage.stat(path)["size_bytes"] == len(b"shared fixture")
    cleanup(1000)
    from fastapi import HTTPException

    with pytest.raises(HTTPException) as error:
        storage.stat(path)
    assert error.value.status_code == 404
    for p in (first, second):
        catalogue.update(p["product_id"], {"is_deleted": True})


def test_fdw_matches_directory_and_reporter_cannot_write():
    from scripts.bucket_fdw import configure

    configure()
    with transaction() as core:
        expected = one(core, "SELECT count(*) AS n FROM catalogue_directory WHERE lifecycle='active'")["n"]
        assert one(core, "SELECT count(*) AS n FROM bucket_reporting.product")["n"] == expected
    url = make_url(settings.DATABASE_URL).set(
        drivername="postgresql", username="bucket_reporter", password=os.environ["BUCKET_REPORT_PASSWORD"]
    )
    with psycopg2.connect(url.render_as_string(hide_password=False)) as reader, reader.cursor() as cursor:
        cursor.execute("SELECT count(*) FROM bucket_reporting.product")
        assert cursor.fetchone()[0] == expected
        cursor.execute("SELECT has_table_privilege(current_user,'bucket_reporting.product','DELETE')")
        assert cursor.fetchone()[0] is False
        with pytest.raises(psycopg2.errors.InsufficientPrivilege):
            cursor.execute("UPDATE public.user_core SET username=username WHERE false")


def test_graph_outage_does_not_block_mongo_delivery(monkeypatch):
    from app.services import neo4j

    class UnavailableGraph:
        def verify_connectivity(self):
            raise ConnectionError("Injected graph outage")

    product = catalogue.create(
        uid(3), dict(category_id=1, title="Graph outage fixture", price=100000, quantity=1, status=1), str(uuid.uuid4())
    )
    with monkeypatch.context() as patch:
        patch.setattr(neo4j, "driver", UnavailableGraph)
        result = projection.incremental(1000)
        assert result["failed"] >= 1
        assert get_database().product_details.find_one({"product_id": product["product_id"]})
        route = product_route(product["product_id"])
        with transaction(route.site_id) as site:
            assert one(
                site,
                "SELECT 1 FROM app_delivery d JOIN app_event e USING(event_id) "
                "WHERE e.entity='product' AND e.entity_id=%s AND d.target='graph' AND d.status='pending'",
                (product["product_id"],),
            )
    catalogue.update(product["product_id"], {"is_deleted": True})


def test_core_log_composite_keys_and_violation_projection():
    with transaction() as core:
        log = one(
            core,
            "INSERT INTO system_log(user_id,action) VALUES(%s,'POLYGLOT_FIRST') RETURNING log_id,created_at",
            (uid(4),),
        )
        execute(
            core,
            "INSERT INTO system_log(log_id,user_id,action,created_at) "
            "VALUES(%s,%s,'POLYGLOT_SECOND',%s+interval '1 second')",
            (log["log_id"], uid(4), log["created_at"]),
        )
        violation = one(
            core,
            "INSERT INTO violation_log(user_id,reason,action_taken) "
            "VALUES(%s,'Private fixture','WARN') RETURNING log_id",
            (uid(4),),
        )
    for _ in range(20):
        core_incremental(1000)
        if get_database().system_logs.count_documents({"log_id": log["log_id"]}) == 2:
            break
    assert get_database().system_logs.count_documents({"log_id": log["log_id"]}) == 2
    assert (
        get_database().violation_logs.find_one({"log_id": violation["log_id"]})["reason"]
        == "Violation details retained in PostgreSQL"
    )


def test_hard_deleted_review_is_removed_from_graph_and_tombstoned_in_mongo():
    from app.services import neo4j
    from app.services.allocation import Allocator

    product = catalogue.create(
        uid(3),
        dict(category_id=1, title="Review deletion fixture", price=100000, quantity=1, status=1),
        str(uuid.uuid4()),
    )
    projection.mongo_product(product)
    neo4j.catalogue(product)
    with transaction() as core:
        rid = Allocator(core).allocate_ids("review")[0]
        execute(
            core,
            "INSERT INTO review(review_id,product_id,buyer_id,rating) VALUES(%s,%s,%s,5)",
            (rid, product["product_id"], uid(4)),
        )
    projection.process_event(None, "review", rid, "mongo")
    projection.process_event(None, "review", rid, "graph")
    with transaction() as core:
        execute(core, "DELETE FROM review WHERE review_id=%s", (rid,))
    projection.process_event(None, "review", rid, "mongo")
    projection.process_event(None, "review", rid, "graph")
    assert get_database().reviews.find_one({"review_id": rid})["deleted"] is True
    record = (
        neo4j.driver()
        .execute_query(
            "MATCH(r:Review {key:$key}) RETURN count(r) AS n",
            key=neo4j.key("review", rid),
            database_=settings.NEO4J_DATABASE,
        )
        .records[0]
    )
    assert record["n"] == 0
    catalogue.update(product["product_id"], {"is_deleted": True})


def test_metadata_ack_checks_exact_image_ids_when_count_is_unchanged():
    from app.schemas.catalog import ImageMetadataInput
    from app.services import image_metadata, neo4j

    product = catalogue.create(
        uid(3),
        dict(category_id=1, title="Image membership fixture", price=100000, quantity=1, status=1),
        str(uuid.uuid4()),
    )
    pid = product["product_id"]
    catalogue.add_images(pid, [f"/media/products/{uuid.uuid4().hex}.jpg"])
    old = catalogue.get(pid)
    projection.mongo_product(old)
    neo4j.catalogue(old)
    catalogue.delete_image(pid, old["product_images"][0]["image_id"])
    catalogue.add_images(pid, [f"/media/products/{uuid.uuid4().hex}.jpg"])
    current = catalogue.get(pid)
    projection.mongo_product(current)
    image_metadata.replace(
        pid, [ImageMetadataInput(image_id=current["product_images"][0]["image_id"], caption="Exact membership")]
    )
    doc = get_database().product_details.find_one({"product_id": pid})
    assert neo4j.metadata(current, doc) is False
    assert get_database().product_details.find_one({"product_id": pid})["graph_pending_revision"] is not None
    neo4j.catalogue(current)
    projection.metadata_pending(10000)
    assert get_database().product_details.find_one({"product_id": pid})["graph_pending_revision"] is None
    catalogue.delete_image(pid, current["product_images"][0]["image_id"])
    catalogue.update(pid, {"is_deleted": True})
