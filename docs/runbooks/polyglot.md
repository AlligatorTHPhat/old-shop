# Vận hành bucket polyglot tích hợp

Ngày cập nhật: 27/11/2026. Target mới dùng project `oldshop-polyglot`, volume và image riêng. Các stack legacy 58080, bucket A/B 57600 và FDW v1 được giữ để đối chiếu; không trộn seed hoặc volume của chúng vào target này.

Hướng dẫn từng bước cho người chạy thử: [cấu hình, seed, startup, manual tests và JSON báo cáo](../HUONG_DAN_CAU_HINH_SEEDING_VA_KIEM_THU_THONG_NHAT.md).

## 1. Khởi tạo target mới

Chạy từ root repository:

```bash
# Chỉ chạy khi chưa có env. Script từ chối ghi đè credential.
python3 deploy/scripts/prepare-polyglot-env.py

dc() {
  docker compose --env-file deploy/.env.polyglot \
    -f deploy/docker-compose.bucket.yml \
    -f deploy/docker-compose.polyglot.yml \
    --profile app --profile tools --profile expansion --profile recovery "$@"
}

dc config --quiet
dc build backend frontend
dc build tools
dc up -d --wait --wait-timeout 240 core site-a site-b site-c mongo neo4j minio tools
dc run --rm minio-init
dc exec -T tools python -m scripts.bucket_setup --sites A B C
dc exec -T tools python -m scripts.bucket_permissions
dc exec -T tools python -m scripts.graph init
dc exec -T tools python -m scripts.seed plan --dataset demo-v3-polyglot --output /tmp/demo-plan.json
dc exec -T tools python -m scripts.seed apply --plan /tmp/demo-plan.json
dc exec -T tools python -m scripts.bucket_fdw
dc exec -T tools python -m scripts.bucket_indexes --explain
dc up -d --wait --wait-timeout 180 backend worker frontend
```

Để kiểm source local bằng image dependency có sẵn, thêm `-f deploy/docker-compose.polyglot.dev.yml` vào hàm. Overlay dev mount source chỉ đọc; bỏ overlay này khi kiểm bản đóng gói. Runtime backend/worker dùng PostgreSQL role `bucket_app` không có superuser/createdb/createrole; Mongo user `polyglot_app` chỉ có `readWrite` trên database đích. Tools giữ credential migration để setup, import và backup. Neo4j vẫn dùng credential quản trị của lab; không coi đây là cấu hình RBAC production hoàn chỉnh.

`bucket_setup` áp dụng extension theo checksum, bao gồm binding site với UUID core và release indexing. Backend từ chối kết nối owner site thuộc core/dataset khác. Trên database đã có, chạy setup trước khi nâng image và chạy `bucket_permissions` sau migration để cấp quyền cho object mới; không chạy lại `init.sql` hoặc xóa lịch sử migration.

Khi tools bị recreate, file plan trong `/tmp` có thể mất; run/ledger/manifest vẫn ở core. Đổi fingerprint phải tạo plan mới bằng tên file mới; apply cùng dataset dùng lại run ID đã có. Không seed lại để khôi phục tồn kho sau giao dịch.

## 2. Endpoint và nguồn dữ liệu

| Dịch vụ | Endpoint local |
|---|---|
| Frontend | http://localhost:57700 |
| API / Swagger | http://localhost:57780/api/docs |
| Readiness SQL/Mongo/MinIO/sites | http://localhost:57780/health/ready |
| Graph/worker capability | http://localhost:57780/health/capabilities |
| MinIO API / Console | localhost:57790 / http://localhost:57791 |
| Neo4j Browser / Bolt | http://localhost:57774 / localhost:57787 |
| Core / A / B / C | localhost:57730 / 57731 / 57732 / 57733 |

Demo: `bucket1@example.com` là admin, `bucket2@example.com` là moderator, `bucket3@example.com` là seller/customer; mật khẩu demo `BucketDemo123!`. Credential hạ tầng ở file env private, không đưa vào log/report.

PostgreSQL quyết định giá/tồn kho/membership và giao dịch. Mongo sở hữu attributes/tags/annotation. MinIO giữ byte ảnh/video sau `/media`. Neo4j giữ projection dựng lại được. Sáu read model Mongo dùng chung mapping/validator với legacy qua bucket-aware source; nội dung message nhạy cảm tiếp tục ở PostgreSQL theo hợp đồng hiện hành.

Mỗi bộ MinIO bucket của topology này phục vụ một core installation. Không gắn hai installation độc lập có quyền cleanup vào cùng bộ bucket. Chia sẻ object giữa nhiều sản phẩm/site trong cùng installation được kiểm reference trước khi xóa; retained shadow được giữ để ưu tiên tránh mất byte.

Các service ở compose này chạy trên một Docker host. Việc hỗ trợ DSN site khác không phải bằng chứng triển khai hai máy hay HA đã được nghiệm thu. Với hai máy, provision site đích bằng cùng migration/contract, cấu hình DSN admin cho tools và DSN app cho runtime, rồi kiểm lại binding, network, TLS/ACL và failure behavior trước khi chuyển traffic.

## 3. Kiểm chứng thường ngày

```bash
dc exec -T tools python -m scripts.graph status
dc exec -T tools python -m scripts.bucket_indexes
dc exec -T tools python -m scripts.verify_seed --include-graph
dc exec -T tools python -m scripts.polyglot_probe ready
```

`graph status` hiển thị delivery Mongo/graph, core outbox, metadata pending và worker heartbeat. Heartbeat quá 120 giây mặc định là down. `/health/capabilities` báo graph/worker riêng: graph lỗi không làm mọi đường SQL mất readiness. Tính năng graph và metadata bắt buộc sẽ trả lỗi phù hợp khi dependency lỗi.

```bash
# Sau khi sửa nguyên nhân lỗi:
dc exec -T tools python -m scripts.graph retry-dead

# Dừng consumer khi backfill/reconcile thủ công để tránh ACK đan xen.
dc stop -t 30 worker
dc exec -T tools python -m scripts.graph reconcile
dc exec -T tools python -m scripts.verify_seed --include-graph
dc up -d worker
```

Backfill ghi nhận event boundary trước khi đọc và chỉ ACK sự kiện đã bao phủ; sự kiện mới hơn vẫn nằm trong queue. Cleanup dùng cùng khóa điều phối với seed, kiểm reference SQL trên core/site và Mongo, có retry. Không tự quét và xóa mọi object không xuất hiện trong một bảng local.

## 4. FDW và indexing

`scripts.bucket_fdw` tạo role chỉ đọc và view `bucket_reporting.product` tại core. View hợp nhất owner site theo bucket/epoch, không đếm retained shadow. Hàm kiểm tính đầy đủ xác minh remote installation và lease; mapping đang move, identity/lease sai hoặc site mất kết nối phải báo lỗi. FDW không tạo snapshot giao dịch toàn hệ và không tham gia ghi tồn kho/checkout.

Chạy query bằng role reporting, không dùng credential backend:

```sql
SELECT count(*) FROM bucket_reporting.product;
SELECT site_id,count(*) FROM bucket_reporting.product GROUP BY site_id;
```

Endpoint FDW đổi phải có thao tác migration có kiểm soát; cấu hình thông thường từ chối redirect âm thầm. Khi thêm site, chạy lại setup/permissions/FDW để bổ sung schema và quyền.

`database/indexing/catalog.json` giữ catalog legacy; `database/indexing/bucket.json` bổ sung scope bucket và có snapshot/release binding riêng. Verifier phát hiện mọi site active, đối chiếu core/site/Mongo và trạng thái index Neo4j. Index ngoài tập quản lý vẫn được inventory; không tự drop.

`--explain` thu query plan đọc trên dataset hiện tại. Kết quả local chưa chứng minh SLA hoặc tải production; chọn ngưỡng và workload trước khi kết luận tối ưu hiệu năng.

## 5. Kiểm thử và lỗi dịch vụ

```bash
dc exec -T tools python -m pytest -o addopts= -o cache_dir=/tmp/bucket-tests \
  --confcutdir=tests/buckets tests/buckets -q
dc exec -T tools python -m scripts.bucket_regression
```

Chạy suite có mutation khi backend/worker của target thử đã dừng. Các test tạo fixture và database riêng; không chạy vào dữ liệu production. Muốn chạy trọn quy trình trên project mới, không publish port và tự dừng container sau kiểm tra:

```bash
python3 deploy/scripts/test-polyglot.py
# Đã có image dependency riêng và muốn bỏ bước build:
python3 deploy/scripts/test-polyglot.py --skip-build
```

Runner nạp `contract-polyglot`, chạy integration, smoke HTTP upload/metadata/cleanup, ngắt/phục hồi Neo4j–MinIO–Mongo–B và backup/restore. Nó giữ volume/database để điều tra; không chạy `down -v`. CI gọi cùng runner; file env nằm trong thư mục private `/tmp`, không upload cùng artifact.

## 6. Backup/restore

Đóng writer trong cửa sổ bảo trì. Dùng output directory mới cho mỗi lần:

```bash
dc stop -t 30 frontend backend worker
dc up -d --wait --wait-timeout 120 restore-minio
dc run --rm restore-minio-init
dc exec -T tools python -m scripts.graph reconcile
dc exec -T tools python -m scripts.bucket_backup_check \
  --output /tmp/restore-check-01 --restore-endpoint restore-minio:9000
dc up -d --wait backend worker frontend
```

Script dump/restore vào SQL database mới và Mongo database mới; đối chiếu count/hash, validator/index, byte media. Với endpoint restore riêng, object giữ nguyên bucket/key và được kiểm checksum; subprocess mới trỏ hoàn toàn vào các đích phục hồi, sửa DSN FDW của bản clone, rebuild graph generation riêng, rồi kiểm invariant và HTTP đọc catalogue/video. Generation nguồn và database/object nguồn được giữ nguyên.

Nếu bỏ `--restore-endpoint`, script chỉ diễn tập object vào prefix riêng trong store hiện tại; không đánh đồng với nghiệm thu ứng dụng trên store phục hồi độc lập. Bộ dump có thể chứa dữ liệu nhạy cảm và FDW mapping; giữ archive trong vị trí private, chỉ chia sẻ report đã lọc.

Đây là diễn tập tạo bản phục hồi có thể kiểm chứng. Cutover thật cần cấu hình endpoint/credential/volume vào target phục hồi, kiểm mapping/generation, chốt RPO/RTO và kiểm writer cũ đã bị đóng trước khi mở writer mới.

## 7. Migration legacy và giới hạn

Importer giữ ID/metadata và dùng storage abstraction để chuyển cả ảnh, video local và avatar được tham chiếu. Chạy vào target trống riêng, không trộn vào demo. Phải audit lại contact–buyer mismatch, payment status và reservation lịch sử trước import; không tự sửa ngẫu nhiên dữ liệu nguồn.

Chưa chuyển traffic 58080/57600 hoặc sửa dữ liệu legacy thực. Chưa nghiệm thu HA/failover, tải đồng thời production, cảnh báo qua dịch vụ bên ngoài hay triển khai site B vật lý. Các bước đó cần bằng chứng riêng; source tích hợp và test local không thay thế chúng.
