"""Read-only reconstruction/ownership/media/graph verifier for a bucket seed run."""

import argparse
import hashlib
import json

from app.buckets.db import one, rows, transaction
from app.core.config import settings
from app.services.allocation import load_contract
from app.services.mongo import get_database
from app.services.storage import get_storage, validate_path
from etl.transform import comparable


def verify(include_graph=False, run_id=None):
    contract = load_contract()
    with transaction() as core:
        run = one(core, "SELECT * FROM seed_runs WHERE run_id=%s", (run_id,)) if run_id else None
        if run_id and not run:
            raise ValueError("Unknown seed run")
        mapping = {row["bucket_id"]: row for row in rows(core, "SELECT * FROM bucket_assignment")}
        sites = rows(core, "SELECT site_id FROM site_registry WHERE active")
        directory = rows(core, "SELECT * FROM catalogue_directory WHERE lifecycle='active'")
        invalid_order = one(
            core,
            'SELECT count(*) AS count FROM "order" o JOIN contact_info c USING(contact_id) '
            "WHERE c.user_id<>o.buyer_id OR o.final_amount<>o.total_amount-o.discount_amount+o.shipping_fee",
        )["count"]
        self_buys = one(
            core,
            'SELECT count(*) AS count FROM order_detail d JOIN "order" o USING(order_id) '
            "JOIN catalogue_directory p ON p.product_id=d.product_id WHERE p.seller_id=o.buyer_id",
        )["count"]
    seen, images, errors, counts = set(), set(), [], {}
    storage = get_storage()
    checked_media = {}
    seed_images = {}
    seed_videos = {}
    if run:
        from seeding.generate import generate

        dataset = generate(run["plan"]["profile"], run["plan"]["scale"])
        with transaction() as core:
            bindings = {
                (r["entity"], r["logical_key"]): r["global_id"]
                for r in rows(core, "SELECT * FROM seed_entities WHERE dataset_id=%s", (run["dataset_id"],))
            }
        seed_images = {bindings[("image", str(r["image_id"]))]: r for r in dataset["images"]}
        seed_videos = {r["video_url"]: r for r in dataset.get("videos", [])}

    def check_media(url, expected=None):
        path = validate_path(url.removeprefix("/media/"))
        if path not in checked_media:
            try:
                checked_media[path] = {**storage.stat(path), "sha256": storage.checksum(path)}
            except Exception:
                checked_media[path] = None
                errors.append(f"missing_or_unavailable_media:{path}")
        actual = checked_media[path]
        if (
            expected
            and actual
            and any(actual[key] != expected[key] for key in ("sha256", "size_bytes", "content_type"))
        ):
            errors.append(f"media_content_mismatch:{path}")

    if invalid_order or self_buys:
        errors.append("invalid_order_business_contract")
    for site in sites:
        sid = site["site_id"]
        with transaction(sid) as connection:
            active = rows(
                connection, "SELECT p.* FROM product p JOIN bucket_lease l USING(bucket_id) WHERE l.state='active'"
            )
            counts[sid] = len(active)
            for product in active:
                pid = product["product_id"]
                if pid in seen or contract.bucket_for_seller(product["seller_id"]) != product["bucket_id"]:
                    errors.append(f"duplicate_or_wrong_owner:{pid}")
                seen.add(pid)
                assignment = mapping[product["bucket_id"]]
                if assignment["owner_site_id"] != sid or assignment["state"] != "active":
                    errors.append(f"mapping_drift:{pid}")
                for image in rows(connection, "SELECT * FROM product_image WHERE product_id=%s", (pid,)):
                    if image["image_id"] in images:
                        errors.append("duplicate_image")
                    images.add(image["image_id"])
                    check_media(image["image_url"], seed_images.get(image["image_id"]))
                if product.get("video_url", "") and product["video_url"].startswith("/media/"):
                    check_media(product["video_url"], seed_videos.get(product["video_url"]))
                from app.buckets import catalogue
                from app.buckets.documents import product_document
                from etl.load import pg_fields

                document = get_database().product_details.find_one({"product_id": pid})
                expected_product = product_document(catalogue.get(pid, public=False, include_deleted=True))
                fields = pg_fields("product_details", expected_product)
                if document is None or any(
                    comparable(document.get(k)) != comparable(v) for k, v in fields.items() if k != "etl"
                ):
                    errors.append(f"mongo_content_mismatch:{pid}")
    if seen != {row["product_id"] for row in directory}:
        errors.append("directory_reconstruction_mismatch")
    mongo_ids = {doc["product_id"] for doc in get_database().product_details.find({}, {"product_id": 1})}
    if mongo_ids != seen:
        errors.append("mongo_reconstruction_mismatch")
    from app.buckets.documents import BucketSource
    from etl.extract import SOURCES
    from etl.load import pg_fields, selector
    from etl.pipelines.documents import project

    core_documents = {}
    with BucketSource() as source:
        for entity, (_, _, collection) in SOURCES.items():
            if entity == "product":
                continue
            core_documents[collection] = 0
            for key in source.keys(entity):
                expected_doc = project(source, entity, key, None)
                if expected_doc is None:
                    continue
                actual_doc = get_database()[collection].find_one(selector(entity, key, expected_doc))
                fields = pg_fields(collection, expected_doc)
                if actual_doc is None or any(
                    comparable(actual_doc.get(k)) != comparable(v) for k, v in fields.items() if k != "etl"
                ):
                    errors.append(f"mongo_core_content_mismatch:{entity}:{key['id']}")
                core_documents[collection] += 1
    graph_counts = None
    if run:
        with transaction() as core:
            ledger = rows(core, "SELECT entity,global_id FROM seed_entities WHERE dataset_id=%s", (run["dataset_id"],))
            expected = {}
            for entry in ledger:
                expected.setdefault(entry["entity"], set()).add(entry["global_id"])
            actual = {"product": seen, "image": images}
            for entity, table, column in [
                ("user", "user_core", "user_id"),
                ("order", '"order"', "order_id"),
                ("order_detail", "order_detail", "order_detail_id"),
                ("review", "review", "review_id"),
            ]:
                actual[entity] = {row[column] for row in rows(core, f"SELECT {column} FROM {table}")}
        if any(not identifiers.issubset(actual[entity]) for entity, identifiers in expected.items()):
            errors.append("seed_entity_missing")
    if include_graph:
        from app.services.neo4j import driver, namespace

        record = (
            driver()
            .execute_query(
                "CYPHER 5 MATCH(p:Product) WHERE p.namespace=$namespace RETURN collect(p.product_id) AS ids",
                namespace=namespace(),
                database_=settings.NEO4J_DATABASE,
            )
            .records[0]
        )
        if set(record["ids"]) != seen:
            errors.append("graph_reconstruction_mismatch")
        graph_counts = len(record["ids"])
        graph_images = (
            driver()
            .execute_query(
                "CYPHER 5 MATCH(i:Image) WHERE i.namespace=$namespace AND i.deleted=false "
                "RETURN collect(i.image_id) AS ids",
                namespace=namespace(),
                database_=settings.NEO4J_DATABASE,
            )
            .records[0]["ids"]
        )
        if set(graph_images) != images:
            errors.append("graph_image_reconstruction_mismatch")
        annotations = {
            doc["product_id"]: doc
            for doc in get_database().product_details.find(
                {}, {"image_metadata": 1, "metadata_revision": 1, "product_id": 1}
            )
        }
        graph_rows = (
            driver()
            .execute_query(
                (
                    "CYPHER 5 MATCH(p:Product)-[:HAS_IMAGE]->(i:Image) WHERE p.namespace=$namespace AND "
                    "i.deleted=false RETURN p.product_id AS product_id,p.metadata_revision AS "
                    "revision,i.image_id AS image_id,i.caption AS caption,i.description AS description"
                ),
                namespace=namespace(),
                database_=settings.NEO4J_DATABASE,
            )
            .records
        )
        for row in graph_rows:
            doc = annotations.get(row["product_id"], {})
            metadata = next((item for item in doc.get("image_metadata", []) if item["image_id"] == row["image_id"]), {})
            if row["revision"] != doc.get("metadata_revision", 0) or any(
                row[k] != metadata.get(k) for k in ("caption", "description")
            ):
                errors.append(f"graph_metadata_mismatch:{row['image_id']}")
    return dict(
        ok=not errors,
        errors=errors,
        sites=counts,
        products=len(seen),
        images=len(images),
        graph_products=graph_counts,
        media_objects=len(checked_media),
        storage_backend=settings.STORAGE_BACKEND,
        core_documents=core_documents,
        run_id=str(run["run_id"]) if run else None,
        id_checksum=hashlib.sha256(json.dumps(sorted(seen)).encode()).hexdigest(),
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--run-id")
    parser.add_argument("--include-graph", action="store_true")
    args = parser.parse_args()
    result = verify(args.include_graph, args.run_id)
    print(json.dumps(result))
    raise SystemExit(0 if result["ok"] else 1)
