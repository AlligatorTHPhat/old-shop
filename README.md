# OldShop — second-hand marketplace

A full-stack marketplace for second-hand goods: buyers browse and check out (COD or PayPal),
sellers list products that go through moderation, moderators handle reports and bans,
admins manage staff, vouchers and feedback. Each checkout is risk-scored before payment.

**Hướng dẫn cài và chạy đầy đủ:** [Cấu hình env, tạo DB/seed, MinIO, ETL và chạy ứng dụng](docs/HUONG_DAN_CAU_HINH_VA_CHAY_HE_THONG.md).

**Target bucket polyglot tích hợp (27/11/2026):** [runbook](docs/runbooks/polyglot.md)
và [hợp đồng seeding](database/seeding/README.md). Overlay `deploy/docker-compose.polyglot.yml`
ghép core/site, MongoDB, MinIO, Neo4j và FDW theo bucket v2; frontend riêng ở `localhost:57700`.
Target này giữ image/volume và credential riêng để kiểm chứng trước cutover. Các stack 58080/57600
bên dưới vẫn là môi trường legacy/đối chiếu; chưa chuyển dữ liệu hoặc traffic của chúng.

**Sơ đồ source hiện tại:** [ERD khái niệm, use case, DFD mức 0–1–2 và kiến trúc tổng quát](docs/diagram/polyglot/README.md)
(có ảnh PNG, vector SVG và nguồn Mermaid chỉnh sửa được).

**Chạy và kiểm thử hệ hợp nhất:** [Cấu hình, seeding, khởi động, 22 bài manual test và JSON báo cáo](docs/HUONG_DAN_CAU_HINH_SEEDING_VA_KIEM_THU_THONG_NHAT.md).

**Demo kỹ thuật A/B:** [Mongosh/EXPLAIN, cấu hình và hash index, Neo4j, move bucket hai chiều, backup/restore clone và Class Diagram JSON](docs/HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md).

**Stack:** FastAPI · SQLAlchemy · PostgreSQL (SQL-first schema, PL/pgSQL) · MongoDB · MinIO · Angular 21 · PayPal Orders API ·
scikit-learn · Google Apps Script · Docker · Caddy · Nginx · Prometheus · Grafana · Loki/Promtail ⇄ ELK ·
GitHub Actions · SonarCloud

Current data MVP (`deploy/docker-compose.distributed.yml`, one host, schema 001–006):

```mermaid
flowchart LR
  user((Browser)) --> web[Nginx / Angular]
  web -->|/api and /media| api[FastAPI]
  api -->|core / transactions / reports| pg[(PG primary)]
  api -->|attributes / tags| mongo[(Mongo replica set)]
  api -->|private image gateway| minio[(MinIO)]
  pg -->|outbox / provenance| worker[ETL worker]
  worker -->|partial upsert / majority| mongo
  worker -->|ACK / daily aggregate| pg
  worker -->|media copy / cleanup| minio
  pg -.->|async WAL / resilience profile| standby[(PG standby)]
```

The resilience profile adds two Mongo members and a PG standby on the same host. It does not
provide host fault tolerance or automatic PG promotion. Mongo8 is the default image; this local
kernel was verified with Mongo7.0.43 instead. Caddy, payment/helpdesk integrations and the
production observability stack are documented separately in [deployment](docs/deployment.md).

**Two-site PostgreSQL catalogue:** [setup and verification](docs/HUONG_DAN_CSDL_PHAN_TAN.md)
provides independent `oldshop_1` / `oldshop_2` databases, seller-based product fragments,
derived image fragments, read-only FDW, global views and an optional catalogue gateway.
The verified topology uses two virtual IPs on one Docker host. Commerce checkout and
the existing Mongo/MinIO stack remain on their existing architecture.
For two physical hosts, see the [Tailscale guide for Windows and Linux](docs/HUONG_DAN_TAILSCALE_WINDOWS_LINUX.md).

**Fragment routing/index upgrade:** [runbook](docs/runbooks/fragmentation_indexing.md)
adds validated per-site product reads, seller routing, scoped index verification and an
additive seller catalogue index (migration 008). Global catalogue reads still require both sites.

**Bucket/site, seed phân tán và Neo4j:** [hướng dẫn chạy](docs/runbooks/bucket_site_neo4j.md), [báo cáo triển khai](docs/BAO_CAO_TRIEN_KHAI_BUCKET_SITE_NEO4J.md), [kế hoạch thiết kế](docs/KE_HOACH_TAI_CAU_TRUC_SEEDING_BUCKET_SITE_NEO4J.md).

**Khởi động, triển khai hai máy A/B, reset/migration và demo đầy đủ:** [hướng dẫn thực hành tổng hợp](docs/HUONG_DAN_KHOI_DONG_TRIEN_KHAI_2_MAY_VA_DEMO_TOAN_BO.md).
adds Mongo-owned image annotations, seller editing and keyword search through the main product API.

**Day 7 handoff:** [report source](docs/report/07_report.md),
[18-slide outline and speaker notes](docs/report/07_slides.md),
[demo/rebuild instructions](docs/report/07_demo_script.md), [Q&A](docs/report/07_qa.md),
[findings and validation](docs/DAY7_FINDINGS_LOG.md). Final DBML/PUML diagrams are in
`docs/diagram/07_*`; the earlier diagrams preserve the design history.
DOCX/PDF/PPTX and the subtitled demo video are generated under `docs/report/generated/`
and included in the local release ZIP under `dist/releases/`; generated binaries are ignored by Git.
Release tag: `v0.7.0-data-upgrade` (local; no remote push).

## Features

| Area | What it does |
|---|---|
| Catalogue | Category tree, search, sorting, product pages with images and reviews, view counter |
| Cart | Stock is reserved when an item is added (row-level `SELECT … FOR UPDATE`) and released on removal |
| Checkout | COD or PayPal (sandbox), vouchers (fixed / percentage, min order, usage cap), address book |
| Fraud check | Hard limit + IsolationForest score on every order; risky PayPal checkouts are blocked or delayed |
| Seller | Multipart listing with image upload, moderation status, order handling, dashboard stats |
| Moderation | Approve/reject listings, review reports (rating 0), trust score penalties, auto-ban, violation log |
| Admin | Moderator accounts, vouchers, system feedback, revenue/user stats |
| Contact | Form → PostgreSQL → HMAC-signed relay to a Google Apps Script helpdesk sheet ([details](integrations/google-apps-script/README.md)) |
| Ops | Health/readiness probes, Prometheus metrics, JSON logs with request ids, one-command deploy and log-stack switch |

## Repository layout

```
backend/                  FastAPI service
  etl/                    outbox, transform/load, reconciliation, media cleanup and worker CLI
  app/api/                routers (v1) and dependencies (auth, role guards)
  app/core/               config, DB session, security, logging, domain enums and errors
  app/crud/               data access and business rules
  app/models/ schemas/    SQLAlchemy models, Pydantic models (split by domain)
  app/services/           PayPal, fraud scoring, mail, media storage, Apps Script relay
  scripts/init_db.py      idempotent bootstrap: create DB, load schema/seed once, copy seed images
  tests/                  integration tests against a real PostgreSQL
database/                 SQL source of truth: schema, functions/triggers, seed data, seed images
  04_migrations/          versioned migrations 001–006; checksums verified by runner
frontend/                 Angular SPA + Nginx config
integrations/google-apps-script/   contact relay (clasp project)
deploy/                   production compose files, Caddy, Prometheus, Grafana, Loki, ELK, ops scripts
docs/deployment.md        VPS runbook
docs/report/              Day 7 report, slides, demo script, Q&A and generated handoff
```

## Run locally

**Original local stack with Docker** (PostgreSQL, backend and frontend, seeded):

```bash
docker compose up --build
# shop: http://localhost:8080   API docs: http://localhost:8000/api/docs
```

For the current PG + Mongo + MinIO MVP, use the isolated
[Day 7 rehearsal](docs/report/07_demo_script.md). Persistent data-stack setup and upgrades follow
[storage provisioning](docs/design/03_json_design.md), [ETL](docs/design/05_etl.md) and
[Day 6 integration](docs/design/06_completion_plan.md). Do not rerun `init.sql` on an existing database.

**Without Docker** (hot reload):

```bash
# database
createdb oldshop && (cd database && psql -d oldshop -f init.sql)

# backend
cd backend
python -m venv .venv && . .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements-dev.txt
cp .env.example .env                               # adjust DB credentials
python -m scripts.init_db                         # validates baseline and applies migrations
uvicorn app.main:app --reload

# frontend
cd frontend && npm ci && npm start                 # http://localhost:4200
```

Seeded accounts: `admin@oldshop.com / admin123`, `mod1@oldshop.com / mod123`,
`user1@gmail.com … user11@gmail.com / user123`.

## Tests

The backend suite exercises the real API against PostgreSQL loaded with the seed data
(auth, RBAC, cart stock reservation, orders, vouchers, fraud rule, moderation, uploads, contact relay, metrics).

```bash
createdb oldshop_test && (cd database && psql -d oldshop_test -f init.sql)
cd backend
DATABASE_URL=postgresql://postgres:postgres@localhost:5432/oldshop_test python -m scripts.migrate
DATABASE_URL=postgresql://postgres:postgres@localhost:5432/oldshop_test pytest
ruff check . && ruff format --check .
```

CI runs the same steps on every push, builds the Angular app, and builds both Docker images on pull requests.

## Deployment

**Day 2 data stack (local, separate volumes/ports):** PostgreSQL + MongoDB + MinIO,
with optional replication profile. See [distribution strategy and commands](docs/design/02_distribution_strategy.md)
and [Day 2 findings](docs/DAY2_FINDINGS_LOG.md), including the MongoDB 8/kernel compatibility exception.
The local stack now has migrations 001–006, Day 6 backend/frontend and a healthy ETL worker,
following an approved maintenance rollout with backup/restore and source reconciliation.

Production runs on a single VPS with Docker Compose; see **[docs/deployment.md](docs/deployment.md)**.

- `git push` to `main` → CI → images pushed to GHCR → SSH deploy with the commit tag (rollback = redeploy an older tag)
- Caddy terminates TLS for the shop, Grafana and Kibana sub-domains
- Metrics: Prometheus scrapes the API, PostgreSQL and the host; Grafana dashboards and alert rules are provisioned
- Logs: Promtail → Loki by default; `deploy/scripts/switch-logging.sh elk` swaps in Filebeat → Elasticsearch → Kibana
  without restarting the application (both read the same Docker log files)

## Notes on design choices

- **SQL-first schema.** Tables, indexes, triggers and seed data live in `database/` and are loaded once by
  `scripts/init_db.py`; the ORM maps onto them instead of generating them. Database tuning is passed to the
  Postgres container as flags, never via `ALTER SYSTEM` from an init script.
- **Stock reservation in the cart** rather than at payment keeps the "last item" race in one place, guarded by row locks.
- **Fraud model is optional at runtime.** Artifacts are mounted into the container; without them the service falls back
  to the hard business rule so dev and CI need no binary files.
- **The Apps Script URL never reaches the browser.** The backend signs each relay with HMAC-SHA256 and a timestamp,
  since Apps Script web apps cannot read request headers.

**Day 3 MongoDB / media:** six strict document contracts, idempotent schema/index provisioning,
private MinIO buckets and LocalStorage/MinioStorage behind existing `/media/...` URLs.
See [JSON and storage design](docs/design/03_json_design.md) and
[Day 3 findings](docs/DAY3_FINDINGS_LOG.md). Run `bash deploy/scripts/test-day3.sh`
after building/provisioning the data stack; it creates a separate PostgreSQL test database.
Mongo data synchronization is implemented by the Day 5 ETL worker.

**Day 4 migrations / benchmarks:** SQL-first bootstrap now applies versioned migrations after
baseline initialization. Orders use four HASH partitions; system logs use monthly RANGE
partitions; users are stored in core/profile/secret/wallet tables with a read-only `users_full` view.
See [indexing and maintenance](docs/design/04_indexing.md), [benchmarks](docs/benchmark/README.md)
and [Day 4 findings](docs/DAY4_FINDINGS_LOG.md). Build the backend image, then run
`bash deploy/scripts/test-day4.sh` on a fresh test database. For the existing local data stack,
`bash deploy/scripts/apply-day4.sh --resilience` handles maintenance, backup/restore verification,
migration and reconciliation. Changing only the application image does not reverse a schema migration.

**Day 5 ETL (implemented, tested and deployed locally):** `backend/etl` provides six pipelines,
transactional outbox migration 005, a 60-second worker, reconciliation/retry/dead letters and
PG daily gross-item sales reports. [Design/runbook](docs/design/05_etl.md),
[findings and rollout evidence](docs/DAY5_FINDINGS_LOG.md), [PUML](docs/diagram/05_etl_flow.puml).
`bash deploy/scripts/test-day5.sh` creates isolated PG/Mongo pairs. The local rollout used
`bash deploy/scripts/apply-day5.sh --resilience`: backup/restore rehearsal, migration 005,
full ETL twice and reconciliation of all 18 original source tables before reopening services.
For an existing database, follow this maintenance runbook before starting the worker.

**Day 6 application integration (tested and deployed locally):** product detail merges public Mongo attributes/tags with current
PG data, attribute search filters before pagination, and the admin chart reads ETL daily gross
sales while preserving the existing net-revenue field. Migration 006 queues image deletion with
retry after unlinking; `/ready` aliases the existing readiness probe.
See [completion plan/contracts](docs/design/06_completion_plan.md) and
[Day 6 results and rollout status](docs/DAY6_FINDINGS_LOG.md).
`bash deploy/scripts/test-day6.sh --mongo-image mongo:7.0` tests on a disposable Compose stack,
including service outages; omit the override on a host compatible with the default Mongo8 image.
Use `bash deploy/scripts/apply-day6.sh --resilience` for an existing local stack after tests pass.
The production/VPS Compose example above remains a separate deployment; the current polyglot
MVP uses `deploy/docker-compose.distributed.yml`.
