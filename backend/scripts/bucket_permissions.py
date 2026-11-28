"""Provision DML-only application roles; run with the migration/tool credentials."""

import json
import os

from psycopg2 import sql

from app.buckets.db import execute, one, transaction
from app.buckets.maintenance import sources
from app.services.mongo import get_database


def configure():
    password = os.environ.get("BUCKET_APP_PASSWORD")
    if not password:
        raise ValueError("BUCKET_APP_PASSWORD is required")
    for source in sources():
        with transaction(source) as connection:
            if not one(connection, "SELECT 1 FROM pg_roles WHERE rolname='bucket_app'"):
                execute(connection, sql.SQL("CREATE ROLE bucket_app LOGIN PASSWORD {}").format(sql.Literal(password)))
            else:
                execute(connection, sql.SQL("ALTER ROLE bucket_app PASSWORD {}").format(sql.Literal(password)))
            execute(connection, "ALTER ROLE bucket_app NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS")
            execute(connection, "GRANT USAGE ON SCHEMA public TO bucket_app")
            execute(connection, "GRANT SELECT,INSERT,UPDATE,DELETE ON ALL TABLES IN SCHEMA public TO bucket_app")
            execute(connection, "GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA public TO bucket_app")
    database = get_database()
    command = "updateUser" if database.command("usersInfo", "polyglot_app")["users"] else "createUser"
    database.command(command, "polyglot_app", pwd=password, roles=[{"role": "readWrite", "db": database.name}])
    return {"postgres_role": "bucket_app", "mongo_role": "readWrite", "database": database.name}


if __name__ == "__main__":
    print(json.dumps(configure()))
