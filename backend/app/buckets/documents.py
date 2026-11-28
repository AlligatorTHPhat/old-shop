"""Use the legacy document contracts with bucket-aware source access."""

from datetime import UTC

from app.buckets import catalogue
from etl.extract import Source
from etl.pipelines.documents import project


class BucketSource(Source):
    def __init__(self, product=None):
        super().__init__()
        self.product = product

    def get(self, entity, key):
        if entity != "product":
            return super().get(entity, key)
        row = dict(self.product or catalogue.get(key["id"], public=False, include_deleted=True))
        row["_source_key"] = {"product_id": row["product_id"]}
        return row

    def origins(self, entity, source_key):
        if entity != "product":
            return super().origins(entity, source_key)
        from psycopg2.extras import Json

        from app.buckets.db import product_route, rows, transaction

        route = product_route(source_key["product_id"])
        with transaction(route.site_id) as site:
            return {
                r["field_name"]: (r["source_value"], r["source_zone"])
                for r in rows(
                    site,
                    "SELECT * FROM etl_time_origin WHERE source_table='product' AND source_key=%s",
                    (Json(source_key),),
                )
            }

    def images(self, product_id):
        return (
            self.product["product_images"]
            if self.product
            else catalogue.get(product_id, public=False, include_deleted=True)["product_images"]
        )

    def items(self, order_id):
        result = self.rows("SELECT * FROM order_detail WHERE order_id=%s ORDER BY order_detail_id", (order_id,))
        for item in result:
            from fastapi import HTTPException

            try:
                product = catalogue.get(item["product_id"], public=False, include_deleted=True)
            except HTTPException as error:
                if error.status_code != 404:
                    raise
                product = item.get("product_snapshot") or {}
            item.update({name: product.get(name) for name in ("title", "category_id", "seller_id")})
        return result


def product_document(product):
    with BucketSource(product) as source:
        return project(source, "product", {"id": product["product_id"]}, None)


def utc_time(value):
    return value.replace(tzinfo=UTC) if value.tzinfo is None else value.astimezone(UTC)


def mongo_entity(entity, key, source=None):
    """Core read models use shared normalization, selectors and field ownership."""
    from app.services.mongo import get_database
    from etl.extract import SOURCES
    from etl.load import pg_fields, selector
    from etl.pipelines.documents import OWNED

    if source is None:
        with BucketSource() as snapshot:
            return mongo_entity(entity, key, snapshot)
    document = project(source, entity, key, None)
    collection = get_database()[SOURCES[entity][2]]
    query = selector(entity, key, document)
    if document is None:
        if entity == "system_log":
            collection.delete_one(query)
        else:
            collection.update_one(query, {"$set": {"deleted": True}})
        return
    defaults = {name: document[name] for name in OWNED.get(SOURCES[entity][2], set())}
    defaults["_id"] = document["_id"]
    if entity == "review":
        defaults["status"] = "pending"
    collection.update_one(
        query, {"$set": pg_fields(SOURCES[entity][2], document), "$setOnInsert": defaults}, upsert=True
    )


def core_backfill():
    from etl.extract import SOURCES

    result = {}
    with BucketSource() as source:
        for entity in SOURCES:
            if entity == "product":
                continue
            count = 0
            for key in source.keys(entity):
                mongo_entity(entity, key, source)
                count += 1
            result[entity] = count
    return result


def core_incremental(limit=100):
    """Consume the existing transactional outbox, including composite log keys."""
    from psycopg2.extras import Json

    from app.buckets.db import execute, rows, transaction

    with transaction() as core:
        groups = rows(
            core,
            (
                "SELECT entity_type,entity_key,max(event_id) AS boundary FROM etl_outbox WHERE "
                "status='pending' AND available_at<=now() AND entity_type<>'product' GROUP BY "
                "entity_type,entity_key ORDER BY max(event_id) LIMIT %s"
            ),
            (limit,),
        )
    done, failed = 0, 0
    for event in groups:
        try:
            mongo_entity(event["entity_type"], event["entity_key"])
            with transaction() as core:
                execute(
                    core,
                    (
                        "UPDATE etl_outbox SET status='done',processed_at=now(),last_error_code=NULL WHERE "
                        "entity_type=%s AND entity_key=%s AND event_id<=%s"
                    ),
                    (event["entity_type"], Json(event["entity_key"]), event["boundary"]),
                )
                if event["entity_type"] == "order":
                    # Detail/payment/voucher changes may not update the order row itself.
                    execute(core, "SELECT bucket_emit('order',%s,'UPDATE')", (event["entity_key"]["id"],))
            done += 1
        except Exception as error:
            with transaction() as core:
                execute(
                    core,
                    (
                        "UPDATE etl_outbox SET attempts=attempts+1,status=CASE WHEN attempts>=4 THEN 'dead' "
                        "ELSE 'pending' END,available_at=now()+interval '15 seconds',last_error_code=%s WHERE "
                        "entity_type=%s AND entity_key=%s AND event_id<=%s AND status<>'done'"
                    ),
                    (type(error).__name__, event["entity_type"], Json(event["entity_key"]), event["boundary"]),
                )
            failed += 1
    return {"done": done, "failed": failed}
