"""Generate credentials for a NEW isolated polyglot project. Never overwrite."""

import argparse
import os
import secrets
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        type=Path,
        default=Path(__file__).resolve().parents[1] / ".env.polyglot",
    )
    parser.add_argument(
        "--dataset",
        default="demo-v3-polyglot",
        choices=["demo-v3-polyglot", "contract-polyglot"],
    )
    args = parser.parse_args()
    with open(
        args.output, "x", opener=lambda name, flags: os.open(name, flags, 0o600)
    ) as stream:
        stream.writelines(
            f"{name}={secrets.token_hex(24)}\n"
            for name in (
                "BUCKET_PG_PASSWORD",
                "BUCKET_MONGO_PASSWORD",
                "BUCKET_GRAPH_PASSWORD",
                "BUCKET_SECRET_KEY",
                "MINIO_ROOT_PASSWORD",
                "MINIO_APP_SECRET_KEY",
                "BUCKET_REPORT_PASSWORD",
            "BUCKET_APP_PASSWORD",
            )
        )
        stream.write(
            f"MINIO_APP_ACCESS_KEY=polyglot_app\nBUCKET_DATASET={args.dataset}\n"
        )
    print(f"Created {args.output.name}; credentials not printed")


if __name__ == "__main__":
    main()
