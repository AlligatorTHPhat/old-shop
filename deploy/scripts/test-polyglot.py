"""Build and verify an isolated polyglot stack; retain artifacts/volumes for investigation."""

import argparse
import json
import subprocess
import sys
import tempfile
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def failure_checks(run, tool):
    run("up", "-d", "--wait", "--wait-timeout", "180", "backend", "worker")
    tool("-m", "scripts.polyglot_probe", "ready")
    tool("-m", "scripts.polyglot_smoke")
    for service, mode in (
        ("neo4j", "graph-down"),
        ("minio", "minio-down"),
        ("mongo", "mongo-down"),
        ("site-b", "site-down"),
        ("worker", "worker-down"),
        ("core", "core-down"),
    ):
        run("stop", "-t", "30", service)
        try:
            tool("-m", "scripts.polyglot_probe", mode)
        finally:
            run("up", "-d", "--wait", "--wait-timeout", "180", service)
    tool("-m", "scripts.polyglot_probe", "ready")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skip-build", action="store_true")
    parser.add_argument(
        "--dataset",
        choices=["contract-polyglot", "demo-v3-polyglot"],
        default="contract-polyglot",
    )
    args = parser.parse_args()
    work = Path(tempfile.mkdtemp(prefix="oldshop-polyglot-"))
    env = work / ".env"
    subprocess.run(
        [
            sys.executable,
            str(ROOT / "deploy/scripts/prepare-polyglot-env.py"),
            "--output",
            str(env),
            "--dataset",
            args.dataset,
        ],
        check=True,
    )
    override = work / "test.yml"
    services = (
        "core",
        "site-a",
        "site-b",
        "site-c",
        "mongo",
        "neo4j",
        "minio",
        "backend",
        "frontend",
    )
    override.write_text(
        "services:\n"
        + "".join(f"  {name}:\n    ports: !reset []\n" for name in services)
    )
    project = "oldshop-polyglot-test-" + uuid.uuid4().hex[:8]
    compose = ["docker", "compose", "-p", project, "--env-file", str(env)]
    for name in (
        "docker-compose.bucket.yml",
        "docker-compose.polyglot.yml",
        "docker-compose.polyglot.dev.yml",
    ):
        compose += ["-f", str(ROOT / "deploy" / name)]
    compose += [
        "-f",
        str(override),
        "--profile",
        "tools",
        "--profile",
        "expansion",
        "--profile",
        "recovery",
        "--profile",
        "app",
    ]

    def run(*command, capture=False):
        return subprocess.run(
            [*compose, *command], check=True, text=True, capture_output=capture
        )

    def tool(*command, capture=False):
        return run("exec", "-T", "tools", "python", *command, capture=capture)

    if not args.skip_build:
        run("build", "backend")
        run("build", "tools")
    try:
        run(
            "up",
            "-d",
            "--wait",
            "--wait-timeout",
            "240",
            "core",
            "site-a",
            "site-b",
            "site-c",
            "mongo",
            "neo4j",
            "minio",
            "tools",
        )
        run("run", "--rm", "minio-init")
        tool("-m", "scripts.bucket_setup", "--sites", "A", "B", "C")
        tool("-m", "scripts.bucket_permissions")
        tool("-m", "scripts.graph", "init")
        tool(
            "-m",
            "scripts.seed",
            "plan",
            "--dataset",
            args.dataset,
            "--output",
            "/tmp/plan.json",
        )
        tool("-m", "scripts.seed", "apply", "--plan", "/tmp/plan.json")
        tool("-m", "scripts.bucket_fdw")
        tool("-m", "scripts.bucket_indexes")
        tool(
            "-m",
            "pytest",
            "-o",
            "addopts=",
            "-o",
            "cache_dir=/tmp/polyglot-pytest",
            "--confcutdir=tests/buckets",
            "tests/buckets",
            "-q",
            "--junitxml=/tmp/polyglot-tests.xml",
        )
        failure_checks(run, tool)
        run("stop", "-t", "30", "backend", "worker")
        tool("-m", "scripts.graph", "reconcile")
        tool("-m", "scripts.verify_seed", "--include-graph")
        run("up", "-d", "--wait", "--wait-timeout", "120", "restore-minio")
        run("run", "--rm", "restore-minio-init")
        tool(
            "-m",
            "scripts.bucket_backup_check",
            "--output",
            "/tmp/polyglot-restore",
            "--restore-endpoint",
            "restore-minio:9000",
        )
        run("cp", "tools:/tmp/polyglot-tests.xml", str(work / "polyglot-tests.xml"))
        print(
            json.dumps({"result": "PASS", "project": project, "artifacts": str(work)})
        )
    finally:
        # Stop only this project's containers; keep volumes and databases for diagnosis.
        subprocess.run([*compose, "stop", "-t", "30"], check=False)


if __name__ == "__main__":
    main()
