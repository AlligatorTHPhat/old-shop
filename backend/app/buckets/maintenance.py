"""Cross-site media cleanup and bounded worker health, without filesystem assumptions."""

from datetime import UTC, datetime

from app.buckets.db import execute, one, pool, rows, transaction
from app.core.config import settings
from app.services.mongo import get_database
from app.services.storage import delete_media


def sources():
    with transaction() as core:
        return [None] + [
            r["site_id"] for r in rows(core, "SELECT site_id FROM site_registry WHERE active ORDER BY site_id")
        ]


def heartbeat():
    with transaction() as core:
        execute(
            core,
            (
                "INSERT INTO bucket_worker_state(name) VALUES('projection') ON CONFLICT(name) DO "
                "UPDATE SET updated_at=now()"
            ),
        )


def health():
    with transaction() as core:
        row = one(core, "SELECT updated_at FROM bucket_worker_state WHERE name='projection'")
    age = (datetime.now(UTC) - row["updated_at"]).total_seconds() if row else None
    return {
        "status": "up" if age is not None and age < settings.BUCKET_WORKER_MAX_AGE_SECONDS else "down",
        "age_seconds": age,
    }


def referenced(url, all_sources):
    for source in all_sources:
        with transaction(source) as connection:
            # Retained/frozen copies are references too: favor retention over premature deletion.
            if one(connection, "SELECT 1 FROM product_image WHERE image_url=%s LIMIT 1", (url,)):
                return True
            if one(connection, "SELECT 1 FROM product WHERE video_url=%s LIMIT 1", (url,)):
                return True
            if one(connection, "SELECT 1 FROM user_profile WHERE avatar_url=%s LIMIT 1", (url,)):
                return True
            if one(connection, "SELECT 1 FROM app_delivery WHERE target='mongo' AND status<>'done' LIMIT 1"):
                return True
    path = url.removeprefix("/media/")
    return bool(
        get_database().product_details.find_one(
            {"deleted": False, "$or": [{"images.key": path}, {"video_url": url}]}, {"_id": 1}
        )
    )


def cleanup(limit=100):
    lock = pool().getconn()
    try:
        if not one(lock, "SELECT pg_try_advisory_lock(7363196020) AS acquired")["acquired"]:
            return {"deleted": 0, "deferred": 1, "errors": 0}
        lock.commit()
        return _cleanup(limit)
    finally:
        lock.rollback()
        execute(lock, "SELECT pg_advisory_unlock(7363196020)")
        lock.commit()
        pool().putconn(lock)


def _cleanup(limit):
    result = {"deleted": 0, "deferred": 0, "errors": 0}
    all_sources = sources()
    for source in all_sources:
        with transaction(source) as connection:
            pending = rows(
                connection,
                (
                    "SELECT * FROM media_deletions WHERE status='pending' AND available_at<=now() ORDER BY "
                    "deletion_id LIMIT %s"
                ),
                (limit,),
            )
        for item in pending:
            try:
                if referenced(item["url_path"], all_sources):
                    result["deferred"] += 1
                    continue
                delete_media(item["url_path"])
                with transaction(source) as connection:
                    execute(
                        connection,
                        (
                            "UPDATE media_deletions SET status='done',processed_at=now(),last_error_code=NULL "
                            "WHERE deletion_id=%s"
                        ),
                        (item["deletion_id"],),
                    )
                result["deleted"] += 1
            except Exception:
                with transaction(source) as connection:
                    execute(
                        connection,
                        (
                            "UPDATE media_deletions SET attempts=attempts+1,available_at=now()+interval '60 "
                            "seconds',last_error_code='cleanup_unavailable' WHERE deletion_id=%s"
                        ),
                        (item["deletion_id"],),
                    )
                result["errors"] += 1
    return result
