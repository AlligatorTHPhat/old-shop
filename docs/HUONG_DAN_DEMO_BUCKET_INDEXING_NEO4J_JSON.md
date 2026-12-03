# Kiểm tra tiếp: bucket A/B, indexing, Neo4j và cấu trúc JSON

Đối chiếu source **30/11/2026**. Đây là hướng dẫn thao tác và thu bằng chứng, không tự chạy move/restore hoặc khẳng định các lệnh đã đạt trên máy B của bạn. Source hiện dùng collection **`order_snapshots`**, theo `backend/etl/extract.py` và `app/schemas/documents.py`; không dùng tên `orders` của mảng dữ liệu seed làm tên collection.

Thứ tự demo: **xem dữ liệu A/B → đo index → sửa caption và truy vấn Neo4j → kiểm JSON → move A→B→A → backup/restore clone**. PostgreSQL/Mongo/MinIO bạn đã kiểm riêng sẽ được dùng làm nguồn đối chiếu.

## 1. Chọn đúng topology và chuẩn bị terminal

Trên máy A, tại root repository:

```bash
dca() {
  docker compose --env-file deploy/.env.polyglot \
    -f deploy/docker-compose.bucket.yml \
    -f deploy/docker-compose.polyglot.yml \
    -f deploy/docker-compose.polyglot.remote-b.yml \
    --profile app --profile tools --profile expansion --profile recovery "$@"
}
dca config --quiet
```

Overlay remote hiện trỏ Site B tới **`192.168.56.101:57732`**. Core/A/C, Mongo, MinIO, Neo4j và app ở A. Không bật profile `local-site-b`, không chạy lại Site B local để thay cho máy B. File `docs/RUN.md` là luồng legacy 576xx, không phải cấu hình này.

Mở PostgreSQL Site B trên máy B bằng cấu hình polyglot B mà bạn đã triển khai. Sau đó, nếu các service trên A đang dừng:

```bash
dca up -d --wait --wait-timeout 240 core site-a site-c mongo neo4j minio tools
dca up -d --wait --wait-timeout 180 backend worker frontend
curl -fsS http://localhost:57780/health/ready
curl -fsS http://localhost:57780/health/capabilities
```

Chỉ mở app sau khi Site B đã lên. Không seed lại chỉ để khởi động. Các địa chỉ ứng dụng mặc định 57700/57780; nếu đã có overlay cổng khác, phải thêm **cùng overlay đó** vào hàm `dca` và thay URL tương ứng.

Kiểm tools thực sự trỏ tới B từ xa, chỉ in host/port/database, không in password:

```bash
dca exec -T tools python - <<'PY'
from sqlalchemy.engine import make_url
from app.buckets.db import site_urls
for site,dsn in site_urls().items():
    u=make_url(dsn)
    print(site,u.host,u.port,u.database,u.username)
PY
```

**Đạt:** B là `192.168.56.101`, port 57732, database `oldshop_2`. Nếu B vẫn là `site-b`, đang dùng cấu hình local hoặc tools chưa được recreate với overlay remote; kiểm cấu hình trước mọi bài move/backup. Sau sửa cấu hình, recreate tools khi không có tác vụ seed/move/restore đang chạy.

## 2. Indexing: cấu hình, thuật toán và ba loại hash khác nhau

### 2.1. File nào quyết định index?

| File | Ý nghĩa |
|---|---|
| [catalog.json](../database/indexing/catalog.json) | Catalog nền: tên bảng/collection, key, method, unique, predicate, sort, wildcard/text |
| [bucket.json](../database/indexing/bucket.json) | Bổ sung index cho directory, bucket, outbox/delivery và metadata pending |
| [catalog.schema.json](../database/indexing/catalog.schema.json) | JSON schema kiểm cấu hình index |
| [index_config.py](../backend/app/services/index_config.py) | Model validate, default method, chuẩn hóa và tính digest |
| [snapshots](../database/indexing/snapshots) | Snapshot release bất biến để phát hiện drift |
| [015_index_release.sql](../database/distributed/bucket/015_index_release.sql) | Binding revision/hash của catalog bucket và catalog nền trong SQL |
| [bucket_indexes.py](../backend/scripts/bucket_indexes.py) | Inventory/verify đúng các core/site active, Mongo và Neo4j; hỗ trợ EXPLAIN |
| [001_schema.cypher](../database/neo4j/001_schema.cypher) | Constraint và full-text index Neo4j |

`scopes.json` mô tả các scope FDW/fragmentation v1; topology bucket mới được verifier phát hiện từ `site_registry`. Không dùng DSN lab v1 để nghiệm thu A/B bucket.

### 2.2. Thuật toán/key đã chọn

| Engine / workload | Cấu hình có trong source | Lý do / giới hạn |
|---|---|---|
| PostgreSQL equality/range/sort | B-tree; method mặc định của `PGIndex` là `btree` | Hợp cho ID, quan hệ, lọc khoảng, sort có thứ tự phù hợp |
| Catalogue theo bucket | `product_bucket_date(bucket_id, created_at DESC, product_id) WHERE NOT is_deleted` | Lọc bucket rồi lấy trang mới nhất; index đặt ở owner |
| PostgreSQL text | GIN tsvector title; GIN trigram title/description | Phải dùng đúng biểu thức/operator tương thích; không phải mọi LIKE đều dùng được |
| Worker queue | B-tree composite target/available_at/event_id, partial `status='pending'` | Tìm việc đến hạn, giảm tập đang xử lý |
| Mongo product identity | `product_id_1`, unique `{product_id:1}` | Tìm đúng một document, ngăn trùng identity |
| Mongo category + brand | `{category_id:1,'attributes.brand':1}` | Equality theo category/brand; kiểm prefix và plan thật |
| Mongo trường động | `{'attributes.$**':1}` | Wildcard cho thuộc tính động; không thay mọi compound/sort index |
| Mongo media reference | `{'images.key':1}`, partial `deleted:false` | Tra product đang dùng object key; array có thể trở thành multikey |
| Mongo text | Text index description/tags | Khác full-text caption/description ảnh ở Neo4j |
| Neo4j identity / text | Unique key constraints; full-text `image_metadata_text` | Graph traversal theo identity và tìm token ảnh; không có vector index trong luồng hiện tại |

PostgreSQL B-tree hỗ trợ equality/range, GIN cho giá trị chứa nhiều thành phần; xem [PostgreSQL 16 Index Types](https://www.postgresql.org/docs/16/indexes-types.html). Mongo chọn loại index bằng key/options, không cấu hình `USING gin` như PostgreSQL. Catalog Mongo hiện chỉ cho hướng `1/-1/text`, **không khai báo hashed index**; không cần tự chọn một hàm băm cho mỗi index.

Các index có thứ tự/compound Mongo dùng cấu trúc B-tree, xem [MongoDB Indexes](https://www.mongodb.com/docs/manual/indexes/). Khi thiết kế, lựa chọn của bạn là field, thứ tự key, unique/partial/wildcard/text theo workload; không phải thay thuật toán nội bộ của engine bằng SHA-256.

Hai ví dụ cấu hình tương ứng với ý nghĩa khai báo đang có; đây là phần tử của catalog, **không dùng để ghi đè toàn bộ file catalog**:

```json
{
  "name": "product_bucket_date",
  "table": "product",
  "method": "btree",
  "keys": [
    {"column": "bucket_id", "order": "ASC"},
    {"column": "created_at", "order": "DESC"},
    {"column": "product_id", "order": "ASC"}
  ],
  "predicate": {"column": "is_deleted", "op": "eq", "value": false}
}
```

```json
{
  "collection": "product_details",
  "keys": [["product_id", 1]],
  "options": {"name": "product_id_1", "unique": true}
}
```

### 2.3. Hash dùng để làm gì?

1. **Digest cấu hình index:** SHA-256 trên JSON đã validate và chuẩn hóa (`sort_keys=True`, separator cố định), để phát hiện cấu hình lệch release. Không phải thuật toán tìm bản ghi. `sha256sum file.json` tính raw bytes nên có thể khác digest ngữ nghĩa do whitespace/default fields.
2. **Hash phân bucket:** SHA-256 chuỗi `oldshop:seller:v1:{global_seller_id}`, lấy 8 byte đầu unsigned big-endian, modulo 256. Đây là routing seller, độc lập với B-tree/GIN/Mongo index.
3. **Hash query shape trong Mongo explain:** engine có thể trả `queryHash`/`planCacheShapeHash`/`queryShapeHash` tùy phiên bản. Đây là nhận diện hình dạng truy vấn, không phải hash release và không phải bucket ID.

In digest đúng bằng code source:

```bash
dca exec -T tools python - <<'PY'
from app.services.index_config import DATABASE_DIR,load_catalog
for name in ('catalog.json','bucket.json'):
    c=load_catalog(DATABASE_DIR/'indexing'/name)
    print(name,c.revision,c.digest())
PY
dca exec -T tools python -m scripts.bucket_indexes --explain
```

Trong Query Tool của core, rồi các site:

```sql
SELECT revision,sha256,base_sha256,applied_at FROM bucket_index_release;
```

Binding source hiện ghi bucket digest `d927a47f0093b1964f76c8a4f8afe0a6a7bcfe25f8c9c3d19c5c9e56abc9af3e` và base digest `125d9b89525872562a16487acf71ead0d76404267abf4819c33989d7234a9784`. Dùng lệnh tính lại và so với database; không chỉ copy chuỗi này làm evidence PASS.

Nếu cần index mới: đo truy vấn → chọn key/method/predicate → cập nhật catalog bằng release/snapshot/migration **mới** → áp dụng vào đúng scope → verify → đo lại. Không sửa migration/snapshot đã áp dụng hoặc `createIndex/dropIndex` tùy ý để demo.

## 3. Lệnh mongosh để chứng minh index được sử dụng

### 3.1. Kết nối

Chạy terminal trên A, nhập `BUCKET_MONGO_PASSWORD` khi được hỏi:

```bash
mongosh 'mongodb://127.0.0.1:57717/?authSource=admin' \
  --username bucket_admin --password
```

Trong Compass có thể dùng **Open MongoDB Shell** của kết nối đã cấu hình. Dán các lệnh sau vào mongosh, không dán vào Bash:

```javascript
use oldshop_polyglot
db.product_details.getIndexes()
db.product_details.countDocuments({deleted:false})

const demo = db.product_details.findOne({deleted:false});
if (!demo) throw new Error('Chưa có document active');
const q = {product_id:demo.product_id};

// Planner tự chọn.
db.product_details.find(q).explain('executionStats')
// Cùng filter, cố ý quét tự nhiên để có baseline không dùng index.
db.product_details.find(q).hint({$natural:1}).explain('executionStats')
// Cùng filter, chỉ định index có sẵn; không tạo index mới.
db.product_details.find(q).hint('product_id_1').explain('executionStats')
```

**Đọc:** `winningPlan`, `indexName`, `IXSCAN/COLLSCAN` hoặc stage tương đương, `nReturned`, `totalKeysExamined`, `totalDocsExamined`, `executionTimeMillis`. Với lookup ID có một kết quả, index nên giảm số document examined so với quét toàn collection. 0 ms có thể là độ phân giải đồng hồ/dataset nhỏ, không chứng minh query không tốn chi phí.

Ví dụ dùng brand **thực**, không hardcode một thương hiệu không tồn tại:

```javascript
const branded = db.product_details.findOne({deleted:false,'attributes.brand':{$exists:true}});
if (branded) {
  const qb = {deleted:false,category_id:branded.category_id,'attributes.brand':branded.attributes.brand};
  printjson(db.product_details.find(qb).limit(20).explain('executionStats'));
  printjson(db.product_details.find(qb).limit(20).hint({$natural:1}).explain('executionStats'));
  printjson(db.product_details.find(qb).limit(20).hint('category_id_1_attributes.brand_1').explain('executionStats'));
}
```

Chạy bộ lệnh đã chuẩn bị, gồm lookup ID, compound category/brand, wildcard color nếu có và index usage:

```javascript
load('/DUONG_DAN_TUYET_DOI_DEN_REPO/docs/demo/mongodb_indexing.mongosh.js')
```

File [mongodb_indexing.mongosh.js](demo/mongodb_indexing.mongosh.js) chỉ đọc. Lệnh `load` dùng đường dẫn của máy đang chạy mongosh/Compass. Có thể dán nội dung file vào shell nếu không tiện dùng đường dẫn.

Không drop index để tạo baseline: `$natural` đủ cho phép so sánh. `explain` không dùng/ghi plan cache như một request bình thường; `hint` còn bỏ qua phần chọn plan. Vì vậy ghi riêng **plan efficiency** và **độ trễ API thực**, không tuyên bố một lần explain là benchmark production. Tham khảo [Mongo Measure Index Use](https://www.mongodb.com/docs/manual/tutorial/measure-index-use/) và [Explain Results](https://www.mongodb.com/docs/manual/reference/explain-results/).

### 3.2. PostgreSQL cũng cần kiểm tra trên owner

Trong pgAdmin nối Site A hoặc B, chạy:

```sql
SELECT indexname,indexdef FROM pg_indexes WHERE schemaname='public' AND tablename='product';
-- Thay 10 bằng bucket thật thuộc owner đang nối.
EXPLAIN (ANALYZE,BUFFERS)
SELECT product_id FROM product WHERE NOT is_deleted AND bucket_id=10
ORDER BY created_at DESC,product_id LIMIT 20;
```

Lưu plan, actual rows, buffers, sort và execution time. Seq Scan có thể hợp lý trên bảng nhỏ. Để báo cáo tối ưu, chọn cùng query/dataset/limit/cache policy và nhiều lần đo; không đổi ngữ nghĩa filter giữa hai lần rồi so tốc độ.

## 4. Neo4j: cấu hình ở đâu và dùng vào việc gì?

### 4.1. Cấu hình và code thực thi

| Nơi | Nội dung |
|---|---|
| `deploy/docker-compose.bucket.yml` + overlay polyglot | Neo4j image, volume, Bolt nội bộ `bolt://neo4j:7687`, graph enabled, generation, bộ nhớ |
| `deploy/.env.polyglot` | `BUCKET_GRAPH_PASSWORD`, `BUCKET_DATASET`, `GRAPH_GENERATION` nếu đã đặt; không đưa password vào báo cáo |
| `backend/app/core/config.py` | `GRAPH_ENABLED`, `NEO4J_URI/USER/PASSWORD/DATABASE`, timeout, generation |
| `database/neo4j/001_schema.cypher` | Unique constraints `key` và full-text trên Image |
| `backend/scripts/graph.py` | Init, status, worker, incremental, reconcile, rebuild, retry-dead |
| `backend/app/buckets/projection.py` | Đọc outbox/metadata pending, route nguồn, retry/ACK |
| `backend/app/services/neo4j.py` | MERGE node/edge, metadata projection, tìm kiếm và related query |
| `backend/app/buckets/api.py` | Endpoint graph; revalidate ứng viên bằng SQL/Mongo |

Mở **http://localhost:57774**, kết nối `bolt://localhost:57787`, user `neo4j`, password từ `BUCKET_GRAPH_PASSWORD`. Core có `graph_projection_state`; namespace là `dataset:generation`, ví dụ `demo-v3-polyglot:g1`. Không đếm lẫn generation restore cũ.

### 4.2. Luồng hoạt động

![Luồng Neo4j](diagram/polyglot/11_neo4j_flow.png)

1. Sửa business fields qua API → SQL ghi cùng outbox. Sửa annotation ảnh qua API → Mongo tăng `metadata_revision` và đặt pending.
2. Worker đọc nguồn, lấy product/image membership tại owner và metadata Mongo, gọi Neo4j service.
3. Service tạo/cập nhật graph theo key `dataset:generation:kind:id`; dữ liệu quan hệ gồm:
   - `(User)-[:SELLS]->(Product)-[:IN_CATEGORY]->(Category)` và `(Product)-[:HAS_IMAGE]->(Image)`.
   - `(User)-[:PLACED]->(Order)-[:HAS_ITEM]->(OrderItem)-[:OF_PRODUCT]->(Product)`.
   - `(User)-[:WROTE]->(Review)-[:REVIEWS]->(Product)`.
4. Thành công mới ACK; metadata ACK còn kiểm đúng revision và membership. Graph lỗi được retry, không biến Neo4j thành nguồn quyết định tồn kho.
5. `/api/v1/images/search` dùng full-text caption/description; `/products/{id}/related` dùng quan hệ category và tín hiệu đồng mua của đơn đã giao. API lọc lại SQL/Mongo trước khi trả kết quả.

Đây là **tìm từ khóa trên metadata ảnh và truy vấn quan hệ**, không phải AI nhận dạng pixel hay vector similarity.

### 4.3. Minh chứng nên demo

Trong core Query Tool:

```sql
SELECT * FROM graph_projection_state;
SELECT target,status,count(*) FROM app_delivery GROUP BY target,status;
```

Trong terminal A:

```bash
dca exec -T tools python -m scripts.graph status
```

Trong Neo4j Browser, chạy riêng từng lệnh trong [neo4j_queries.cypher](demo/neo4j_queries.cypher). Đầu tiên lấy product ID thật trong đúng namespace, rồi đổi `$pid`.

Có thể thử trực tiếp trên frontend tại `http://localhost:57700`: đăng nhập người bán, vào `/seller/product-manage`, chọn **Đăng sản phẩm mới** và tải ảnh. Mỗi ảnh đã chọn có ô **Chú thích ngắn** và **Mô tả chi tiết ảnh**. Đây là metadata từng ảnh; ô **Mô tả sản phẩm** chỉ ghi mô tả chung và không được dùng cho tìm từng ảnh bằng Neo4j.

Điền một từ khóa riêng như `demoneoalpha` vào chú thích rồi lưu sản phẩm. Giao diện tạo sản phẩm trước để nhận ID ảnh, sau đó lưu annotation qua `PUT /api/v1/products/{pid}/images/metadata`. Backend có thể khởi tạo document hợp lệ nếu ETL chưa tạo; các lần ETL sau giữ nguyên annotation. Nếu bước lưu annotation lỗi, form giữ nội dung và nút **Lưu mô tả ảnh** thử lại trên cùng sản phẩm đã tạo. Không cần đăng lại sản phẩm.

Sau khi sản phẩm được duyệt, đang hiển thị và worker đã đồng bộ, vào `/shop`, chọn **Tìm từng ảnh theo chú thích và mô tả (theo từ khóa)** và tìm `demoneoalpha`. Network phải có response `/api/v1/images/search` với `items` chứa đúng `image_id`/`product_id`. Preview của một request `.jpg` chỉ chứng minh file ảnh tải được. Có thể sửa annotation sau đó bằng nút **Mô tả ảnh** ở danh sách sản phẩm.

Demo xác định graph thật sự được ứng dụng sử dụng:

1. Chọn product fixture do seller sở hữu, đã được duyệt, có ảnh. Ghi `product_id`, `image_id`, namespace và metadata revision trước.
2. Đăng nhập seller trên Swagger, gọi `PUT /api/v1/products/{pid}/images/metadata` với array chứa `image_id` thực, caption duy nhất `manualneo20261128alpha`. API **thay thế bộ annotation**, nên gửi đủ entry muốn giữ.
3. Mongosh: `db.product_details.findOne({product_id:ID_THUC},{image_metadata:1,metadata_revision:1,graph_pending_revision:1})`.
4. Browser: truy vấn Image của product, thấy caption/revision theo kịp Mongo; query full-text trả đúng image/product.
5. Gọi `http://localhost:57780/api/v1/images/search?q=manualneo20261128alpha`; lưu response và đối chiếu cùng IDs. Đây là bằng chứng từ API; ảnh chụp graph đơn lẻ chưa đủ.
6. Đổi caption sang token khác, chờ đồng bộ, token mới trả đúng fixture và token cũ không còn khớp nếu đã bỏ khỏi mọi description/caption.
7. Gọi `/api/v1/products/ID_THUC/related`; so kết quả với Cypher theo category/đơn đã giao. Rỗng có thể do không có ứng viên phù hợp, không tự kết luận graph lỗi.

Source hiện dùng `CYPHER 5` và `db.index.fulltext.queryNodes`. Giữ Cypher 5 cho các query kèm tài liệu; Neo4j mới có SEARCH ở Cypher 25 nhưng không cần đổi code để thực hiện demo hiện tại. Xem [tài liệu full-text chính thức](https://neo4j.com/docs/cypher-manual/current/indexes/search-indexes/full-text-indexes/).

Lưu bảng: product/image ID, Mongo revision, Neo4j revision, pending trước/sau, token, HTTP status, IDs trả về và thời gian hội tụ. Không tự ghi con số latency/score minh họa thành kết quả thật.

## 5. Kiểm dữ liệu Site A và Site B

### 5.1. Kết nối trực tiếp từ pgAdmin/psql trên máy A

| Server | Host | Port | Database | User |
|---|---|---:|---|---|
| Core | 127.0.0.1 | 57730 | oldshop_core | bucket_admin |
| Site A | 127.0.0.1 | 57731 | oldshop_1 | bucket_admin |
| Site B remote | 192.168.56.101 | 57732 | oldshop_2 | bucket_admin |

Mật khẩu: credential admin PostgreSQL đã provision, hiện cấu hình qua `BUCKET_PG_PASSWORD`. Nếu máy B dùng secret riêng, nhập secret của B khi nối trực tiếp; tools remote DSN cũng phải được cấu hình đúng trước demo. Với `psql -W`, password được hỏi tương tác:

```bash
psql -h 127.0.0.1 -p 57731 -U bucket_admin -d oldshop_1 -W
psql -h 192.168.56.101 -p 57732 -U bucket_admin -d oldshop_2 -W
```

Hai lệnh mở hai phiên riêng. Trong pgAdmin, mở hai Query Tool cạnh nhau. Chạy file [postgres_sites.sql](demo/postgres_sites.sql) ở **cả A và B** để thấy identity, lease, product, image và reservation thực tế.

### 5.2. Một truy vấn điều khiển ở core

```sql
SELECT d.product_id,d.seller_id,d.bucket_id,b.owner_site_id,b.ownership_epoch,b.state
FROM catalogue_directory d JOIN bucket_assignment b USING(bucket_id)
WHERE d.lifecycle='active' ORDER BY d.product_id LIMIT 40;

SELECT owner_site_id,count(*) FROM bucket_assignment GROUP BY owner_site_id;
SELECT site_id,count(*) AS rows,count(DISTINCT product_id) AS unique_ids
FROM bucket_reporting.product GROUP BY site_id;
```

Đối chiếu **cùng product/bucket** với SQL ở từng site. Site có retained shadow vẫn có thể giữ row vật lý; chỉ lease active đúng mapping được tính là owner. Không cộng `count(*) FROM product` của hai site làm inventory chuẩn sau move. Nếu muốn chỉ tin chưa xóa/public, áp cùng điều kiện `is_deleted/status/visibility` ở cả phép so sánh.

Có thể kiểm remote SQL từ tools mà không cần biết container name trên B:

```bash
dca exec -T tools python - <<'PY'
from app.buckets.db import transaction,rows,one
for sid in ('A','B'):
    with transaction(sid) as c:
        print(sid,one(c,'SELECT current_database() AS db,inet_server_addr()::text AS address'))
        print(rows(c,"SELECT l.bucket_id,l.ownership_epoch,l.state,count(p.product_id) AS products "
            "FROM bucket_lease l LEFT JOIN product p USING(bucket_id) "
            "GROUP BY l.bucket_id,l.ownership_epoch,l.state ORDER BY l.bucket_id LIMIT 10"))
PY
```

**Đạt:** identity/dataset/core binding đúng, host B thật được dùng, bucket/product đúng owner; cùng một seller route ổn định theo bucket. Một host chạy nhiều container không tự chứng minh có hai máy vật lý; ghi rõ B là VM nếu đúng thực tế.

`inet_server_addr()` có thể trả IP nội bộ container; kết hợp nó với identity và host của kết nối pgAdmin/DSN, không dùng một IP Docker nội bộ làm bằng chứng địa chỉ máy vật lý.

## 6. Demo chuyển bucket A → B → A, không copy SQL thủ công

Đây là chuyển **quyền sở hữu dữ liệu đang phục vụ**. Dùng script `move_bucket`, không `INSERT ... SELECT` hoặc restore đè vào database owner.

Chọn một bucket active của A **có product** bằng core:

```sql
SELECT d.bucket_id,count(*) AS products
FROM catalogue_directory d JOIN bucket_assignment b USING(bucket_id)
WHERE b.owner_site_id='A' AND b.state='active' AND d.lifecycle='active'
GROUP BY d.bucket_id ORDER BY d.bucket_id LIMIT 10;
```

Ghi các product/image IDs, object keys, quantity, reservation, epoch và counts trước move. Trong terminal A, chọn bucket thật:

```bash
DEMO_BUCKET=10  # THAY bằng kết quả vừa chọn
DEMO_STAMP=$(date +%Y%m%d-%H%M%S)
dca stop -t 60 frontend backend worker

dca exec -T tools python -m scripts.move_bucket plan \
  --bucket "$DEMO_BUCKET" --to-site B --output "/tmp/move-ab-$DEMO_STAMP.json"
dca exec -T tools python -m scripts.move_bucket apply --plan "/tmp/move-ab-$DEMO_STAMP.json"
dca exec -T tools python -m scripts.graph reconcile
dca exec -T tools python -m scripts.verify_seed --include-graph
dca up -d --wait --wait-timeout 180 backend worker frontend
```

Chỉ chạy apply sau plan thành công. Nếu một bước lỗi, lưu lỗi/operation ID và xử lý; không tiếp tục như đã PASS. Sau khi an toàn, luôn đưa app trở lại hoặc thông báo rõ cửa sổ bảo trì còn mở.

Khi thầy quan sát, query lại cả hai site và core cho bucket đó:

```sql
-- Core
SELECT * FROM bucket_assignment WHERE bucket_id=10;
SELECT operation_id,bucket_id,source_site,target_site,old_epoch,state FROM bucket_moves ORDER BY updated_at DESC;
SELECT site_id,product_id,bucket_id,ownership_epoch FROM bucket_reporting.product WHERE bucket_id=10;
-- Trên từng site
SELECT * FROM bucket_lease WHERE bucket_id=10;
SELECT product_id,seller_id,bucket_id,quantity FROM product WHERE bucket_id=10 ORDER BY product_id;
```

**Kết quả cần thấy:** core owner=B, epoch tăng; A frozen, B active; row/object IDs giữ nguyên; B có product/image/reservation/stock operation đã copy; FDW chỉ đếm owner B. Mở lại UI, đọc/sửa fixture qua API để chứng minh app route tới B. Bản A giữ lại là shadow phục hồi, không phải lỗi nhân bản owner.

Chuyển ngược, dùng **plan mới** và epoch hiện tại:

```bash
DEMO_RETURN_STAMP=$(date +%Y%m%d-%H%M%S)
dca stop -t 60 frontend backend worker
dca exec -T tools python -m scripts.move_bucket plan \
  --bucket "$DEMO_BUCKET" --to-site A --output "/tmp/move-ba-$DEMO_RETURN_STAMP.json"
dca exec -T tools python -m scripts.move_bucket apply --plan "/tmp/move-ba-$DEMO_RETURN_STAMP.json"
dca exec -T tools python -m scripts.graph reconcile
dca exec -T tools python -m scripts.verify_seed --include-graph
dca up -d --wait --wait-timeout 180 backend worker frontend
```

Nếu apply dở dang: `dca exec -T tools python -m scripts.move_bucket resume --operation-id UUID_THUC`. Không tự chỉnh epoch/lease bằng UPDATE và không dùng lại plan A→B cũ cho lần chuyển mới.

Demo này có cửa sổ dừng writer để dễ đối soát. Không báo cáo nó như đã chứng minh live move dưới tải đồng thời hoặc automatic failover. MinIO dùng chung trên A, nên move bucket **không di chuyển bytes MinIO sang B**; references vẫn ổn định.

## 7. Backup dữ liệu A/B và phục hồi bản sao trên phía ngược lại

**Phân biệt:** move bucket ở mục 6 thay owner đang hoạt động; backup/restore ở mục này tạo archive/database clone để chứng minh copy/phục hồi. Clone không được tự đưa vào routing. Không restore đè `oldshop_1`, `oldshop_2` hay `oldshop_core` trong demo.

### 7.1. Client PostgreSQL 16 và nơi lưu archive trên A

Dùng image postgres:16-alpine có sẵn trong topology để client/dump/restore cùng major version với server. Cách dưới chạy trên Linux A với `--network host`; không dùng pg_restore 16 đọc archive tạo bởi client 17.

```bash
pg16() {
  docker run --rm -i --network host -e PGPASSWORD postgres:16-alpine "$@"
}
umask 077
BACKUP_STAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_DIR="$HOME/oldshop-backups/$BACKUP_STAMP"
mkdir -p "$BACKUP_DIR"
read -r -s -p 'Password bucket_admin: ' PGPASSWORD
printf '\n'
export PGPASSWORD
```

Đây là password dùng để kết nối PostgreSQL, không phải mật khẩu SSH hay demo user. Nếu B có password khác, đọc lại `PGPASSWORD` tương ứng trước từng lệnh nối B; không đưa secret trực tiếp vào command history.

Đóng writer trước khi muốn đối soát các site tại cùng mốc nghiệp vụ:

```bash
dca stop -t 60 frontend backend worker
pg16 pg_dump -h 127.0.0.1 -p 57731 -U bucket_admin -d oldshop_1 \
  --format=custom --no-owner --no-acl > "$BACKUP_DIR/site-A.dump"
pg16 pg_dump -h 192.168.56.101 -p 57732 -U bucket_admin -d oldshop_2 \
  --format=custom --no-owner --no-acl > "$BACKUP_DIR/site-B.dump"
sha256sum "$BACKUP_DIR/site-A.dump" "$BACKUP_DIR/site-B.dump"
```

`pg_dump -h B ... > file-tren-A` đã truyền backup của database B qua mạng về A. Dump thất bại có thể để lại file rỗng/thiếu; chỉ restore khi exit code thành công và archive liệt kê được bằng `pg16 pg_restore --list < ...`.

### 7.2. Phục hồi bản sao A trên PostgreSQL B

```bash
CLONE_A_ON_B="demo_backup_a_on_b_$(date +%Y%m%d%H%M%S)"
pg16 createdb -h 192.168.56.101 -p 57732 -U bucket_admin "$CLONE_A_ON_B"
pg16 pg_restore -h 192.168.56.101 -p 57732 -U bucket_admin -d "$CLONE_A_ON_B" \
  --no-owner --no-acl --exit-on-error < "$BACKUP_DIR/site-A.dump"
pg16 psql -h 192.168.56.101 -p 57732 -U bucket_admin -d "$CLONE_A_ON_B" \
  -v ON_ERROR_STOP=1 -c 'SELECT current_database(),count(*) FROM product;'
```

Clone giữ identity nguồn A vì đó là bản phục hồi nguyên dữ liệu A trên máy B; **không phải một Site B mới đã bind**. Không sửa identity để biến clone thành owner bằng tay. Với dữ liệu có nhiều ràng buộc/chức năng, giữ toàn bộ dump thay vì chỉ copy bảng product.

### 7.3. Phục hồi bản sao B trên PostgreSQL A

```bash
CLONE_B_ON_A="demo_backup_b_on_a_$(date +%Y%m%d%H%M%S)"
pg16 createdb -h 127.0.0.1 -p 57731 -U bucket_admin "$CLONE_B_ON_A"
pg16 pg_restore -h 127.0.0.1 -p 57731 -U bucket_admin -d "$CLONE_B_ON_A" \
  --no-owner --no-acl --exit-on-error < "$BACKUP_DIR/site-B.dump"
pg16 psql -h 127.0.0.1 -p 57731 -U bucket_admin -d "$CLONE_B_ON_A" \
  -v ON_ERROR_STOP=1 -c 'SELECT current_database(),count(*) FROM product;'
```

Đối soát thêm count product_image, reservations, quantities và nội dung từng bảng/fixture giữa nguồn và clone; chỉ count product bằng nhau chưa chứng minh mọi byte/nội dung đúng. Trong pgAdmin, refresh Databases để thầy thấy database clone ở phía đối diện. Các clone không được query bằng router ứng dụng vì giữ binding nguồn; dùng pgAdmin/psql trực tiếp để kiểm archive.

Kết thúc, cả khi có bước restore lỗi và đã xác định nguồn còn an toàn:

```bash
unset PGPASSWORD
dca up -d --wait --wait-timeout 180 backend worker frontend
```

### 7.4. Nếu muốn nhìn thấy file backup nằm trên máy B

Điền user SSH thật; user này cần quyền ghi thư mục home, không cần là PostgreSQL user:

```bash
B_SSH='TEN_USER_SSH@192.168.56.101'
ssh "$B_SSH" 'umask 077; mkdir -p oldshop-demo-backups'
scp "$BACKUP_DIR/site-A.dump" "$B_SSH:oldshop-demo-backups/site-A-$BACKUP_STAMP.dump"
ssh "$B_SSH" "sha256sum oldshop-demo-backups/site-A-$BACKUP_STAMP.dump"
# Copy ngược file và kiểm lại checksum:
scp "$B_SSH:oldshop-demo-backups/site-A-$BACKUP_STAMP.dump" "$BACKUP_DIR/site-A-roundtrip.dump"
sha256sum "$BACKUP_DIR/site-A.dump" "$BACKUP_DIR/site-A-roundtrip.dump"
```
cách khác cho máy B

```bash
A_SSH='xx@xxx.xxx.xx.x'
BACKUP_STAMP='20261203-000118'
A_BACKUP_DIR="/home/phat/oldshop-backups/$BACKUP_STAMP"
B_BACKUP_DIR="$HOME/oldshop-demo-backups"

umask 077
mkdir -p "$B_BACKUP_DIR"

scp "${A_SSH}:${A_BACKUP_DIR}/site-A.dump" "$B_BACKUP_DIR/site-A-${BACKUP_STAMP}.dump"
scp "${A_SSH}:${A_BACKUP_DIR}/site-B.dump" "$B_BACKUP_DIR/site-B-${BACKUP_STAMP}.dump"

sha256sum "$B_BACKUP_DIR/site-A-${BACKUP_STAMP}.dump" "$B_BACKUP_DIR/site-B-${BACKUP_STAMP}.dump"
```

```bash
scp "$B_BACKUP_DIR/site-A-${BACKUP_STAMP}.dump" "${A_SSH}:${A_BACKUP_DIR}/site-A-roundtrip.dump"
scp "$B_BACKUP_DIR/site-B-${BACKUP_STAMP}.dump" "${A_SSH}:${A_BACKUP_DIR}/site-B-roundtrip.dump"
```

Xác nhận nguyên vẹn trên máy A
```bash
BACKUP_DIR='/home/phat/oldshop-backups/20261203-000118'

sha256sum "$BACKUP_DIR/site-A.dump" "$BACKUP_DIR/site-A-roundtrip.dump"

sha256sum "$BACKUP_DIR/site-B.dump" "$BACKUP_DIR/site-B-roundtrip.dump"

cmp --silent "$BACKUP_DIR/site-A.dump" "$BACKUP_DIR/site-A-roundtrip.dump" && echo 'Site A: file truyền hai chiều nguyên vẹn'

cmp --silent "$BACKUP_DIR/site-B.dump" "$BACKUP_DIR/site-B-roundtrip.dump" && echo 'Site B: file truyền hai chiều nguyên vẹn'
```


Đây là minh chứng truyền archive hai chiều, không phải đồng bộ ownership. Archive có dữ liệu hệ thống; giữ thư mục private. Chưa cấu hình SSH thì dùng lệnh pg_dump/restore qua TCP ở trên, không cần cài SSH chỉ để chuyển dữ liệu database.

### 7.5. Backup/restore cả hệ polyglot

Các dump riêng ở trên không chứa bytes MinIO, Mongo hoặc toàn bộ core, nên không đủ phục hồi ứng dụng. Script hiện có hỗ trợ dump/clone/reconcile cả topology qua DSN, gồm B remote:

```bash
dca stop -t 60 frontend backend worker
dca up -d --wait --wait-timeout 120 restore-minio
dca run --rm restore-minio-init
dca exec -T tools python -m scripts.graph reconcile
dca exec -T tools python -m scripts.bucket_backup_check \
  --output "/tmp/full-restore-$(date +%Y%m%d-%H%M%S)" --restore-endpoint restore-minio:9000
dca up -d --wait --wait-timeout 180 backend worker frontend
```

Script tạo SQL/Mongo clone, kiểm byte object trên MinIO riêng, dựng graph generation riêng và kiểm HTTP ở đích phục hồi. Không thay thế việc cutover/HA; máy B phải cho tools đủ quyền tạo database clone. Lưu report JSON đã lọc, không công khai raw dump hoặc credential.

## 8. JSON: cách tổ chức và Class Diagram

Swagger mô tả **request/response API**; document Mongo có contract riêng. GET product ghép dữ liệu SQL + Mongo nên không thể dùng response API làm nguyên document Mongo để validate.

### 8.1. Tổng quát sáu document và object nhúng

![Class Diagram JSON tổng quát](diagram/polyglot/09_json_class_overview.png)

[SVG phóng to](diagram/polyglot/09_json_class_overview.svg) · [Mermaid chỉnh sửa](diagram/polyglot/09_json_class_overview.mmd).

| Collection theo source hiện tại | Model |
|---|---|
| `product_details` | ProductDetails |
| `order_snapshots` | OrderSnapshot |
| `reviews` | ReviewDocument |
| `system_logs` | SystemLogDocument |
| `violation_logs` | ViolationLogDocument |
| `contact_messages` | ContactMessageDocument |

Mũi tên tam giác thể hiện kế thừa contract; hình thoi đen là object/array nhúng trong document, không phải FK database. `0..*`, `0..1`, `1..*` là bội số. Sơ đồ tổng quát chọn các field chính; nullability, giới hạn và field đầy đủ nằm trong `backend/app/schemas/documents.py`.

### 8.2. Chi tiết document sản phẩm

![Class Diagram product JSON](diagram/polyglot/10_json_product_detail.png)

[SVG phóng to](diagram/polyglot/10_json_product_detail.svg) · [Mermaid](diagram/polyglot/10_json_product_detail.mmd).

Điểm cần giải thích trước thầy:

- `_id`, `schema_version`, `deleted` là envelope dùng chung. Version document khác version seed recipe/index release.
- ProductDetails nhúng condition/dimensions, array image references và annotations; attributes là object linh hoạt nhưng outer schema vẫn strict.
- `images[].bucket/key` trỏ tới MinIO; `image_id` nối với membership SQL. `image_metadata` dùng cùng ID, không lưu ảnh binary.
- Metadata revision và catalogue revision là hai bộ đếm khác nhau; không yêu cầu bằng nhau. ETL provenance cho biết thời điểm/bản nguồn.
- OrderSnapshot nhúng buyer/items/payments để đọc thuận tiện; tiền `_vnd` là integer, không phải giá float tùy ý. Snapshot giữ semantics khác field có hậu tố `_current`.
- JSON truyền datetime ISO-8601 có timezone, Mongo lưu BSON Date. BSON Extended JSON như `$date` là dạng export, không phải API yêu cầu client gửi `{ "$date": ... }` ở mọi field datetime.

### 8.3. Kiểm contract thay vì chỉ nhìn Swagger

Trong mongosh:

```javascript
db.getCollectionNames()
db.getCollectionInfos({name:'product_details'})
db.product_details.findOne({deleted:false})
db.order_snapshots.findOne({deleted:false})
```

Trong terminal A, validate sáu collection bằng model tương ứng, không sửa dữ liệu:

```bash
dca exec -T tools python - <<'PY'
import json
from datetime import datetime
from app.services.mongo import get_database
from app.schemas.documents import DOCUMENT_MODELS
db=get_database()
def encode(v):
    if isinstance(v,datetime): return v.isoformat()
    raise TypeError(type(v).__name__)
for name,model in DOCUMENT_MODELS.items():
    count=0
    for doc in db[name].find({}):
        model.model_validate_json(json.dumps(doc,default=encode))
        count+=1
    print(name,'PASS' if count else 'NO_DOCUMENTS',count)
PY
dca exec -T tools python -m scripts.verify_seed --include-graph
```

Nếu collection rỗng, `NO_DOCUMENTS` chưa chứng minh dữ liệu mẫu đã hợp lệ. Strict model đúng kiểu chưa đủ kiểm product/image ID tồn tại hoặc checksum object; verifier và đối chiếu cross-store mới bổ sung phần đó.

## 9. Hồ sơ mang đi báo cáo

1. Hai ảnh Query Tool A/B với `current_database`, server address, identity và cùng bucket/product IDs.
2. Index catalog + digest binding + bảng query/filter/plan/nReturned/keys/docs examined; tách cấu hình đạt khỏi hiệu năng chưa đo tải.
3. Graph view trước/sau sửa caption; Cypher trả IDs/revision, API trả cùng fixture. Không dùng ảnh graph generation khác.
4. Class Diagram tổng quát + product; một document thật đã ẩn dữ liệu nhạy cảm và kết quả validate.
5. Move A→B→A: owner/epoch/lease trước–sau, dữ liệu/IDs không đổi, API tiếp tục đọc đúng owner.
6. Backup/restore: nguồn, đích clone, archive SHA-256, count/nội dung đối chiếu, trạng thái phục hồi; tách clone restore khỏi chuyển owner.

Các script query kèm tài liệu chỉ đọc. Các lệnh `move_bucket`, `createdb`, `pg_restore`, backup-check và dừng service là thao tác người trình diễn chủ động thực hiện trong lab. Tài liệu không tự chạy chúng và không biến kết quả chưa đo thành PASS.
