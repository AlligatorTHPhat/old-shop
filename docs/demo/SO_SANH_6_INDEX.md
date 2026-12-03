# Hướng dẫn demo so sánh 6 index tiêu biểu

## 1. Mục tiêu và cách thực hiện

Mỗi demo gồm hai lượt: **Chưa có index (mô phỏng không dùng index)** và **Có index**. Hai lượt dùng cùng dữ liệu, điều kiện lọc, cột trả về, thứ tự và giới hạn kết quả.

Các index vẫn tồn tại trong database. Lượt đầu chỉ thay đổi đường truy cập dữ liệu; không xóa index, không bỏ primary key hay unique constraint. Đây là so sánh cách thực thi truy vấn đọc, không đo chi phí tạo index hoặc chi phí ghi dữ liệu.

Tên `inx_product_catalogue` trong yêu cầu tương ứng với **`idx_product_catalogue`** trong source dự án.

| Index | Hệ quản trị | Cấu trúc / điều kiện |
| --- | --- | --- |
| `idx_product_catalogue` | PostgreSQL | B-tree `(category_id, created_at DESC)`, partial `status = 1 AND is_deleted = false` |
| `product_pkey` | PostgreSQL | Unique B-tree `(product_id)`, phục vụ primary key |
| `bucket_product_key` | Neo4j | Unique constraint trên `Product.key` và backing index |
| `idx_product_title_trgm` | PostgreSQL | GIN `(title gin_trgm_ops)`, partial `status = 1 AND is_deleted = false` |
| `product_bucket_date` | PostgreSQL | B-tree `(bucket_id, created_at DESC, product_id)`, partial `NOT is_deleted` |
| `idx_live_product_image_key` | MongoDB | Index `images.key: 1`, partial `{deleted: false}` |

### Chuẩn bị PostgreSQL

Mở pgAdmin Query Tool hoặc psql và kết nối **database site đang giữ sản phẩm cần demo**. Index ở database Core không chứng minh truy vấn trên bảng sản phẩm của site khác được tăng tốc.

```sql
SELECT current_database(), inet_server_addr(), inet_server_port(), current_user;

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'product'
  AND indexname IN (
    'idx_product_catalogue',
    'product_pkey',
    'idx_product_title_trgm',
    'product_bucket_date'
  )
ORDER BY indexname;

SELECT
    current_setting('enable_indexscan') AS index_scan,
    current_setting('enable_bitmapscan') AS bitmap_scan,
    current_setting('enable_indexonlyscan') AS index_only_scan,
    current_setting('enable_seqscan') AS sequential_scan;
```

Trước khi bắt đầu, bốn thiết lập trên nên là `on`. Nếu đã đổi thiết lập ở cấp session trong các demo trước, mở kết nối mới với cấu hình mặc định hoặc kiểm tra cấu hình trước khi đo.

Ở mỗi lượt **Chưa có index**, chạy toàn bộ khối từ `BEGIN` đến `ROLLBACK` trong cùng kết nối. `SET LOCAL` chỉ tác động trong transaction, và `ROLLBACK` khôi phục cấu hình trước đó. Nếu khối bị lỗi giữa chừng, chạy `ROLLBACK;` trước khi tiếp tục. Lượt **Có index** bên dưới cho optimizer tự chọn kế hoạch; phải kiểm tra tên index thực sự được dùng.

Các thiết lập này điều chỉnh lựa chọn của planner theo [tài liệu PostgreSQL về query planning](https://www.postgresql.org/docs/current/runtime-config-query.html).

## 2. `idx_product_catalogue` — lọc danh mục, lấy sản phẩm mới nhất

### Chọn dữ liệu demo

```sql
SELECT category_id, COUNT(*) AS total
FROM public.product
WHERE status = 1 AND is_deleted = false
GROUP BY category_id
ORDER BY total DESC
LIMIT 5;
```

Thay `2` trong **cả hai khối bên dưới** bằng một `category_id` có dữ liệu vừa tìm được.

### Chưa có index

```sql
BEGIN;

SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
SET LOCAL enable_indexonlyscan = off;

SELECT
    current_setting('enable_indexscan') AS index_scan,
    current_setting('enable_bitmapscan') AS bitmap_scan,
    current_setting('enable_indexonlyscan') AS index_only_scan;

EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title, created_at
FROM public.product
WHERE category_id = 2
  AND status = 1
  AND is_deleted = false
ORDER BY created_at DESC
LIMIT 20;

ROLLBACK;
```

### Có index

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title, created_at
FROM public.product
WHERE category_id = 2
  AND status = 1
  AND is_deleted = false
ORDER BY created_at DESC
LIMIT 20;
```

### Đọc kết quả

- Chưa dùng index: thường có `Seq Scan` hoặc `Parallel Seq Scan`, sau đó `Sort` để lấy sản phẩm mới nhất.
- Dùng đúng index: thường có `Index Scan using idx_product_catalogue`; thứ tự trong index có thể loại bước `Sort` riêng.
- So sánh `Execution Time`, `Buffers`, `Rows Removed by Filter` và số dòng trả về ở node trên cùng.

**Lời trình bày:** “Index cố định danh mục trước, rồi đọc ngày tạo giảm dần. Partial index chỉ chứa sản phẩm được duyệt và chưa xóa.”

## 3. `product_pkey` — tra cứu sản phẩm theo ID

### Chọn dữ liệu demo

```sql
SELECT product_id, title
FROM public.product
LIMIT 5;
```

Thay `101086` trong cả hai khối bằng một ID thực tại site đang kết nối.

### Chưa có index

```sql
BEGIN;

SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
SET LOCAL enable_indexonlyscan = off;

SELECT
    current_setting('enable_indexscan') AS index_scan,
    current_setting('enable_bitmapscan') AS bitmap_scan,
    current_setting('enable_indexonlyscan') AS index_only_scan;

EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title, price, quantity
FROM public.product
WHERE product_id = 101086;

ROLLBACK;
```

### Có index

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title, price, quantity
FROM public.product
WHERE product_id = 101086;
```

### Đọc kết quả

- Chưa dùng index: thường có `Seq Scan` và loại nhiều dòng qua `Filter`.
- Dùng đúng index: có `Index Scan using product_pkey` và `Index Cond: (product_id = ...)`.
- Hai lượt phải trả về một sản phẩm nếu ID còn tồn tại; đối chiếu buffers và thời gian thực thi.

**Lời trình bày:** “Primary key hỗ trợ tìm sản phẩm theo ID và đảm bảo ID duy nhất trong bảng tại site. Việc chọn đúng site vẫn do cơ chế routing của hệ thống.”

## 4. `bucket_product_key` — tra cứu node Product trong Neo4j

Chạy từng lệnh trong Neo4j Browser trên database chứa graph cần demo.

### Kiểm tra constraint và lấy key thật

```cypher
SHOW CONSTRAINTS
YIELD name, type, labelsOrTypes, properties
WHERE name = 'bucket_product_key'
RETURN name, type, labelsOrTypes, properties;
```

```cypher
SHOW INDEXES
YIELD name, type, state, labelsOrTypes, properties, owningConstraint
WHERE owningConstraint = 'bucket_product_key'
RETURN name, type, state, labelsOrTypes, properties, owningConstraint;
```

Backing index phải ở trạng thái `ONLINE`. Lấy một key đang tồn tại:

```cypher
CYPHER 5
MATCH (p:Product)
WHERE p.deleted = false AND p.visible = true
RETURN p.key AS product_key, p.product_id AS product_id, p.title AS title
LIMIT 5;
```

Dán nguyên key vừa lấy vào tham số, chạy riêng lệnh này:

```cypher
:param pkey => 'DAN_KEY_THUC_VAO_DAY';
```

### Chưa có index

`USING SCAN` buộc quét các node mang label `Product` rồi lọc theo key, theo [tài liệu Neo4j về planner hints](https://neo4j.com/docs/cypher-manual/5/indexes/performance-indexes/index-hints/).

```cypher
CYPHER 5
PROFILE
MATCH (p:Product)
USING SCAN p:Product
WHERE p.key = $pkey
RETURN p.product_id AS product_id, p.title AS title;
```

### Có index

```cypher
CYPHER 5
PROFILE
MATCH (p:Product)
WHERE p.key = $pkey
RETURN p.product_id AS product_id, p.title AS title;
```

Nếu muốn chỉ định index theo schema để minh họa, chạy thêm:

```cypher
CYPHER 5
PROFILE
MATCH (p:Product)
USING INDEX p:Product(key)
WHERE p.key = $pkey
RETURN p.product_id AS product_id, p.title AS title;
```

### Đọc kết quả

- Chưa dùng property index: thường có `NodeByLabelScan` và `Filter`.
- Dùng backing index của unique constraint: thường có `NodeUniqueIndexSeek` trên `Product(key)`.
- So sánh `DB Hits`, `Rows` và thời gian thực thi nếu giao diện hiển thị; giữ nguyên `$pkey`.
- Một số phiên bản có thể hiển thị tên operator quét khác. Kiểm tra chi tiết operator để xác nhận quét label hay seek theo `key`.

**Lời trình bày:** “Constraint đảm bảo key của Product duy nhất. Backing index giúp tìm node theo key thay vì quét mọi Product. Đây không phải index chia bucket.”

## 5. `idx_product_title_trgm` — tìm chuỗi trong tên sản phẩm

### Chọn dữ liệu demo

```sql
SELECT product_id, title
FROM public.product
WHERE status = 1 AND is_deleted = false
LIMIT 20;
```

Chọn một cụm từ có thật, chứa ít nhất 3 ký tự và tương đối đặc trưng. Thay `máy tính` trong cả hai khối bằng cùng cụm từ đó. Tránh từ quá phổ biến khiến query khớp phần lớn bảng.

### Chưa có index

```sql
BEGIN;

SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
SET LOCAL enable_indexonlyscan = off;

SELECT
    current_setting('enable_indexscan') AS index_scan,
    current_setting('enable_bitmapscan') AS bitmap_scan,
    current_setting('enable_indexonlyscan') AS index_only_scan;

EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title
FROM public.product
WHERE status = 1
  AND is_deleted = false
  AND title ILIKE '%máy tính%'
LIMIT 20;

ROLLBACK;
```

### Có index

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title
FROM public.product
WHERE status = 1
  AND is_deleted = false
  AND title ILIKE '%máy tính%'
LIMIT 20;
```

### Đọc kết quả

- Chưa dùng index: thường có `Seq Scan` và điều kiện `ILIKE` ở `Filter`.
- Dùng đúng index: thường có `Bitmap Index Scan on idx_product_title_trgm`, đi cùng `Bitmap Heap Scan` và `Recheck Cond`.
- So sánh buffers, số dòng bị loại và `Execution Time`.
- Query không có `ORDER BY`, nên hai lượt có thể trả về các tập con khác nhau khi có hơn 20 dòng khớp. Không dùng thứ tự hoặc danh sách ID để kết luận hai kế hoạch khác ngữ nghĩa.

**Lời trình bày:** “GIN lưu thông tin trigram để tìm ứng viên khớp chuỗi nằm giữa tên sản phẩm. PostgreSQL có thể kiểm tra lại điều kiện trên các dòng ứng viên.”

## 6. `product_bucket_date` — lấy sản phẩm mới nhất trong một bucket

### Chọn dữ liệu demo

```sql
SELECT bucket_id, COUNT(*) AS total
FROM public.product
WHERE is_deleted = false
GROUP BY bucket_id
ORDER BY total DESC
LIMIT 5;
```

Chọn bucket thuộc site owner đang kết nối, thay `10` trong cả hai khối bằng bucket đó.

### Chưa có index

```sql
BEGIN;

SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;
SET LOCAL enable_indexonlyscan = off;

SELECT
    current_setting('enable_indexscan') AS index_scan,
    current_setting('enable_bitmapscan') AS bitmap_scan,
    current_setting('enable_indexonlyscan') AS index_only_scan;

EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, created_at
FROM public.product
WHERE bucket_id = 10
  AND is_deleted = false
ORDER BY created_at DESC, product_id ASC
LIMIT 20;

ROLLBACK;
```

### Có index

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, created_at
FROM public.product
WHERE bucket_id = 10
  AND is_deleted = false
ORDER BY created_at DESC, product_id ASC
LIMIT 20;
```

### Đọc kết quả

- Chưa dùng index: thường có `Seq Scan` và `Sort`.
- Dùng đúng index: có thể có `Index Only Scan using product_bucket_date` hoặc `Index Scan using product_bucket_date`, không cần `Sort` riêng.
- Với `Index Only Scan`, xem thêm `Heap Fetches`: engine vẫn có thể phải truy cập heap để kiểm tra visibility.
- Predicate của index chỉ loại sản phẩm đã xóa. Nếu demo catalogue công khai, cần bổ sung `status = 1` vào cả hai lượt và đọc lại plan.

**Lời trình bày:** “Index lọc một bucket, đọc ngày tạo giảm dần và dùng product_id tăng dần để ổn định thứ tự khi ngày tạo trùng nhau.”

## 7. `idx_live_product_image_key` — tìm sản phẩm còn tham chiếu ảnh

Chạy trong mongosh hoặc shell của MongoDB Compass.

### Chọn database, kiểm tra index và lấy object key thật

Chạy riêng lệnh chọn database:

```javascript
use oldshop_polyglot
```

Sau đó chạy khối chuẩn bị một lần cho cả hai lượt:

```javascript
var imageDemoIndexes = db.product_details.getIndexes()
  .filter(i => i.name === "idx_live_product_image_key");

printjson(imageDemoIndexes);

if (imageDemoIndexes.length === 0) {
  throw new Error("Chưa có idx_live_product_image_key trên database này");
}

var imageDemoDoc = db.product_details.findOne({
  deleted: false,
  "images.0.key": { $exists: true, $type: "string" }
});

if (!imageDemoDoc) {
  throw new Error("Chưa có document chưa xóa chứa object key ảnh để demo");
}

var imageDemoFilter = {
  deleted: false,
  "images.key": imageDemoDoc.images[0].key
};

printjson(imageDemoFilter);
```

Giữ nguyên `imageDemoFilter` trong hai lượt. `deleted: false` phù hợp partial filter của index. Theo [tài liệu MongoDB về cursor.hint()](https://www.mongodb.com/docs/manual/reference/method/cursor.hint/), `$natural: 1` yêu cầu quét collection, còn tên index chỉ định index cần dùng.

### Chưa có index

```javascript
var imageDemoWithoutIndex = db.product_details
  .find(imageDemoFilter)
  .hint({ $natural: 1 })
  .explain("executionStats");

printjson(imageDemoWithoutIndex);
```

### Có index

```javascript
var imageDemoWithIndex = db.product_details
  .find(imageDemoFilter)
  .hint("idx_live_product_image_key")
  .explain("executionStats");

printjson(imageDemoWithIndex);
```

In bảng số liệu tóm tắt:

```javascript
printjson([
  {
    mode: "Chua dung index",
    nReturned: imageDemoWithoutIndex.executionStats.nReturned,
    totalKeysExamined: imageDemoWithoutIndex.executionStats.totalKeysExamined,
    totalDocsExamined: imageDemoWithoutIndex.executionStats.totalDocsExamined,
    executionTimeMillis: imageDemoWithoutIndex.executionStats.executionTimeMillis
  },
  {
    mode: "Co index",
    nReturned: imageDemoWithIndex.executionStats.nReturned,
    totalKeysExamined: imageDemoWithIndex.executionStats.totalKeysExamined,
    totalDocsExamined: imageDemoWithIndex.executionStats.totalDocsExamined,
    executionTimeMillis: imageDemoWithIndex.executionStats.executionTimeMillis
  }
]);
```

Có thể chạy thêm lượt optimizer tự chọn, tương tự các demo PostgreSQL:

```javascript
db.product_details.find(imageDemoFilter).explain("executionStats");
```

### Đọc kết quả

- Chưa dùng index: có `COLLSCAN`, thường `totalKeysExamined = 0` và phải xét nhiều document.
- Có index: có `IXSCAN` với `indexName: "idx_live_product_image_key"`, thường đi cùng `FETCH`.
- Hai lượt phải có cùng `nReturned` nếu dữ liệu không thay đổi. So sánh `totalDocsExamined` và thời gian.
- Vì `images` là array, index có thể là multikey; xem `isMultiKey` trong plan.
- Nếu plan không phản ánh hint, kiểm tra query settings/index filters trên database; đừng chỉ suy luận từ câu lệnh đã gửi.

**Lời trình bày:** “Index tra ngược từ object key ảnh sang các sản phẩm chưa xóa còn tham chiếu ảnh đó. Nó không chứa byte ảnh và không phải unique index.”

## 8. Nếu PostgreSQL vẫn chọn Seq Scan ở lượt có index

Bảng nhỏ, từ khóa khớp nhiều dòng hoặc `LIMIT` nhỏ có thể khiến quét tuần tự có chi phí thấp hơn. Được phép dùng index không có nghĩa optimizer luôn chọn index đó.

Để minh họa thêm đường truy cập qua index, dán **một query EXPLAIN đầy đủ ở mục tương ứng** vào khối dưới đây:

```sql
BEGIN;

SET LOCAL enable_indexscan = on;
SET LOCAL enable_bitmapscan = on;
SET LOCAL enable_indexonlyscan = on;
SET LOCAL enable_seqscan = off;

-- Dán một query EXPLAIN (ANALYZE, BUFFERS) đầy đủ vào đây.

ROLLBACK;
```

Khối này hạn chế lựa chọn quét tuần tự, không chỉ định chính xác index theo tên. Luôn đọc plan để xác nhận index được chọn. Ghi kết quả này là **“Có index — điều chỉnh planner để minh họa”**, tách khỏi kết quả optimizer tự chọn.

Nếu index không xuất hiện trong `pg_indexes`, cần áp dụng đúng migration/cấu hình index trước khi đo. Không dùng kết quả của một index khác để kết luận index đang demo có hiệu quả.

## 9. Ghi nhận và trình bày kết quả

1. Chọn tham số thật trước khi đo; giữ nguyên tham số trong mỗi cặp.
2. Dùng cùng database, dữ liệu và kết nối cho mỗi cặp. Đo trong khoảng dữ liệu ổn định.
3. Chạy khởi động mỗi biến thể một lần, rồi đo ít nhất 3 lần và luân phiên hai biến thể để giảm ảnh hưởng thứ tự chạy/cache.
4. Chụp hoặc lưu toàn bộ execution plan. Ghi trung vị thời gian của mỗi biến thể, không chỉ chọn lần nhanh nhất.
5. Ưu tiên xác nhận đường truy cập và lượng dữ liệu phải xét. Bảng nhỏ có thể cho kết quả `0 ms`; điều đó không có nghĩa truy vấn không tốn chi phí.

`BUFFERS shared hit` là truy cập trang đã có trong PostgreSQL shared buffers; `shared read` là trang được đưa vào shared buffers và vẫn có thể được phục vụ từ cache của hệ điều hành. Không cộng buffers của mọi node vì số liệu node cha có thể đã bao gồm node con. `DB Hits` của Neo4j và `totalDocsExamined` của MongoDB là các thước đo khác nhau, không so sánh trực tiếp giữa hai engine.

| Index | Lượt đo | Operator / index thực tế | Dòng trả về | Buffers / DB Hits / Docs examined | Thời gian trung vị | Sort / recheck / ghi chú |
| --- | --- | --- | --- | --- | --- | --- |
| `idx_product_catalogue` | Không dùng index | | | | | |
| `idx_product_catalogue` | Có index | | | | | |
| `product_pkey` | Không dùng index | | | | | |
| `product_pkey` | Có index | | | | | |
| `bucket_product_key` | Không dùng index | | | | | |
| `bucket_product_key` | Có index | | | | | |
| `idx_product_title_trgm` | Không dùng index | | | | | |
| `idx_product_title_trgm` | Có index | | | | | |
| `product_bucket_date` | Không dùng index | | | | | |
| `product_bucket_date` | Có index | | | | | |
| `idx_live_product_image_key` | Không dùng index | | | | | |
| `idx_live_product_image_key` | Có index | | | | | |

Chỉ tính hệ số `thời gian không dùng index / thời gian có index` khi thời gian có index lớn hơn 0 và phép đo đủ ổn định. Kết luận theo dữ liệu đo thực tế, không mặc định mọi index đều làm query nhanh hơn.

## 10. Nguồn đối chiếu và phạm vi kiểm chứng

Định nghĩa trong repository:

- [Index catalogue và trigram](../../database/04_migrations/001_indexes.sql).
- [Schema sản phẩm và primary key](../../database/01_schema/products.sql).
- [Index theo bucket](../../database/distributed/bucket/011_polyglot_site.sql).
- [Neo4j constraints](../../database/neo4j/001_schema.cypher).
- [Catalog index PostgreSQL và MongoDB](../../database/indexing/catalog.json).

Tài liệu này được đối chiếu với source và cú pháp trong tài liệu chính thức. Chưa thực thi các cặp truy vấn trên database đang chạy; trạng thái index, operator và hiệu năng phải xác nhận bằng plan tại môi trường demo.
