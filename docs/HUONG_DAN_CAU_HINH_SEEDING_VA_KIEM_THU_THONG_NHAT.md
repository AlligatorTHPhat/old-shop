# Cấu hình, seeding, khởi động và kiểm thử tính thống nhất Old Shop

Ngày đối chiếu source: **27/11/2026**. Tài liệu dành cho target **bucket v2 polyglot**, Docker project `oldshop-polyglot`. Các bài test dưới đây là hướng dẫn thực hiện và thu bằng chứng, **không phải tuyên bố mọi bài đã PASS trên máy người đọc**.

Cập nhật **28/11/2026**: tên collection đơn hàng trong mapping source hiện tại là `order_snapshots`. Hướng dẫn chuyên sâu cho A/B remote, index, Neo4j và Class Diagram JSON nằm tại [tài liệu demo tiếp theo](HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md).

## 1. Phạm vi và địa chỉ chạy

Một Angular frontend/FastAPI API phục vụ PostgreSQL core/owner sites, MongoDB, MinIO và Neo4j. Worker đồng bộ qua outbox, delivery và metadata revision. FDW chỉ đọc hợp nhất các PostgreSQL owner.

| Thành phần | Mặc định | Vai trò |
|---|---|---|
| Frontend | http://localhost:57700 | Điểm truy cập chính khi chạy thử |
| API/Swagger | http://localhost:57780/api/docs | Gọi API, xem schema/request/response thực tế |
| Readiness | http://localhost:57780/health/ready | SQL, Mongo, MinIO, owner sites |
| Capabilities | http://localhost:57780/health/capabilities | Graph và worker heartbeat |
| PostgreSQL core | localhost:57730 / `oldshop_core` | Users, danh mục, directory, giỏ, đơn, giao dịch, review, operation/seed ledger |
| PostgreSQL A/B/C | 57731/57732/57733 / `oldshop_1/2/3` | Sản phẩm, image refs, lease, reservation, stock ledger |
| MongoDB | localhost:57717 / `oldshop_polyglot` | JSON mở rộng và sáu read model |
| MinIO | API 57790; console http://localhost:57791 | Bytes ảnh/video/avatar |
| Neo4j | http://localhost:57774; Bolt 57787 | Graph suy diễn và full-text metadata |

**58080 và 57600 là địa chỉ của deployment cũ**; không chạy compose cũ để kiểm chứng target hợp nhất. Có thể tái sử dụng cổng 57600 bằng overlay tại mục 3.4 mà vẫn giữ database/volume của target mới. Đổi cổng không thực hiện migration dữ liệu legacy.

Quyền sở hữu dữ liệu cần giữ khi báo cáo:

- PostgreSQL quyết định giá, tồn kho, trạng thái nghiệp vụ, membership ảnh và giao dịch.
- MongoDB sở hữu `attributes`, `tags`, chú thích ảnh và revision; các trường projection do ETL lấy từ SQL.
- MinIO giữ binary; SQL/Mongo giữ object reference. Nhiều image ID có thể dùng chung một object seed.
- Neo4j là bản chiếu có thể rebuild. Ứng viên graph phải được API đối chiếu lại với SQL/Mongo.
- Nhất quán giữa các kho là **eventual consistency**; không có một giao dịch ACID chung xuyên bốn engine.

## 2. Chuẩn bị

1. Mở terminal Bash tại root repository. Các lệnh trong tài liệu dùng Bash.
2. Cài Docker Engine và Compose plugin hỗ trợ YAML `!override`/`!reset`. Chạy `docker version` và `docker compose version`; lệnh `dc config --quiet` bên dưới phải thành công.
3. Có Python 3 trên host để tạo env; backend/CLI/dependencies chạy trong container. Trình duyệt cần DevTools; `curl` dùng để kiểm HTTP và media.
4. Bảo đảm Docker có tài nguyên cho bốn PostgreSQL, Mongo, Neo4j, MinIO, app và tools. Theo dõi `docker stats` nếu service bị OOM; repo chưa chốt cấu hình phần cứng tối thiểu bằng benchmark.
5. Máy lần đầu cần tải image và dependencies để build. Không cần PayPal/SMTP để thử COD, catalogue và các kho dữ liệu.

Credential hạ tầng nằm trong `deploy/.env.polyglot`. Giữ file private, không đưa nội dung file, token đăng nhập hoặc DSN có mật khẩu vào bằng chứng báo cáo. **Không dùng `down -v` để khởi động lại** vì lệnh đó xóa volume.

## 3. Cấu hình và khởi động

### 3.1. Hàm Compose dùng chung

Chạy lại đoạn này khi mở terminal mới:

```bash
polyglot_extra_files=()
FRONTEND_URL=http://localhost:57700
API_URL=http://localhost:57780

dc() {
  docker compose --env-file deploy/.env.polyglot \
    -f deploy/docker-compose.bucket.yml \
    -f deploy/docker-compose.polyglot.yml \
    "${polyglot_extra_files[@]}" \
    --profile app --profile tools --profile expansion --profile recovery "$@"
}
```

`dc` luôn chọn đúng project polyglot, kể cả khi trên máy có stack legacy. Chỉ liệt kê service cần khởi động; không dùng `dc up -d` trống với mọi profile vì sẽ bật cả service recovery/init không cần thiết.

### 3.2. Máy mới / target chưa có dữ liệu

Tạo env **một lần**; script từ chối ghi đè file đã tồn tại:

```bash
if [ ! -f deploy/.env.polyglot ]; then
  python3 deploy/scripts/prepare-polyglot-env.py --dataset demo-v3-polyglot
fi

dc config --quiet
dc build backend frontend
dc build tools
dc up -d --wait --wait-timeout 240 core site-a site-b site-c mongo neo4j minio tools
dc run --rm minio-init

dc exec -T tools python -m scripts.bucket_setup --sites A B C
dc exec -T tools python -m scripts.bucket_permissions
dc exec -T tools python -m scripts.graph init
```

Thứ tự có ý nghĩa: tạo schema/binding trước, cấp quyền sau, rồi mới seed và mở ứng dụng. Runtime dùng role app; tools dùng quyền setup/maintenance. Giữ nguyên `BUCKET_DATASET=demo-v3-polyglot` trong env cho quy trình này. Nếu muốn profile nhỏ `contract-polyglot`, chọn ngay khi tạo **target mới** và thay tên dataset ở mọi lệnh seed; không đổi dataset tùy tiện trên volume đã nạp.

Tạo plan rồi apply:

```bash
SEED_PLAN="/tmp/demo-plan-$(date +%Y%m%d-%H%M%S).json"
dc exec -T tools python -m scripts.seed plan \
  --dataset demo-v3-polyglot --output "$SEED_PLAN"
dc exec -T tools python -m scripts.seed apply --plan "$SEED_PLAN"

dc exec -T tools python -m scripts.bucket_fdw
dc exec -T tools python -m scripts.bucket_indexes --explain
dc exec -T tools python -m scripts.verify_seed --include-graph
dc up -d --wait --wait-timeout 180 backend worker frontend
```

`SEED_PLAN` là đường dẫn **trong tools container**; file có thể mất khi recreate tools. Ledger/run/manifest nằm trong database. Lưu `run_id` thực tế của lần apply để resume/manifest; không mặc định UUID được đề xuất bởi plan mới luôn là run ID được dùng cho dataset đã tồn tại.

### 3.3. Target đã có dữ liệu — trường hợp máy hiện tại

Không cần tạo env, tạo schema hoặc seed lại chỉ để mở giao diện:

```bash
dc config --quiet
dc up -d --wait --wait-timeout 240 core site-a site-b site-c mongo neo4j minio tools
dc up -d --wait --wait-timeout 180 backend worker frontend
dc ps
curl -fsS "$API_URL/health/ready"
curl -fsS "$API_URL/health/capabilities"
```

Mở `$FRONTEND_URL`. Nếu service MinIO init chưa từng chạy, thực hiện `dc run --rm minio-init` trước khi mở backend. Khi cập nhật source có migration, theo thứ tự build → đóng app/worker → `bucket_setup` → `bucket_permissions` → mở app; không chạy lại SQL bootstrap lên dữ liệu đã có. Đọc thêm [runbook](runbooks/polyglot.md).

Tài khoản demo, cùng mật khẩu `BucketDemo123!`:

| Tài khoản | Vai trò thử |
|---|---|
| `bucket1@example.com` | Admin |
| `bucket2@example.com` | Moderator |
| `bucket3@example.com` | Seller/customer |
| `bucket4@example.com` | Customer khác; kiểm tra vai trò và seller ID thực trước khi dùng làm buyer |

Buyer không được mua sản phẩm của chính mình. Tên tài khoản demo không phải global ID của user trong SQL; tra ID bằng API `/auth/me` hoặc `user_core`.

### 3.4. Tùy chọn dùng lại cổng 57600 cho hệ hợp nhất

Mặc định tài liệu và source vẫn là 57700/57780. Chỉ làm mục này khi muốn đổi cổng truy cập; đảm bảo 57600/57680 đã được giải phóng bởi deployment cũ. Không xóa volume legacy để giải phóng port.

Tạo overlay local sau, không sửa compose bucket gốc:

```bash
cat > deploy/docker-compose.polyglot.ports-local.yml <<'YAML'
services:
  frontend:
    ports: !override ["127.0.0.1:57600:8080"]
  backend:
    ports: !override ["127.0.0.1:57680:8000"]
YAML

polyglot_extra_files=(-f deploy/docker-compose.polyglot.ports-local.yml)
FRONTEND_URL=http://localhost:57600
API_URL=http://localhost:57680
dc config --quiet
dc up -d --no-deps --force-recreate --wait --wait-timeout 180 backend frontend
```

Thực hiện sau khi khởi tạo xong target. Các cổng SQL/Mongo/MinIO/Neo4j vẫn **577xx**. Frontend proxy `/api` và `/media` qua service name `backend:8000`, nên hai cổng ứng dụng đổi cùng nhau mà không đổi DSN nội bộ. Nếu dùng frontend dev server gọi API khác origin, phải cấu hình CORS riêng; quy trình Nginx cùng origin này không cần sửa CORS.

Giữ cùng giá trị `polyglot_extra_files` trong mọi terminal quản lý target đã đổi cổng. Quay lại 57700/57780 bằng `polyglot_extra_files=()` rồi recreate backend/frontend; không seed lại.

## 4. Quy trình seeding và lưu bằng chứng

`database/seeding/` chứa profile/schema/assets; `backend/seeding/` chứa validator/generator/loader. Đây là một pipeline, không phải hai nguồn seed độc lập. Recipe cũ `demo-v2` được giữ nguyên; demo tích hợp dùng `demo-v3-polyglot`.

| Seed demo mới, trước khi có thao tác test | Số lượng thuộc seed |
|---|---:|
| Users | 40 |
| Products | 1.000 |
| Image references | 2.000 |
| Video links | 12 |
| Orders / order details | 120 / 240 |
| Reviews | 56 |

Đây là số phần tử thuộc dataset, không phải tổng toàn database sau khi suite/fixture/người dùng đã ghi thêm dữ liệu. Số object MinIO không bằng 2.000 vì seed tái sử dụng asset. Dùng manifest và tập ID thuộc seed để báo cáo.

Tạo thư mục evidence trên host:

```bash
EVIDENCE_DIR="/tmp/oldshop-manual-$(date +%Y%m%d-%H%M%S)"
mkdir -m 700 "$EVIDENCE_DIR"
curl -fsS "$API_URL/health/ready" > "$EVIDENCE_DIR/readiness.json"
curl -fsS "$API_URL/health/capabilities" > "$EVIDENCE_DIR/capabilities.json"
dc exec -T tools python -m scripts.graph status > "$EVIDENCE_DIR/projection-status.json"
dc exec -T tools python -m scripts.bucket_indexes --explain > "$EVIDENCE_DIR/indexes.json"
dc exec -T tools python -m scripts.verify_seed --include-graph > "$EVIDENCE_DIR/verification.json"
```

Các lệnh có thể trả nonzero khi đối soát lỗi: đọc lỗi và ghi FAIL/BLOCKED, không đổi thành PASS chỉ vì file đã được tạo. Thư mục `/tmp` không phải kho lưu trữ lâu dài; sao chép các bằng chứng đã lọc sang nơi lưu báo cáo.

Tra run ID và xuất manifest:

```bash
dc exec core psql -U bucket_admin -d oldshop_core
```

```sql
SELECT run_id,dataset_id,dataset_hash,state,phase,updated_at
FROM seed_runs ORDER BY updated_at DESC;
SELECT dataset_id,entity,count(*) FROM seed_entities GROUP BY dataset_id,entity ORDER BY 1,2;
```

Thoát bằng `\q`, đặt `RUN_ID` theo dòng dataset cần kiểm:

```bash
RUN_ID='THAY_BANG_RUN_ID_THUC_TE'
dc exec -T tools python -m scripts.seed manifest --run-id "$RUN_ID" > "$EVIDENCE_DIR/seed-manifest.json"
# Chỉ dùng khi run thực sự dở dang và đã sửa nguyên nhân:
# dc exec -T tools python -m scripts.seed resume --run-id "$RUN_ID"
```

Không dùng replay seed để đưa tồn kho đã giao dịch về trạng thái ban đầu. Replay có thể từ chối drift hợp lệ phát sinh sau thao tác nghiệp vụ; thực hiện bài replay trên baseline trước khi sửa fixture.

## 5. Cách kiểm tra dữ liệu và chuẩn bị fixture

### 5.1. PostgreSQL

Vào psql của core hoặc đúng owner:

```bash
dc exec core psql -U bucket_admin -d oldshop_core
# Trong terminal khác, chọn site thật theo directory:
dc exec site-a psql -U bucket_admin -d oldshop_1
# Site B: dc exec site-b psql -U bucket_admin -d oldshop_2
# Site C: dc exec site-c psql -U bucket_admin -d oldshop_3
```

Tất cả SQL dưới đây là trong psql; `\set pid ...`, `\set bid ...` là biến psql. **Thay ID ví dụ bằng ID fixture thực**, không giả định ID seed luôn giống giữa các installation.

### 5.2. MongoDB qua tools

Đọc dữ liệu bằng client đã cấu hình; không cần in URI/password:

```bash
dc exec -T tools python - <<'PY'
from bson import json_util
from app.services.mongo import get_database
db = get_database()
print(db.name)
for name in ('product_details','order_snapshots','reviews','system_logs','violation_logs','contact_messages'):
    print(name, db[name].count_documents({}))
pid = 100001  # THAY bằng product_id fixture
print(json_util.dumps(db.product_details.find_one({'product_id': pid}), indent=2))
PY
```

MongoCompass: host 57717, database `oldshop_polyglot`; nhập credential riêng từ env nếu cần. Tools sử dụng quyền maintenance, trong khi app runtime dùng user giới hạn trên database đích.

### 5.3. MinIO và Neo4j

- MinIO Console 57791: root user mặc định `polyglot_root`; mật khẩu `MINIO_ROOT_PASSWORD` trong env. Tìm bucket/key thật từ document SQL/Mongo, không suy đoán tên file từ product ID.
- Neo4j Browser 57774: kết nối Bolt `bolt://localhost:57787`, user `neo4j`, mật khẩu `BUCKET_GRAPH_PASSWORD`. Lấy dataset/generation thật từ env và `graph_projection_state`; namespace mặc định `demo-v3-polyglot:g1`.
- Credential quản trị này phục vụ lab. Không dùng quyền admin của console để kết luận quyền runtime app đã được kiểm chứng.

### 5.4. Fixture có thể truy vết

1. Tạo sản phẩm mới bằng seller, tiêu đề `MANUAL-20261127-01`, tồn kho ít nhất 3; dùng ảnh riêng và MP4 ngắn riêng. Các bài xóa media dùng fixture này để tránh nhầm object seed được dùng chung.
2. Trong DevTools → Network ghi `product_id`, `seller_id`, `image_id`, `image_url`, `video_url`, thời điểm thao tác. Có thể dùng Swagger nếu giao diện không có trường/API cần thử.
3. Tra core để ghi `bucket_id`, owner site, epoch. Chọn buyer khác seller. Duyệt sản phẩm bằng moderator/admin trước khi test public search/checkout.
4. Dùng một caption duy nhất, ví dụ `manualpolyglot20261127alpha`, để tránh kết quả lẫn seed.
5. Khi ghi báo cáo, lưu **giá trị thực trước/sau**, response và ảnh chụp cần thiết. Không coi mục Expected bên dưới là Actual.

## 6. Các bài kiểm thử thủ công

Chạy theo thứ tự TC-01 → TC-22; TC-03 trước khi thay đổi dữ liệu seed. TC-19–21 là bài có gián đoạn dịch vụ/bảo trì, chỉ thực hiện trên target lab dành cho kiểm thử. Dừng các thao tác của người dùng khác trong cửa sổ đó.

### TC-01 — Khởi động và sức khỏe toàn bộ topology

**Bước:** mở frontend, đăng nhập; gọi hai health URL; chạy `dc ps` và `scripts.graph status`.

**Đạt:** frontend tải được; readiness HTTP 200 với SQL/Mongo/MinIO/sites up; capabilities graph/worker up; worker có heartbeat mới. Lưu health JSON, ảnh giao diện và trạng thái container. Readiness đạt riêng chưa đủ chứng minh đồng bộ dữ liệu.

### TC-02 — Seed đúng profile và tập dữ liệu

**Bước:** tra `seed_runs`, `seed_entities`, xuất manifest và chạy verifier tại mục 4; đối chiếu số seed với bảng counts.

**Đạt:** run đúng dataset, trạng thái hoàn tất theo kết quả thực; manifest/verification đạt; đủ tập ID nguồn và projection, media kiểm checksum được. Không so tổng object MinIO với số image refs; không cộng retained shadows vào số product nghiệp vụ.

### TC-03 — Replay không sinh trùng

**Bước:** trên baseline chưa thay đổi seed, lưu run ID/hash, các global ID trong ledger và counts. Tạo **plan tên file mới** rồi apply lại cùng dataset/scale; xuất manifest lại.

**Đạt:** dùng lại run/ID của dataset đã nạp, hash không đổi, không tăng product/image/đơn do replay, object bytes không bị ghi đè khác checksum. Nếu input/fingerprint đã đổi, ghi nhận bị từ chối và tạo plan đúng; không sửa ledger để ép PASS.

### TC-04 — Product ở đúng owner và có một quyền ghi hợp lệ

Trong core:

```sql
\set pid 100001
SELECT d.product_id,d.seller_id,d.bucket_id,b.owner_site_id,b.ownership_epoch,b.state
FROM catalogue_directory d JOIN bucket_assignment b USING(bucket_id)
WHERE d.product_id=:pid;
SELECT owner_site_id,state,count(*) FROM bucket_assignment GROUP BY 1,2 ORDER BY 1,2;
SELECT * FROM seller_bucket WHERE seller_id=(SELECT seller_id FROM catalogue_directory WHERE product_id=:pid);
```

Trong owner vừa tìm được:

```sql
\set pid 100001
SELECT product_id,seller_id,bucket_id,quantity,status,catalogue_revision,is_deleted
FROM product WHERE product_id=:pid;
SELECT l.* FROM bucket_lease l JOIN product p USING(bucket_id) WHERE p.product_id=:pid;
```

**Đạt:** bucket/owner/epoch khớp; lease active tại owner; API đọc đúng product. Sau move có thể tồn tại bản frozen ở site cũ, nhưng chỉ owner hiện hành được ghi. Có tổng 256 bucket; phân bố A/B không nhất thiết 128/128 nữa sau bài move. Hash theo seller, không theo product ID và không modulo số site.

### TC-05 — Upload và đọc media thật từ MinIO

**Bước:** tạo fixture có ảnh/video. Đọc `product_image` tại owner và `product_details.images` trong Mongo. Trong MinIO Console xác nhận đúng bucket/key/MIME/size, tải file về và so với file gốc bằng `sha256sum`. Kiểm HTTP qua API hoặc frontend:

```bash
IMAGE_PATH='/media/products/THAY_DUONG_DAN_THUC_TE.jpg'
VIDEO_PATH='/media/videos/products/THAY_ID/THAY_TEN_THUC_TE.mp4'
curl -fsSI "$API_URL$IMAGE_PATH"
curl -fsSI "$API_URL$VIDEO_PATH"
curl -sS -D "$EVIDENCE_DIR/video-range.headers" \
  -H 'Range: bytes=0-31' "$API_URL$VIDEO_PATH" -o "$EVIDENCE_DIR/video-range.bin"
wc -c "$EVIDENCE_DIR/video-range.bin"
```

**Đạt:** ảnh/video có object thật; refs khớp; HEAD thành công; Range hợp lệ trả 206, Content-Range đúng, 32 byte. Không lấy ETag làm SHA-256. Luồng `save_image` hiện lưu nguyên bytes đã đọc, nên ảnh fixture tải từ MinIO/API phải có SHA-256 bằng file đã upload. Nếu giao diện đã xử lý file trước khi gửi, lấy chính bytes request làm đầu vào đối chiếu. Video test dùng MP4 hợp lệ; ảnh chọn định dạng được hỗ trợ.

### TC-06 — Metadata Mongo và JSON mở rộng được phục vụ đúng

**Bước:** chờ API chi tiết có `metadata_status=available`; qua Swagger đăng nhập seller và gọi `PUT /api/v1/products/{product_id}/images/metadata` với image ID thuộc fixture:

```json
[
  {
    "image_id": 100001,
    "caption": "manualpolyglot20261127alpha",
    "description": "Ảnh kiểm thử liên kết SQL Mongo MinIO Neo4j"
  }
]
```

Đây là **body dạng array**, không bọc trong `{ "images": ... }`. API thay thế cả bộ annotation; gửi đầy đủ các entry muốn giữ. Đọc lại Mongo và GET chi tiết; dùng một image ID của product khác để thử bị từ chối.

**Đạt:** metadata revision tăng; caption được đọc lại; ảnh ngoài product/ID trùng bị 422; không đổi giá/tồn kho SQL. Các attributes/tags hiện có trong seed phải xuất hiện ở API; bộ lọc `/products?attributes=...` nhận JSON scalar equality đã URL-encode. Không giả định có API ghi attributes/tags chỉ vì có API đọc/lọc.

### TC-07 — ETL cập nhật trường SQL và giữ metadata Mongo

**Bước:** ghi caption TC-06; qua API seller sửa title/price/description hoặc warranty của fixture. Quan sát owner SQL, document Mongo và graph sau đồng bộ. Chỉ dùng trường được Swagger cho phép; không PUT toàn bộ response GET vào endpoint update.

**Đạt:** business fields và các trường projection tương ứng cập nhật; annotation/attributes/tags Mongo-owned vẫn giữ. `catalogue_revision` tiến lên khi thay đổi catalogue; không yêu cầu nó bằng `metadata_revision` vì là hai bộ đếm khác nhau. Lưu trạng thái trước/sau và thời gian hội tụ.

### TC-08 — Sáu read model được nối cùng pipeline

**Bước:** tạo đơn COD nhỏ, review hợp lệ, feedback/contact từ giao diện/API; thực hiện thao tác sinh log theo nghiệp vụ. Chạy `scripts.graph status`, đọc sáu collection và verifier. Dùng chính khóa của đối tượng mới, không chỉ kiểm collection đã có ít nhất một document.

**Đạt:** `product_details`, `order_snapshots`, `reviews`, `system_logs`, `violation_logs`, `contact_messages` có mapping đúng nguồn liên quan sau xử lý. Nếu kịch bản chưa sinh violation/system log mới, ghi rõ chỉ kiểm baseline ở collection đó; không khai đã kiểm incremental. Nội dung nhạy cảm có thể được rút gọn/ẩn theo contract; không đòi Mongo chứa nguyên mọi trường SQL.

### TC-09 — Dừng worker: nhìn thấy độ trễ và phục hồi được

**Bước:** `dc stop -t 30 worker`; sửa fixture hoặc tạo feedback. Kiểm nguồn SQL đã ghi; kiểm bản chiếu có thể còn cũ. Chờ quá ngưỡng heartbeat mặc định 120 giây rồi gọi capabilities. Mở worker bằng `dc up -d worker`, quan sát queue.

Trong core **và owner** để xem queue:

```sql
SELECT target,status,count(*) FROM app_delivery GROUP BY target,status ORDER BY 1,2;
SELECT entity_type,status,count(*) FROM etl_outbox GROUP BY entity_type,status ORDER BY 1,2;
```

**Đạt:** worker stale được báo down; sau mở lại, thay đổi hội tụ đúng, pending liên quan được xử lý và không còn dead chưa giải thích. Không yêu cầu pending toàn hệ luôn bằng 0 khi vẫn có writer khác. Không sửa heartbeat trực tiếp để thay cho bài chờ thật.

### TC-10 — Quan hệ Neo4j đúng identity/namespace

Kiểm namespace/generation thực trước; sửa các literal sau theo fixture:

```cypher
MATCH (p:Product {namespace:'demo-v3-polyglot:g1',product_id:100001})
OPTIONAL MATCH (u:User)-[:SELLS]->(p)
OPTIONAL MATCH (p)-[:IN_CATEGORY]->(c:Category)
OPTIONAL MATCH (p)-[:HAS_IMAGE]->(i:Image)
RETURN p,u,c,i;
```

**Đạt:** đúng seller/category/product/image IDs, catalogue revision và visibility; ảnh active trong graph khớp SQL. Không đếm lẫn generation cũ hoặc node tombstone. User/category có thể không mang field namespace giống Product; join theo quan hệ/key thực, không áp bộ lọc namespace lên mọi loại node một cách máy móc.

### TC-11 — Full-text metadata ảnh và revalidation

**Bước:** tìm caption duy nhất TC-06 qua `GET /api/v1/images/search?q=manualpolyglot20261127alpha`. Sửa caption sang token khác rồi tìm cả token cũ/mới sau đồng bộ. Gọi `/products/{product_id}/related` và kiểm các product trả về còn được phép công khai.

**Đạt:** tìm đúng image/product; token cũ không còn khớp fixture nếu đã bỏ khỏi mọi caption/description; metadata revision graph theo kịp Mongo, `graph_pending_revision` được clear khi ACK hợp lệ. Kết quả related có thể rỗng vì không đủ quan hệ; rỗng không tự chứng minh lỗi. Đây là tìm metadata/full-text, không phải tìm ảnh theo pixel/embedding.

### TC-12 — Visibility, xóa metadata/ảnh/video và cleanup

**Bước:** dùng fixture riêng; bỏ caption qua body annotation `[]`, kiểm token không còn match. Xóa ảnh qua `DELETE /products/{pid}/images/{image_id}`; xóa video qua API listing với `details` chứa `{"video_url":null}`. Kiểm refs, graph và object. Cuối cùng soft-delete tin bằng seller rồi thử GET/search công khai. Dùng DevTools Disable cache hoặc `curl` để tránh ảnh cache của trình duyệt.

**Đạt:** ảnh đã xóa không còn membership/kết quả search; video ref mất; object riêng hết mọi tham chiếu được cleanup và HTTP trả 404 sau hội tụ. Object dùng chung hoặc retained shadow còn tham chiếu phải được giữ. Soft-delete product không tự chứng minh mọi object phải bị xóa ngay; kiểm theo điều kiện reference thực.

### TC-13 — FDW đọc đủ đúng owner, không đếm shadow

Trong core:

```sql
SELECT site_id,count(*) FROM bucket_reporting.product GROUP BY site_id ORDER BY site_id;
SELECT count(*) AS total,count(DISTINCT product_id) AS unique_ids FROM bucket_reporting.product;
\set pid 100001
SELECT * FROM bucket_reporting.product WHERE product_id=:pid;
SELECT srvname FROM pg_foreign_server ORDER BY srvname;
```

**Đạt:** product fixture ở đúng site theo directory; không trùng product ID do shadow. Đối chiếu cùng điều kiện lifecycle/soft-delete khi so counts, vì public API chỉ trả các tin được phép hiển thị và có phân trang. FDW báo cáo inventory không mặc định bằng số tin public.

### TC-14 — FDW dùng role chỉ đọc và từ chối dữ liệu thiếu

Kiểm bằng reporting role thật, không chỉ admin:

```bash
dc exec -T tools python - <<'PY'
import os
import psycopg2
c = psycopg2.connect(host='core', dbname='oldshop_core', user='bucket_reporter',
                     password=os.environ['BUCKET_REPORT_PASSWORD'])
with c.cursor() as cur:
    cur.execute('SELECT site_id,count(*) FROM bucket_reporting.product GROUP BY site_id')
    print(cur.fetchall())
    try:
        cur.execute('UPDATE public.user_core SET is_active=is_active WHERE false')
    except psycopg2.Error as e:
        print('Write rejected:', e.pgcode)
        assert e.pgcode == '42501'
        c.rollback()
    else:
        c.rollback()
        raise AssertionError('Reporting role unexpectedly has UPDATE permission')
c.close()
PY
```

Trong cửa sổ thử lỗi: `dc stop -t 30 site-b`, chạy lại SELECT FDW, rồi **luôn** phục hồi `dc up -d --wait --wait-timeout 120 site-b`. Gọi readiness và SELECT lại sau phục hồi.

**Đạt:** role đọc được report, không có quyền ghi bảng nghiệp vụ; khi thiếu owner, report báo lỗi thay vì trả tổng thấp như thể đầy đủ. Không dùng phép thử UPDATE vào view không-updatable để kết luận quyền user đã đúng.

### TC-15 — Index PostgreSQL và query plan

```bash
dc exec -T tools python -m scripts.bucket_indexes --explain > "$EVIDENCE_DIR/indexes-explain.json"
```

Trong owner chứa fixture, chọn bucket thật:

```sql
\set bid 10
SELECT indexname,indexdef FROM pg_indexes
WHERE schemaname='public' AND tablename IN ('product','app_event','app_delivery') ORDER BY 1;
EXPLAIN (ANALYZE,BUFFERS,FORMAT JSON)
SELECT product_id FROM product
WHERE NOT is_deleted AND bucket_id=:bid
ORDER BY created_at DESC,product_id LIMIT 20;
```

**Đạt cấu hình:** managed indexes/binding khớp catalog, có index phù hợp predicate/key/order. **Đạt hiệu năng:** phải có workload, quy mô và mục tiêu đã chốt, số đo thực đạt mục tiêu. Trên dữ liệu nhỏ planner có thể chọn Seq Scan hợp lý; không ép `enable_seqscan=off` rồi tuyên bố tối ưu. Không tạo/drop index tùy ý giữa các lần đo.

Để giải thích lựa chọn key/thuật toán trong báo cáo: `product_bucket_date` là B-tree có thứ tự `(bucket_id, created_at DESC, product_id)` và predicate `NOT is_deleted`, phù hợp equality theo bucket rồi lấy trang mới nhất. Catalog nguồn còn khai báo GIN cho title tsvector và title/description trigram; chỉ kết luận chúng giúp truy vấn khi biểu thức/operator thực tế phù hợp và plan xác nhận. Chỉ có index tên title không đảm bảo mọi `ILIKE`, full-text hoặc sort đều dùng được nó. Tra catalog và index thực của **đúng owner**, vì index tại bảng product compatibility ở core không tăng tốc product trên site khác.

### TC-16 — Index MongoDB và explain

```bash
dc exec -T tools python - <<'PY'
from bson import json_util
from app.services.mongo import get_database
db = get_database()
print(json_util.dumps(list(db.product_details.list_indexes()), indent=2))
pid = 100001  # THAY bằng product_id fixture
print(json_util.dumps(db.command({'explain': {'find':'product_details',
    'filter': {'product_id':pid}}, 'verbosity':'executionStats'}), indent=2))
print(json_util.dumps(db.command({'explain': {'find':'product_details',
    'filter': {'deleted':False,'attributes.brand':'THAY_GIA_TRI_CO_THAT'}},
    'verbosity':'executionStats'}), indent=2))
PY
```

**Đạt:** inventory khớp catalog; ghi winning plan, keys/docs examined, nReturned và thời gian. Tra cứu product ID nên tận dụng index phù hợp. Catalog hiện có unique product ID, compound `(category_id, attributes.brand)`, wildcard `attributes.$**`, text description/tags và index image key có điều kiện. Wildcard hỗ trợ trường động nhưng không thay mọi compound/sort index hoặc bảo đảm mọi operator đều nhanh. So thêm query có category/brand với query chỉ brand để giải thích left-prefix và lựa chọn wildcard/compound bằng plan thực. COLLSCAN không tự bị giấu hoặc đổi thành PASS hiệu năng.

### TC-17 — Index/constraint Neo4j và plan full-text

Trong Browser:

```cypher
SHOW CONSTRAINTS YIELD name,type,labelsOrTypes,properties
RETURN name,type,labelsOrTypes,properties;
```

```cypher
SHOW INDEXES YIELD name,type,state,labelsOrTypes,properties,options
RETURN name,type,state,labelsOrTypes,properties,options;
```

```cypher
PROFILE
CALL db.index.fulltext.queryNodes('image_metadata_text','"manualpolyglot20261127alpha"')
YIELD node,score
WHERE node.namespace='demo-v3-polyglot:g1' AND node.deleted=false
RETURN node.image_id,score LIMIT 20;
```

**Đạt:** constraints khóa `key` đúng label; full-text `image_metadata_text` ONLINE, đúng hai field `search_text/search_text_folded`, analyzer `standard-no-stop-words`. Lưu profile/rows/db hits/thời gian. Raw full-text chỉ dùng kiểm engine: muốn kết luận sản phẩm được công khai phải kiểm API có revalidation, không chỉ query trực tiếp graph.

### TC-18 — Đơn nhiều seller/owner và tồn kho nhất quán

**Bước:** từ directory chọn hai sản phẩm public còn stock, của hai seller khác buyer và thuộc hai owner khác nhau. Buyer thêm mỗi sản phẩm một đơn vị vào giỏ, ghi reservation IDs/quantity/price. Checkout COD bằng một UUID `Idempotency-Key`; dùng DevTools/Swagger gửi lại **cùng body và cùng key**. Seller của từng dòng xử lý phần đơn tương ứng; chạy thêm kịch bản hủy hợp lệ trên đơn thử khác.

**Đạt:** replay trả cùng kết quả/đơn, không trừ stock lần hai; order/detail/transaction ở core, reservation/ledger đúng owner; mỗi seller chỉ được cập nhật phần của mình; giá snapshot/tổng tiền đúng; hủy hoàn tồn kho tối đa một lần. Stock đã được giữ từ bước giỏ, nên ghi cả held/committed/released chứ không chỉ nhìn quantity trước/sau checkout. Chờ Mongo order và graph cập nhật. Kiểm tổng bằng cùng tiền tệ VND; không so chuỗi Decimal API với integer Mongo mà bỏ qua đơn vị.

Lưu ID để đối chiếu trong core:

```sql
\set oid 100001
SELECT * FROM "order" WHERE order_id=:oid;
SELECT * FROM order_detail WHERE order_id=:oid;
SELECT * FROM order_fulfillment WHERE order_id=:oid;
SELECT transaction_id,order_id,amount,transaction_status FROM transaction WHERE order_id=:oid;
```

Nếu dùng Swagger để checkout, body là `OrderCreate` hiện tại: `contact_id`, `payment_method_id=1`, `order_items` gồm `product_id` và `quantity`, cùng các field tùy chọn đúng schema. Contact phải của buyer. PayPal là bài riêng khi đã cấu hình sandbox, không cần bật cho TC này.

### TC-19 — Move bucket A/B → C → owner ban đầu

Chọn bucket **có fixture**, ghi `SOURCE_SITE` và epoch ban đầu; không dùng bucket ví dụ trống để kết luận đã di chuyển dữ liệu. Site C phải đã setup/permissions/FDW. Đóng frontend/backend/worker trong cửa sổ bảo trì để bài đối soát thủ công ổn định:

```bash
BUCKET_ID=10  # THAY bằng bucket fixture
dc stop -t 30 frontend backend worker
MOVE_PLAN="/tmp/manual-move-$(date +%Y%m%d-%H%M%S).json"
dc exec -T tools python -m scripts.move_bucket plan \
  --bucket "$BUCKET_ID" --to-site C --output "$MOVE_PLAN"
dc exec -T tools python -m scripts.move_bucket apply --plan "$MOVE_PLAN"
dc exec -T tools python -m scripts.graph reconcile
dc exec -T tools python -m scripts.verify_seed --include-graph
dc up -d --wait --wait-timeout 180 backend worker frontend
```

**Đạt:** mapping đổi sang C, epoch tăng; product/image IDs và object key giữ nguyên, dữ liệu/reservation/stock ledger đúng; site cũ frozen, C active; FDW không đếm hai bản. API tiếp tục đọc/sửa fixture qua owner mới. Lặp lại plan mới với `--to-site A` hoặc `B` theo **owner ban đầu đã ghi**, không mặc định A. Plan/apply dở dang dùng `move_bucket resume --operation-id ...` sau khi sửa nguyên nhân, không update mapping/lease bằng tay.

Bài bảo trì này chứng minh move/copy/cutover có kiểm soát, **chưa chứng minh move dưới tải ghi đồng thời hoặc hai máy vật lý**.

### TC-20 — Lỗi phụ thuộc và retry sau phục hồi

Thử **từng service một**, luôn mở lại trước bài tiếp theo:

| Service dừng bằng `dc stop -t 30 SERVICE` | Quan sát mong đợi | Phục hồi |
|---|---|---|
| `neo4j` | capabilities graph down; SQL readiness vẫn có thể 200; graph search 503; tạo feedback SQL và kiểm Mongo vẫn nhận | `dc up -d --wait --wait-timeout 180 neo4j` |
| `mongo` | readiness 503; truy vấn phụ thuộc metadata báo unavailable/503 theo endpoint, không trả kết quả sai như dữ liệu đầy đủ | `dc up -d mongo`, chờ health hồi phục |
| `minio` | readiness 503; đọc/upload bytes bị lỗi phù hợp; không báo upload thành công giả | `dc up -d --wait --wait-timeout 120 minio` |
| `site-b` | readiness 503; FDW từ chối report đầy đủ; thao tác cần owner B không ghi sang owner khác | `dc up -d --wait --wait-timeout 120 site-b` |
| `worker` | capabilities down sau ngưỡng stale; nguồn có thể đã ghi nhưng projection trễ | `dc up -d worker` |
| `core` | readiness 503; không thể tiếp tục điều phối ghi an toàn khi core mất | `dc up -d --wait --wait-timeout 120 core` |

Sau mỗi lần: ghi HTTP/error, lệnh phục hồi, thời gian hội tụ, queue/dead và chạy verifier. Với Mongo/Neo restart, cho worker một số chu kỳ retry; không reconcile ngay để che lỗi incremental. Chỉ dùng `scripts.graph retry-dead` sau khi đã lưu error code và sửa nguyên nhân. Đây là downtime service trong lab, không phải minh chứng automatic failover.

### TC-21 — Backup/restore có kiểm chứng

Đóng writer, tạo output directory **mới** trong tools:

```bash
RESTORE_DIR="/tmp/manual-restore-$(date +%Y%m%d-%H%M%S)"
dc stop -t 30 frontend backend worker
dc up -d --wait --wait-timeout 120 restore-minio
dc run --rm restore-minio-init
dc exec -T tools python -m scripts.graph reconcile
dc exec -T tools python -m scripts.bucket_backup_check \
  --output "$RESTORE_DIR" --restore-endpoint restore-minio:9000
dc up -d --wait --wait-timeout 180 backend worker frontend
```

Nếu lệnh kiểm lỗi, vẫn phục hồi app khi nguồn đã an toàn và ghi FAIL; không bỏ mặc writer đóng. Copy report JSON đã lọc từ output thực tế bằng `dc cp tools:... ...`; archive/dump có thể chứa dữ liệu nhạy cảm và FDW mapping, không đính kèm công khai.

**Đạt:** SQL core/A/B/C và Mongo được phục hồi sang database clone; object bytes sang MinIO riêng cùng key; graph dựng generation riêng; kiểm nội dung/index/validator/checksum và HTTP trên đích clone đạt. Nếu bỏ `--restore-endpoint`, bài chỉ kiểm prefix object riêng trong store cũ, không được ghi thành full restore độc lập. Không tự chuyển endpoint ứng dụng sang clone trong bài này; cutover là quy trình khác.

### TC-22 — Contract JSON và báo cáo không bịa dữ liệu

**Bước:** validate document thực đọc từ Mongo bằng model tương ứng trong `app/schemas/documents.py`; kiểm thêm các liên kết ID/object/revision bằng verifier. Đọc mục 7–8 và điền report bằng giá trị đã đo.

**Đạt:** document đúng field/type/timezone/unit/schema version; ID/membership đúng nguồn; không có field lạ bị lén hợp thức hóa bằng cách bỏ validation. JSON syntactically valid chưa đủ chứng minh consistency. Báo cáo không dùng số fixture minh họa làm kết quả thực, không dùng `PASS` cho bài chưa thực hiện.

## 7. Cấu trúc JSON nghiệp vụ để trình bày trong báo cáo

Các cấu trúc sau mô tả **document trong MongoDB**, không phải toàn bộ request/response API. API GET product có thể ghép SQL + Mongo; field names và hình dạng không hoàn toàn giống document. JSON trên wire ghi datetime dạng ISO-8601; trong BSON là Date. ObjectId/Date/Int64 có thể xuất hiện dưới Extended JSON khi dùng `bson.json_util`.

### 7.1. ProductDetails

Xem file [product-details.example.json](templates/product-details.example.json). Ví dụ dùng ID/key minh họa; không chứng minh object đó tồn tại. Các nhóm field:

| Nhóm | Field | Quy tắc |
|---|---|---|
| Identity | `_id`, `schema_version`, `product_id`, `category_id`, `deleted` | `_id` theo mapping entity; version hiện tại 1; positive IDs; soft-delete tường minh |
| Projection SQL | `description`, `video_url`, `weight_grams`, `dimensions`, `dimensions_raw`, `condition` | Normalize theo shared mapper; SQL là nguồn các trường này |
| JSON mở rộng | `attributes`, `tags` | Mongo-owned; attributes là JSON object, tags là array string; key nào được index phụ thuộc workload/catalog |
| Tham chiếu binary | `images[].bucket/key/content_type/size/image_id/is_primary/display_order` | Tham chiếu MinIO; không nhúng base64 binary vào document; image membership phải khớp SQL |
| Chú thích ảnh | `image_metadata[].image_id/caption/description` | Chỉ ID thuộc product; cập nhật qua API owner; không nhầm image ID với object key |
| Đồng bộ | `metadata_revision`, `graph_pending_revision`, `metadata_seed_owner` | Metadata counter riêng; pending được ACK an toàn; provenance seed có thể null sau user edit |
| Thời gian | `updated_at`, `etl.synced_at`, `etl.source_updated_at`, `etl.run_id` | Datetime có timezone; một số field provenance nullable; không yêu cầu run ID ETL luôn là seed UUID |

Giá/tồn kho không được tự thêm vào ProductDetails chỉ để giống API: contract hiện tại không định nghĩa hai field đó trong document này. API lấy chúng từ PostgreSQL. `extra=forbid` trong contract ngăn field lạ.

### 7.2. Sáu collection và cách đối chiếu

| Collection | Identity chính | Nội dung cần trình bày |
|---|---|---|
| `product_details` | product ID | Nhóm field ở trên; annotations và object references |
| `order_snapshots` | order ID | `buyer`, `items`, `payments`, các tổng `_vnd`, voucher snapshot/current, order status và ETL |
| `reviews` | review ID | product/buyer IDs, `type`, `rating`, content, moderation/evidence; report iff rating=0 |
| `system_logs` | khóa log theo mapper | Actor/action/resource, payload đã lọc, thời điểm; chú ý khóa nguồn composite, không gộp sai theo log_id đơn lẻ |
| `violation_logs` | khóa nguồn theo mapper | Tài khoản, xử lý, lý do được chuẩn hóa và timestamp |
| `contact_messages` | feedback ID | Metadata thông điệp/trạng thái và attachments theo ownership; không mặc định sao chép toàn bộ PII |

Tiền trong Mongo order dùng integer VND, như `price_at_purchase_vnd`, `final_amount_vnd`; SQL dùng numeric, API có thể serialize Decimal dạng chuỗi. `schema_version` nghiệp vụ khác `report_schema_version` của báo cáo và khác version seed recipe/index catalog.

Validate **document thực** bằng Python trong tools; datetime BSON được đưa về JSON thông thường trước khi strict validation:

```bash
dc exec -T tools python - <<'PY'
import json
from datetime import datetime
from app.services.mongo import get_database
from app.schemas.documents import ProductDetails
pid = 100001  # THAY bằng product_id thực
doc = get_database().product_details.find_one({'product_id':pid})
assert doc is not None
def encode(value):
    if isinstance(value, datetime):
        return value.isoformat()
    raise TypeError(type(value).__name__)
ProductDetails.model_validate_json(json.dumps(doc, default=encode))
print('ProductDetails contract: PASS')
PY
```

Ví dụ và data thật phải có timezone; không tự gắn timezone vào timestamp sai chỉ để validation qua. Nếu client BSON đang cấu hình naive datetime, lấy bằng client `tz_aware=True`/codec có timezone thay vì thay đổi ý nghĩa thời gian.

## 8. JSON báo cáo kết quả kiểm thử

Sao chép [manual-consistency-report.template.json](templates/manual-consistency-report.template.json) sang thư mục báo cáo của lần chạy. File này là **mẫu trống**, 22 bài đều `NOT_RUN`; không phải evidence đã nghiệm thu.

```bash
cp docs/templates/manual-consistency-report.template.json "$EVIDENCE_DIR/manual-report.json"
```

Các trạng thái: `NOT_RUN`, `PASS`, `FAIL`, `BLOCKED`, `NOT_APPLICABLE`. Ghi lý do cho BLOCKED/NOT_APPLICABLE. Điền thời điểm thực với timezone `+07:00`, commit/source state, dataset/run/hash, port đã chọn, fixture IDs, kết quả trước/sau, số đo và đường dẫn evidence. Không lưu password/access token/cookie.

Ví dụ **một kết quả minh họa**, phải thay bằng số đo thực trước khi đưa vào báo cáo:

```json
{
  "case_id": "TC-11",
  "status": "NOT_RUN",
  "started_at": null,
  "finished_at": null,
  "expected": "Token mới tìm đúng image; token cũ không còn match sau hội tụ",
  "actual": null,
  "observations": {
    "product_id": null,
    "image_id": null,
    "mongo_metadata_revision": null,
    "graph_metadata_revision": null,
    "graph_pending_revision": null,
    "http_status": null,
    "convergence_ms": null
  },
  "evidence": [],
  "issue": null
}
```

Với indexing, tách **configuration_status** khỏi **performance_status**. Ghi tên query, filter/sort, dataset scale, concurrency, số lần đo, warm/cold cache, p50/p95 nếu đã đo, plan và keys/docs/rows examined. Không suy ra p95 từ một lần EXPLAIN. Với test lỗi/restore, ghi thời điểm ngắt, kết quả trong lúc lỗi, hành động phục hồi và thời gian hồi phục.

## 9. Tiêu chí kết luận và xử lý lỗi thường gặp

Có thể kết luận **tích hợp local nhất quán trong phạm vi thử** khi các bài cốt lõi có evidence đạt, không có sai lệch ID/stock/media/revision chưa giải thích, và queue hội tụ sau khi dừng writer. Chưa chạy tải thì để performance NOT_RUN; chưa thử hai host thì để physical distribution NOT_RUN. Không dùng kết quả một host để khẳng định HA hay đã cutover 58080/57600.

| Hiện tượng | Cách xử lý |
|---|---|
| Mở sai cổng hoặc port đã bị chiếm | Kiểm `dc ps`, overlay đang dùng và deployment giữ port; không xóa volume |
| Backend lỗi binding/dataset | Kiểm env + site/core identity, đúng project; không bỏ cơ chế binding |
| Plan file tồn tại hoặc mất sau recreate | Dùng tên file mới; tra run/ledger, resume bằng run ID đúng |
| Seed báo drift | Xác định thay đổi dữ liệu/profile/storage; không reset tồn kho/ledger để ép seed |
| Metadata missing/pending | Kiểm worker/queue/Mongo; chờ và ghi thời gian; lưu lỗi trước retry/reconcile |
| Graph index/constraint lệch | Xem `bucket_indexes` và schema migration; không sửa migration checksum đã áp dụng |
| Ảnh còn hiện sau xóa | Kiểm HTTP không cache, object reference dùng chung/shadow và cleanup queue |
| FDW trả lỗi khi owner down/moving | Đây có thể là hành vi bảo vệ tính đầy đủ; phục hồi owner rồi query lại |
| Index đúng nhưng truy vấn chậm | Thu workload/plan và số đo, xác định predicate/key/sort thiếu; cập nhật catalog có migration |

Tài liệu liên quan: [runbook vận hành](runbooks/polyglot.md), [hợp đồng seed](../database/seeding/README.md), [kế hoạch nghiệm thu](KE_HOACH_HOP_NHAT_BUCKET_V2_POLYGLOT_VA_SEEDING.md), [bộ sơ đồ ERD/use case/DFD/kiến trúc](diagram/polyglot/README.md). Evidence cũ [validation.json](evidence/polyglot/validation.json) chỉ mô tả lần kiểm đã ghi, không thay cho kết quả manual mới.
