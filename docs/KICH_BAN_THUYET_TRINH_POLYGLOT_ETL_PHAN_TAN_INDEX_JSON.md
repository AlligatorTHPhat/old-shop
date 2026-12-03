# Kịch bản thuyết trình: hợp nhất dữ liệu, ETL, phân tán A/B, indexing và JSON

Đối chiếu source ngày **30/11/2026**. Kịch bản dành cho OldShop **Bucket V2 Polyglot**, sử dụng overlay Site B từ xa. Thời lượng gợi ý: **30–35 phút trình bày, cộng 10–15 phút hỏi đáp**. Các đoạn trích dẫn bên dưới là lời nói gợi ý; các đoạn “Thao tác” là phần người trình diễn thực hiện.

Tài liệu mô tả implementation và cách thu bằng chứng. Chỉ phát biểu một thao tác đã thành công khi có kết quả thực tế trên môi trường demo. Các ID, object key và document mẫu là minh họa, không phải bằng chứng đã ghi dữ liệu vào hệ thống.

## 0. Chuẩn bị trước buổi trình bày

### 0.1. Phạm vi và tên gọi cần thống nhất

| Cách gọi trong buổi trình bày | Tên đúng trong source | Lưu ý |
|---|---|---|
| Chi tiết sản phẩm | Collection `product_details`, model `ProductDetails` | Không phải collection `Product_detail` |
| Đánh giá/báo cáo vi phạm | Collection `reviews`, model `ReviewDocument` | Review và report có quy tắc rating khác nhau |
| Snapshot đơn hàng | Collection `order_snapshots`, model `OrderSnapshot` | Không dùng `oldersnapshots` hay collection `orders` |
| Index tra ảnh còn hiệu lực | MongoDB `idx_live_product_image_key` | Tên `idx_live_product_image` trong đề cương là cách gọi rút gọn |
| Khóa Product trong graph | Neo4j constraint `bucket_product_key` | Không phải index PostgreSQL hay khóa chia bucket |

Repository còn chứa thiết kế phân tán cũ chia product/image theo chẵn–lẻ. **Phần vận hành A/B của bài này trình bày bucket V2 theo seller**, lấy `database/distributed/contracts/bucket-v2.json` làm hợp đồng. Khi nói về partition order/log hoặc tách dọc user, đó là cơ chế riêng trong schema, không thay thế routing bucket.

### 0.2. Màn hình và tài liệu cần mở

- Frontend: `http://localhost:57700`, trang người bán và trang Shop.
- API/Swagger: `http://localhost:57780/api/docs`.
- pgAdmin: ba kết nối Core, Site A, Site B; mở Query Tool riêng.
- Mongosh/Compass: database `oldshop_polyglot`.
- Neo4j Browser: `http://localhost:57774`, Bolt `bolt://localhost:57787`.
- MinIO Console: dùng cổng thực tế của Compose đang triển khai; chọn đúng bucket/object của ảnh demo.
- Source: catalog index, schema document và các file ETL/routing liệt kê ở cuối tài liệu.

Các địa chỉ trên là mặc định của topology polyglot. Nếu có overlay đổi cổng, dùng cấu hình thực tế. Không mở/in credential, header Authorization hoặc cookie khi trình chiếu Network.

Trên terminal máy A, khai báo hàm dùng xuyên suốt bài demo:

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

Kiểm tra chỉ đọc trước buổi trình bày:

```bash
curl -fsS http://localhost:57780/health/ready
curl -fsS http://localhost:57780/health/capabilities
dca exec -T tools python -m scripts.graph status
dca exec -T tools python -m scripts.bucket_indexes --explain
```

`ready` và trạng thái worker giúp xác định khả năng phục vụ; chúng chưa thay thế bằng chứng tìm kiếm ra đúng ảnh hoặc phép đo query cụ thể. Không seed lại chỉ để chuẩn bị demo.

### 0.3. Phân bổ thời gian

| Nội dung | Thời gian gợi ý | Màn hình chính |
|---|---:|---|
| Mở đầu và bài toán hợp nhất | 2 phút | Sơ đồ kiến trúc |
| ETL, quyền sở hữu dữ liệu, tìm ảnh | 7 phút | API, MongoDB, MinIO, Neo4j, Shop |
| A/B, bucket, FDW, phân mảnh, move và backup | 10 phút | Core, hai Query Tool site, bằng chứng move/restore |
| Sáu index tiêu biểu | 7 phút | Catalog và execution plan |
| Ba document JSON chính | 5 phút | MongoDB/schema |
| Kết thúc | 1 phút | Bảng kết quả thực tế |

Move và restore nên chuẩn bị trước kế hoạch, archive và cửa sổ bảo trì. Nếu dữ liệu lớn, trình bày report thu trước rồi thực hiện phần kiểm tra trực tiếp, thay vì hứa thời gian hoàn tất cố định.

## 1. Mở đầu: hệ thống hợp nhất điều gì?

**Lời trình bày:**

> “Đề tài của em là hệ thống thương mại điện tử sử dụng nhiều mô hình lưu trữ. PostgreSQL quản lý dữ liệu nghiệp vụ có ràng buộc; MongoDB quản lý document và metadata linh hoạt; MinIO lưu nội dung file; Neo4j phục vụ truy vấn quan hệ và tìm kiếm metadata ảnh.
>
> Bài toán hợp nhất là làm cho bốn hệ này cùng mô tả đúng một sản phẩm. Sản phẩm phải có identity thống nhất, ảnh phải thuộc đúng sản phẩm, metadata phải cập nhật được và kết quả tìm kiếm phải đối chiếu lại trạng thái nghiệp vụ hiện tại.”

| Thành phần | Dữ liệu quản lý | Vai trò khi đọc sản phẩm |
|---|---|---|
| PostgreSQL | ID, người bán, danh mục, giá, tồn kho, trạng thái; quan hệ ảnh; đơn hàng và nghiệp vụ | Xác định sản phẩm tồn tại, được phép hiển thị và đang thuộc owner nào |
| MongoDB | `attributes`, `tags`, annotation từng ảnh; bản chiếu product/order/review | Bổ sung thuộc tính linh hoạt, metadata ảnh và document phục vụ đọc |
| MinIO | Byte ảnh, video, các object được ứng dụng tham chiếu | Cấp nội dung file theo object key thông qua lớp media/storage |
| Neo4j | Product, Image, Category, User, Order, Review và quan hệ; văn bản ảnh phục vụ full-text | Tìm ứng viên ảnh và sản phẩm liên quan |

**Câu chuyển ý:**

> “Để các dữ liệu này không trở thành bốn bản độc lập, em quy định nguồn chính theo từng nhóm trường và đồng bộ các bản chiếu bằng ETL.”

## 2. Hợp nhất dữ liệu và quy trình ETL

### 2.1. Nguồn chính theo trường, không ghi tùy ý ở mọi kho

**Lời trình bày:**

> “Giá và tồn kho lấy từ PostgreSQL owner. Thuộc tính động và annotation ảnh do MongoDB quản lý. File ảnh thực tế nằm trong MinIO. Neo4j là dữ liệu dẫn xuất: khi cần, có thể dựng lại từ nguồn chính.
>
> Một trường đã có nguồn chính thì pipeline đồng bộ không được ghi đè lên trường do kho khác sở hữu.”

| Nhóm dữ liệu | Nguồn chính | Cách đồng bộ/đọc |
|---|---|---|
| Giá, quantity, status, seller/category, image membership | PostgreSQL | API đọc owner; worker dựng projection |
| `description`, kích thước, tình trạng, video URL đã có trong SQL | PostgreSQL ở implementation hiện tại | ETL tạo bản đọc tương ứng trong MongoDB |
| `attributes`, `tags`, `image_metadata`, metadata revision | MongoDB | API metadata ghi trực tiếp; ETL SQL giữ nguyên các trường này |
| Nội dung binary của file | MinIO trong topology polyglot | Tham chiếu bằng bucket/key hoặc URL media |
| Quan hệ graph và văn bản full-text | Neo4j, dẫn xuất từ SQL/Mongo | Worker MERGE/cập nhật, hỗ trợ reconcile/rebuild |

**Điểm cần nói chính xác:** JSON/BSON trong MongoDB là dữ liệu **bán cấu trúc**. Byte ảnh/video là dữ liệu **phi cấu trúc**. `image_id`, `bucket`, `key`, caption và description là metadata có thể truy vấn; chúng không phải bản thân nội dung pixel.

### 2.2. Extract – Transform – Load trong dự án

**Lời trình bày:**

> “Extract lấy các trường được cho phép từ PostgreSQL và thông tin quan hệ ảnh. Transform chuẩn hóa dữ liệu về contract document. Load ghi bản chiếu bằng upsert có kiểm soát và giữ nguyên trường Mongo-owned. Worker cũng sử dụng dữ liệu SQL và Mongo để cập nhật graph.”

| Giai đoạn | Công việc cụ thể trong source |
|---|---|
| Extract | Đọc SQL bằng allowlist; với product ở bucket V2, truy cập đúng owner qua `BucketSource`/catalogue |
| Transform | Chuẩn hóa datetime về UTC dựa trên nguồn múi giờ; tiền VND về integer hợp lệ; chuẩn hóa reference ảnh; kiểm contract Pydantic |
| Load MongoDB | Upsert từng document; `$set` cho trường SQL-owned và `$setOnInsert` cho mặc định trường Mongo-owned |
| Projection Neo4j | Tạo/cập nhật node, quan hệ, visibility, annotation và revision theo namespace |
| Xác nhận | Chỉ đánh dấu delivery hoàn thành khi xử lý target thành công; metadata có ACK theo revision |

Với timestamp SQL không có timezone, pipeline cần thông tin nguồn múi giờ, không tự giả định mọi thời gian đều là UTC. Tiền không nguyên hoặc không hợp lệ bị từ chối theo quy tắc chất lượng, không tự làm tròn. Một số văn bản được lọc liên kết/email/điện thoại trước khi đưa vào bản chiếu công khai.

```mermaid
flowchart LR
    UI[Frontend] --> API[FastAPI]
    API --> SQL[PostgreSQL Core và owner site]
    API --> OBJ[MinIO: file ảnh và video]
    API --> ANN[MongoDB: thuộc tính và annotation]
    SQL --> OUT[Outbox và delivery]
    OUT --> WORK[Worker ETL / projection]
    WORK --> DOC[MongoDB: document đọc]
    SQL --> WORK
    ANN --> WORK
    WORK --> GRAPH[Neo4j: quan hệ và full-text]
```

Sơ đồ thể hiện các luồng phối hợp; đây không phải một transaction ACID duy nhất bao trùm bốn hệ lưu trữ.

### 2.3. Nạp ban đầu, cập nhật tăng dần và lỗi đồng bộ

**Lời trình bày:**

> “Hệ thống có thể dựng lại bản chiếu bằng backfill/reconcile và cập nhật tăng dần bằng outbox. Trong bucket V2, mỗi thay đổi nguồn có delivery riêng cho MongoDB và graph. Nếu một target lỗi thì target còn lại không bị coi là đã lỗi hoặc đã thành công thay cho nó.
>
> Đồng bộ có thể chạy lại. ID ổn định, upsert và MERGE giúp xử lý lặp mà không tạo thêm identity tương ứng. Đây là xử lý có thể giao lại, không phải cam kết exactly-once cho mọi thao tác đa kho.”

Các cơ chế cần chỉ ra trong source:

- SQL ghi sự kiện cùng transaction nguồn bằng trigger/outbox. Bucket V2 dùng `app_event` và `app_delivery`; pipeline ETL core còn có `etl_outbox`.
- Worker retry khi lỗi; delivery có thể chuyển sang `dead`, cần sửa nguyên nhân rồi retry.
- ETL không `replace_one` toàn bộ product document, tránh xóa annotation và thuộc tính động.
- Sửa annotation tăng `metadata_revision` và đặt `graph_pending_revision` trong cùng một update MongoDB.
- ACK metadata kiểm đúng revision, tránh worker cũ xóa dấu pending của chỉnh sửa mới.
- Không có FK native bao trùm PostgreSQL–MongoDB–MinIO–Neo4j; ứng dụng, worker và verifier chịu trách nhiệm đối soát.

**Thao tác:** chạy `scripts.graph status`, chỉ rõ delivery từng target và `metadata_pending`. Nếu đều `done`, nói “hàng đợi được báo cáo đã xử lý xong”; cần truy vấn fixture để chứng minh nội dung đúng.

### 2.4. Luồng đăng bán và hợp nhất khi đọc chi tiết

**Lời trình bày:**

> “Khi đăng bán, ứng dụng tạo product và quan hệ ảnh trong PostgreSQL, lưu file qua storage. Frontend nhận ID ảnh thực rồi lưu chú thích cho từng ID qua API metadata. Nếu ETL chưa tạo product document thì backend có thể khởi tạo document hợp lệ trước khi ghi annotation.
>
> Nếu bước lưu annotation lỗi, giao diện giữ nội dung và cho thử lại trên sản phẩm vừa tạo. Khi đọc chi tiết, backend lấy dữ liệu SQL rồi bổ sung metadata MongoDB; trình duyệt tải file bằng URL media.”

Luồng API của bản sửa hiện tại:

```text
POST /api/v1/products
  → tạo sản phẩm, lưu ảnh và trả product_images có image_id

PUT /api/v1/products/{product_id}/images/metadata
  → kiểm quyền, kiểm image membership
  → lưu annotation MongoDB và đặt pending cho graph

GET /api/v1/products/{product_id}
  → SQL owner + thuộc tính/annotation MongoDB
  → trả response tổng hợp và URL ảnh
```

Chỉ đóng form thành công sau khi hoàn thành các bước cần lưu. Hai API này không tạo thành một transaction đa kho nguyên tử. Khi sản phẩm đã được tạo nhưng annotation chưa lưu, giao diện hiển thị tình trạng đó và cho retry.

### 2.5. Demo tra cứu dữ liệu phi cấu trúc thông qua metadata

**Lời trình bày:**

> “Đối với ảnh, hệ thống hiện tìm bằng văn bản mô tả của ảnh. Nó chưa phân tích pixel để nhận diện đồ vật. Neo4j tìm các Image node có metadata phù hợp; backend đối chiếu lại SQL/Mongo rồi mới trả ảnh cho người dùng.”

**Thao tác trên frontend:**

1. Chọn một sản phẩm demo do tài khoản người bán sở hữu, có ảnh. Nhập `demoneoalpha` vào **Chú thích ngắn** của một ảnh, qua form đăng bán mới hoặc nút **Mô tả ảnh**.
2. Lưu, bảo đảm sản phẩm được duyệt và đang hiển thị; chờ worker đồng bộ.
3. Mở Shop, chọn **Tìm từng ảnh theo chú thích và mô tả (theo từ khóa)**.
4. Tìm `demoneoalpha`; kiểm tra response `/api/v1/images/search` có đúng `image_id` và `product_id`.
5. Bấm ảnh để mở chi tiết. Nếu muốn chứng minh cập nhật, đổi token rồi tìm lại token mới và token cũ.

Luồng đọc:

```mermaid
sequenceDiagram
    participant U as Người mua / Frontend
    participant A as FastAPI
    participant G as Neo4j
    participant P as PostgreSQL owner
    participant M as MongoDB
    participant S as Media / MinIO
    U->>A: GET /images/search?q=demoneoalpha
    A->>G: Full-text metadata ảnh trong namespace hiện tại
    G-->>A: image_id, product_id, score
    A->>P: Kiểm visibility và ảnh còn thuộc sản phẩm
    A->>M: Kiểm annotation hiện tại vẫn khớp
    A-->>U: items chứa URL, caption, description
    U->>S: GET URL media của ảnh
    S-->>U: Byte ảnh
```

Các điểm kỹ thuật cần nói khi được hỏi:

- Từ khóa được chuẩn hóa chữ hoa/thường và dấu tiếng Việt; `đời` có thể được chuẩn hóa thành `doi`.
- Tìm theo token; nhiều từ được kết hợp bằng AND. Một ký tự `X` không tự khớp mọi từ chứa chữ x.
- Index `image_metadata_text` dùng `search_text` và `search_text_folded` của Image.
- Neo4j còn phục vụ API sản phẩm liên quan: cùng danh mục, khác người bán, ưu tiên tín hiệu cùng mua ở đơn đã giao. Frontend hiện chưa gọi API related này.
- Response tìm ảnh dùng cursor và công bố `consistency: best_effort`; bản chiếu trễ có thể thiếu ảnh mới.
- HTTP 200 với `items: []` nghĩa là không có kết quả được trả; ảnh `.jpg` trong Network có thể là request từ danh sách sản phẩm trước đó.
- Hai checkbox ở Shop khác nhau: tìm **sản phẩm theo mô tả ảnh** sử dụng MongoDB; tìm **từng ảnh theo từ khóa** sử dụng Neo4j.

**Câu chuyển ý:**

> “Sau phần hợp nhất nhiều loại dữ liệu, em trình bày cách phần dữ liệu có cấu trúc được phân bố và định tuyến giữa các site.”

## 3. Hệ phân tán Site A và Site B

### 3.1. Topology hiện tại và vai trò của Core

**Lời trình bày:**

> “Máy A chạy ứng dụng, Core, PostgreSQL Site A, MongoDB, MinIO và Neo4j. Site B là PostgreSQL trên máy/VM B. Repository còn hỗ trợ Site C để mở rộng; C được triển khai trên A trong cấu hình remote-B này.
>
> Cần phân biệt máy vật lý với site dữ liệu. Nhiều container trên một host vẫn cùng phụ thuộc vào host đó. Nếu B là VM chạy trên máy A, đây là hai môi trường hệ điều hành qua mạng, nhưng vẫn chưa chứng minh chịu được hỏng máy vật lý A.”

| Thành phần | Vai trò |
|---|---|
| Core | Identity/reference trung tâm, registry site, bảng phân bổ bucket, directory sản phẩm, đơn hàng/review và operation log |
| Owner Site A/B | Product, product_image, stock_reservation, stock_operation của các bucket được giao |
| `bucket_assignment` ở Core | Owner hiện tại, epoch, mapping revision và trạng thái bucket |
| `catalogue_directory` ở Core | Ánh xạ product sang seller/bucket và lifecycle |
| `bucket_lease` tại site | Quyền phục vụ bucket với epoch và trạng thái tương ứng |

Địa chỉ theo overlay hiện tại:

| Kết nối | Host | Port | Database |
|---|---|---:|---|
| Core | `127.0.0.1` | 57730 | `oldshop_core` |
| Site A | `127.0.0.1` | 57731 | `oldshop_1` |
| Site B remote | `192.168.56.101` | 57732 | `oldshop_2` |

**Thao tác:** mở hai Query Tool A/B, chạy:

```sql
SELECT current_database(), inet_server_addr(), inet_server_port();
SELECT kind, site_id, dataset_id, contract_digest FROM bucket_installation;
SELECT bucket_id, ownership_epoch, state FROM bucket_lease ORDER BY bucket_id LIMIT 10;
```

`inet_server_addr()` có thể là IP nội bộ container. Đối chiếu thêm host/port của kết nối và identity, không dùng một IP Docker làm bằng chứng máy vật lý khác.

### 3.2. Chiến lược chia bucket theo seller

**Lời trình bày:**

> “Đơn vị phân bổ của hệ thống là bucket logic. Mỗi seller được băm vào một trong 256 bucket. Core quyết định bucket đó hiện do site nào sở hữu. Nhờ tách bucket khỏi site, thêm hoặc chuyển site không cần đổi ID sản phẩm hay đổi công thức băm.”

Công thức chính xác trong `allocation.py`:

```text
s = "oldshop:seller:v1:" + chuỗi seller_id
h = SHA-256(s)
n = 8 byte đầu của h, đọc unsigned big-endian
bucket_id = n mod 256
owner = bucket_assignment[bucket_id].owner_site_id
```

- Routing theo `seller_id`, không băm `product_id`, không dựa vào tên file ảnh.
- Một seller có nhiều sản phẩm; các sản phẩm của seller cùng bucket. Một bucket chứa nhiều seller.
- `product_image` và `stock_reservation` đi cùng product; move còn sao chép ledger `stock_operation` liên quan.
- ID product/image được cấp từ bộ cấp ID toàn cục ở Core, độc lập với vị trí site.
- Phân bổ khởi tạo có thể là bucket 0–127 ở A, 128–255 ở B; **mapping thực tế phải đọc `bucket_assignment`**, vì bucket có thể đã được chuyển.
- Chia đều số bucket không bảo đảm đều số sản phẩm hay tải. Seller lớn vẫn có thể làm một bucket nóng.
- Thêm C không tự nhận bucket; phải có kế hoạch move rõ ràng.

**Thao tác ở Core:**

```sql
SELECT owner_site_id, state, count(*) AS buckets
FROM bucket_assignment
GROUP BY owner_site_id, state
ORDER BY owner_site_id, state;

SELECT d.product_id, d.seller_id, d.bucket_id,
       b.owner_site_id, b.ownership_epoch, b.mapping_revision, b.state
FROM catalogue_directory d
JOIN bucket_assignment b USING (bucket_id)
WHERE d.lifecycle = 'active'
ORDER BY d.product_id
LIMIT 20;
```

### 3.3. Một yêu cầu đọc/ghi được định tuyến như thế nào?

**Lời trình bày:**

> “Khi biết product_id, backend tra directory ở Core để tìm bucket, rồi tra assignment lấy site và epoch. Khi biết seller_id để tạo sản phẩm, backend tính bucket bằng hợp đồng hash.
>
> Trước khi thao tác tại site, backend kiểm identity, dataset, contract, core binding và lease. Trigger SQL cũng kiểm epoch và trạng thái. Vì vậy một writer giữ mapping cũ không được tiếp tục ghi vào nguồn đã bị đóng sau khi move.”

```text
product_id
  → catalogue_directory
  → bucket_id
  → bucket_assignment: owner_site_id + ownership_epoch
  → kết nối owner
  → kiểm bucket_installation + bucket_lease
  → thao tác SQL
```

Một site lỗi hoặc bucket đang `moving` có thể làm request liên quan trả lỗi tạm thời. Hệ thống không tự đổi owner sang site khác chỉ vì kết nối lỗi.

Với mua hàng qua nhiều site, code dùng intent/operation bền vững và các bước xử lý tồn kho có idempotency. Transaction ở Core và transaction tại site là các transaction độc lập; không tuyên bố một commit ACID duy nhất bao trùm mọi site.

### 3.4. FDW dùng để làm gì?

**Lời trình bày:**

> “Trong bucket V2, postgres_fdw tạo mặt đọc báo cáo liên site. Core truy cập các view được cấp quyền trên từng site và tổng hợp qua `bucket_reporting.product`.
>
> Đường ghi nghiệp vụ dùng resolver và kết nối owner trực tiếp. FDW không sao chép dữ liệu thành replica và không tự chuyển quyền sở hữu.”

Luồng FDW:

```text
Core: bucket_reporting.product
  → UNION ALL các foreign view v_bucket_product
  → kiểm identity và lease của các site active
  → khớp bucket_assignment + catalogue_directory
  → chỉ lấy bản thuộc owner/epoch hiện hành
```

`bucket_reporter` có quyền đọc các view phục vụ báo cáo. Công cụ cấu hình FDW nằm ở `backend/scripts/bucket_fdw.py`. Báo cáo yêu cầu đủ identity/lease; không giả vờ trả tổng đầy đủ khi site cần thiết không đáp ứng.

**Thao tác ở Core:**

```sql
SELECT site_id, count(*) AS products,
       count(DISTINCT product_id) AS distinct_products
FROM bucket_reporting.product
GROUP BY site_id
ORDER BY site_id;
```

Sau move, nguồn cũ có thể còn row shadow. Không cộng `count(*) FROM product` tại hai site để kết luận inventory; cần lọc đúng owner/epoch. View báo cáo không tự đồng nghĩa “sản phẩm công khai”; nếu cần thống kê public, áp thêm điều kiện nghiệp vụ phù hợp.

### 3.5. Phân mảnh ngang và phân mảnh dọc

**Lời trình bày:**

> “Phân mảnh ngang chia theo dòng; phân mảnh dọc chia theo cột và giữ khóa tái tạo. Trong dự án, bucket phân bố các dòng sản phẩm giữa site. Schema còn có partition nội bộ cho order/log và tách dọc dữ liệu user.”

| Cơ chế | Đơn vị chia | Quy tắc | Cách tái tạo/đọc |
|---|---|---|---|
| Product bucket V2 | Dòng product và dữ liệu phụ thuộc | Hash seller → bucket → owner | Resolver hoặc FDW chỉ lấy owner hiện tại |
| Partition order | Dòng đơn hàng trong PostgreSQL | `PARTITION BY HASH(order_id)`, 4 partition | Truy vấn bảng cha `"order"` |
| Partition system_log | Dòng log trong PostgreSQL | RANGE theo tháng `created_at`, có DEFAULT | Truy vấn bảng cha với khoảng thời gian |
| Tách dọc user | Nhóm cột của user | Core/profile/secret/wallet, cùng `user_id` | JOIN theo `user_id`, view `users_full` |

Partition PostgreSQL không tự đưa các partition sang máy B. Hash partition nội bộ của PostgreSQL cũng không phải phép `order_id % 4`, và khác công thức SHA-256 chia bucket seller.

Tách dọc user:

| Fragment | Nhóm cột tiêu biểu |
|---|---|
| `user_core` | `user_id`, username, email, trạng thái, trust_score, timestamps |
| `user_profile` | `user_id`, full_name, phone_number, address, avatar_url |
| `user_secret` | `user_id`, password_hash, random_key, token xác thực/khôi phục |
| `user_wallet` | `user_id`, balance |

**Cách giải thích tính đúng đắn:**

- Ngang: mọi seller hợp lệ có một bucket; mỗi bucket có một owner đang hoạt động. Bản shadow không được coi là owner thứ hai.
- Dọc: hợp các tập cột tái tạo dữ liệu user; phần khóa `user_id` được lặp để JOIN. PK/FK kiểm quan hệ, còn việc tạo đủ các fragment cần transaction và đối soát.
- Tách bảng giúp phân định truy cập, nhưng phải cấp quyền thực tế; chỉ tách bảng không tự bảo vệ secret.
- PostgreSQL sang MongoDB có sao chép một số trường để phục vụ đọc. Không gọi toàn bộ cách tổ chức này là phép tách dọc thuần túy không chồng lặp.

**Thao tác minh họa schema, không lấy thông tin mật:**

```sql
SELECT parent.relname AS parent_table, child.relname AS partition_table,
       pg_get_expr(child.relpartbound, child.oid) AS bounds
FROM pg_inherits i
JOIN pg_class parent ON parent.oid = i.inhparent
JOIN pg_class child ON child.oid = i.inhrelid
WHERE parent.oid IN ('"order"'::regclass, 'system_log'::regclass)
ORDER BY parent.relname, child.relname;

SELECT table_name, column_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('user_core', 'user_profile', 'user_secret', 'user_wallet')
ORDER BY table_name, ordinal_position;
```

### 3.6. “Đổ dữ liệu A sang B”: ba thao tác khác nhau

| Thao tác | Nội dung | Thay owner đang phục vụ? |
|---|---|---|
| Move bucket | Copy tập product/image/reservation/operation, kiểm tra rồi cutover lease/mapping | Có |
| Backup/restore clone | Dump nguồn, restore thành database riêng ở phía đối diện | Không |
| FDW SELECT | Đọc dữ liệu từ xa tại thời điểm truy vấn | Không |

**Lời trình bày:**

> “Khi yêu cầu chuyển dữ liệu sang B để B phục vụ bucket, em dùng move. Khi yêu cầu chứng minh sao lưu/phục hồi dữ liệu A trên máy B, em dùng database clone. Còn mở một câu SELECT qua FDW chỉ là đọc từ xa.”

### 3.7. Demo move bucket A → B → A

Quy trình trong `scripts.move_bucket`:

1. **Plan:** chốt bucket, nguồn/đích, epoch, mapping revision và identity đích.
2. **Freeze:** mapping chuyển `moving`; lease nguồn chuyển `frozen`, chờ writer cũ kết thúc.
3. **Copy:** đích ở `staging`; copy product, ảnh, reservation và ledger liên quan.
4. **Verify:** so sánh snapshot nội dung đã chuẩn hóa; ghi checksum của snapshot.
5. **Cutover:** cập nhật owner, tăng epoch và mapping revision; mở lease đích rồi mapping về `active`.
6. **Đối chiếu:** nguồn giữ shadow frozen; API route sang owner mới; FDW chỉ tính owner mới.

**Lời nói trong lúc chạy:**

> “ID sản phẩm và ảnh được giữ nguyên. Thứ thay đổi là quyền sở hữu bucket và epoch. MinIO dùng chung trên A nên move SQL không chuyển byte ảnh sang máy B; object key vẫn được giữ ổn định.”

**Chuẩn bị:** chọn bucket thật có product và đang thuộc A bằng truy vấn Core dưới đây. Trong các lệnh Bash, thay số bucket bằng kết quả thật.

```sql
SELECT d.bucket_id, count(*) AS products
FROM catalogue_directory d
JOIN bucket_assignment b USING (bucket_id)
WHERE d.lifecycle = 'active'
  AND b.owner_site_id = 'A' AND b.state = 'active'
GROUP BY d.bucket_id
ORDER BY d.bucket_id
LIMIT 10;
```

Các bước dừng writer, plan/apply, reconcile, verify và mở lại ứng dụng thực hiện theo [hướng dẫn demo, mục 6](HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md#6-demo-chuyển-bucket-a--b--a-không-copy-sql-thủ-công). Chỉ apply sau khi plan thành công. Không thực hiện move bằng INSERT thủ công hay UPDATE owner/epoch trực tiếp.

**Bằng chứng cần trình chiếu:**

| Trước | Sau |
|---|---|
| Core owner A, epoch e | Core owner B, epoch e+1 |
| Lease A active | A frozen, B active |
| Product/image IDs ở nguồn | Đúng các IDs và dữ liệu tương ứng ở đích |
| API đọc/sửa qua A | API tiếp tục đọc/sửa qua owner B |

Chuyển ngược bằng **plan mới**, dựa trên owner/epoch hiện tại. Nếu move bị gián đoạn, dùng `resume --operation-id` theo runbook. Không bật lại writer nguồn cũ bằng cách sửa lease thủ công.

Đây là demo có cửa sổ dừng writer để đối soát, không phải bằng chứng đã kiểm thử chuyển live dưới tải hoặc automatic failover.

### 3.8. Backup và restore A/B

**Lời trình bày:**

> “Backup PostgreSQL tạo archive chứa dữ liệu SQL. Em có thể kết nối B từ A để dump về A, hoặc restore archive A vào một database clone trên B. Clone chỉ phục vụ đối soát, không tự được đưa vào routing ứng dụng.
>
> Để phục hồi toàn hệ, cần cả Core, các owner site, MongoDB và byte object MinIO. Graph có thể dựng lại từ nguồn phục hồi trong generation riêng.”

**Thao tác/demo theo thứ tự:**

1. Dừng writer trong cửa sổ bảo trì để có mốc nghiệp vụ đối soát giữa các nguồn.
2. Dùng `pg_dump --format=custom` với client phù hợp PostgreSQL 16; kiểm exit code, archive và SHA-256.
3. Tạo database mới, ví dụ `demo_backup_a_on_b_<timestamp>`; restore archive A vào PostgreSQL B.
4. Tương tự, restore archive B vào database clone trên PostgreSQL A.
5. So count, IDs, quantities và nội dung/canonical digest; không chỉ nhìn một count product.
6. Mở lại writer sau khi hoàn tất hoặc xử lý lỗi an toàn.

Lệnh dump/restore và cấu hình client nằm tại [hướng dẫn demo, mục 7](HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md#7-backup-dữ-liệu-ab-và-phục-hồi-bản-sao-trên-phía-ngược-lại). Không restore đè `oldshop_core`, `oldshop_1` hay `oldshop_2` trong bài demo.

**Câu trả lời khi được hỏi “file backup B có thực sự truyền sang A không?”:**

> “Lệnh pg_dump chạy trên A nhưng kết nối host B và ghi archive trên A đã truyền dữ liệu qua TCP. Nếu muốn minh chứng một file archive nằm trên filesystem B, có thể copy bằng scp và so checksum hai phía. Đó là truyền file backup, không thay ownership.”

Diễn tập toàn hệ sử dụng `scripts.bucket_backup_check` và `scripts.bucket_restore_verify`: tạo clone SQL/Mongo, kiểm byte object, dựng graph generation riêng và kiểm API ở đích phục hồi. Khi dùng chế độ full application rehearsal, cần MinIO phục hồi riêng theo runbook.

**Giới hạn cần trả lời thẳng:** A/B hiện không tạo thành replica primary/standby tự động của nhau. Core và các kho polyglot tập trung trên A vẫn là phụ thuộc quan trọng. Không có số RPO/RTO được bảo đảm nếu chưa đo và chưa xây dựng phương án HA tương ứng.

**Câu chuyển ý:**

> “Sau khi dữ liệu đã ở đúng kho và đúng owner, em trình bày cách index hỗ trợ các workload tra cứu tiêu biểu.”

## 4. Chiến lược indexing: thuật toán, key, thứ tự và predicate

### 4.1. Cách lựa chọn

**Lời trình bày:**

> “Em bắt đầu từ câu truy vấn: lọc theo gì, lấy bao nhiêu dòng, sắp xếp theo gì. Sau đó chọn engine, loại index, thứ tự key và điều kiện partial. Cuối cùng kiểm execution plan trên đúng owner.
>
> Hash dùng chia bucket không phải thuật toán của index. SHA-256 kiểm catalog cũng không phải cấu trúc tìm kiếm. Với index có thứ tự, ứng dụng chọn key và option; engine quản lý cấu trúc nội bộ.”

Nguồn cấu hình:

- `database/indexing/catalog.json`: catalog nền PostgreSQL/MongoDB.
- `database/indexing/bucket.json`: bổ sung index bucket và hàng đợi metadata.
- `database/neo4j/001_schema.cypher`: constraints và full-text graph.
- `backend/app/services/index_config.py`: validate, mặc định method và digest cấu hình.
- `backend/scripts/bucket_indexes.py`: inventory/verify theo topology active, có EXPLAIN.

| Tên | Engine / loại | Key và thứ tự | Predicate / ràng buộc | Workload |
|---|---|---|---|---|
| `idx_product_catalogue` | PostgreSQL B-tree | `category_id ASC, created_at DESC` | `status=1 AND is_deleted=false` | Catalogue công khai theo danh mục, mới nhất trước |
| `product_pkey` | PostgreSQL unique B-tree, backing PK | `product_id ASC` | Primary key | Lookup product theo ID tại site |
| `bucket_product_key` | Neo4j uniqueness constraint và backing index | `Product.key` | Unique | Identity node/MERGE/lookup theo namespace |
| `idx_product_title_trgm` | PostgreSQL GIN, `gin_trgm_ops` | `title` | `status=1 AND is_deleted=false` | Tìm chuỗi trong tên sản phẩm bằng operator tương thích |
| `product_bucket_date` | PostgreSQL B-tree | `bucket_id ASC, created_at DESC, product_id ASC` | `is_deleted=false` | Trang catalogue theo bucket với thứ tự ổn định |
| `idx_live_product_image_key` | MongoDB ordered index | `images.key: 1` | Partial `{deleted:false}` | Tìm document sản phẩm đang tham chiếu object key |

Các định nghĩa trên lấy từ source; việc index đã tồn tại, ONLINE hoặc được planner chọn phải kiểm tại database đang demo.

### 4.2. `idx_product_catalogue`

**Lời trình bày:**

> “Index này phục vụ màn hình lọc theo danh mục và lấy sản phẩm mới. Category đứng trước vì truy vấn cố định một danh mục; created_at giảm dần để đọc mới nhất trước. Chỉ product được duyệt và chưa xóa nằm trong partial index.”

```sql
-- Định nghĩa để giải thích, không cần CREATE lại khi demo:
-- ON product(category_id, created_at DESC)
-- WHERE status=1 AND is_deleted=false

EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title, created_at
FROM product
WHERE category_id = 2 AND status = 1 AND NOT is_deleted
ORDER BY created_at DESC
LIMIT 20;
```

Chạy trên owner có dữ liệu category tương ứng. Index không tự sắp xếp toàn bộ danh mục theo thời gian nếu không cố định category. Nếu thêm `product_id` làm tie-break, index hiện tại không chứa key đó; cần xem plan để biết sort bổ sung, không tuyên bố đã bao phủ mọi ORDER BY.

### 4.3. `product_pkey`

**Lời trình bày:**

> “Primary key đảm bảo product_id không trùng trong bảng tại database đó và hỗ trợ tra cứu đúng sản phẩm. Để chọn đúng site, hệ thống vẫn cần directory ở Core; bản thân index PK không biết product nằm trên máy A hay B.”

```sql
-- 101086 là ID fixture đã dùng trong trao đổi; thay bằng ID thực trên owner đang nối.
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title, price, quantity
FROM product
WHERE product_id = 101086;
```

Unique toàn hệ phụ thuộc thêm bộ cấp ID và hợp đồng routing; một PK local không tự áp ràng buộc unique xuyên hai PostgreSQL độc lập.

### 4.4. `bucket_product_key`

**Lời trình bày:**

> “Đây là constraint Neo4j đảm bảo mỗi Product node có key duy nhất. Key gồm dataset, graph generation, loại thực thể và ID. Nó tránh trùng identity khi worker MERGE nhiều lần và tách generation phục hồi khỏi generation đang phục vụ.”

```cypher
CYPHER 5
SHOW CONSTRAINTS
YIELD name, type, labelsOrTypes, properties
WHERE name = 'bucket_product_key'
RETURN name, type, labelsOrTypes, properties;
```

```cypher
CYPHER 5
SHOW INDEXES
YIELD name, type, state, labelsOrTypes, properties, owningConstraint
WHERE owningConstraint = 'bucket_product_key'
RETURN name, type, state, labelsOrTypes, properties;
```

Key có dạng `dataset:g<generation>:product:<id>`. Lấy key thật trước khi truy vấn, không hardcode dataset của generation khác:

```cypher
CYPHER 5
MATCH (p:Product)
WHERE p.product_id = 101086
RETURN p.key, p.namespace, p.visible;
```

Đây là uniqueness trên chuỗi identity, không phải hashed index theo bucket. Kiểm tra `SHOW INDEXES` để biết backing index của phiên bản Neo4j đang chạy. Constraint này khác full-text `image_metadata_text` dùng tìm caption/description.

### 4.5. `idx_product_title_trgm`

**Lời trình bày:**

> “Tìm chuỗi ở giữa tên sản phẩm không phù hợp với cách khai thác prefix của B-tree thông thường. GIN với pg_trgm lập chỉ mục theo các thành phần trigram của văn bản để hỗ trợ operator tìm kiếm tương thích. Nó trả ứng viên để engine kiểm tra điều kiện; không tạo ra thứ tự ngày đăng.”

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, title
FROM product
WHERE status = 1 AND NOT is_deleted
  AND title ILIKE '%máy tính%'
LIMIT 20;
```

GIN có thể xuất hiện dưới `Bitmap Index Scan` kết hợp `Bitmap Heap Scan` và recheck. Từ khóa quá ngắn hoặc khớp quá nhiều dòng có thể không có lợi. Index title không thay index description và không phải full-text ảnh Neo4j.

### 4.6. `product_bucket_date`

**Lời trình bày:**

> “Index này bổ sung chiều bucket. Với bucket được cố định, hệ thống đọc sản phẩm mới nhất rồi dùng product_id tăng dần để ổn định thứ tự khi nhiều sản phẩm có cùng created_at. Partial index loại dữ liệu đã xóa.”

```sql
-- Thay 10 bằng bucket thật có dữ liệu và thuộc owner đang nối.
EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id, created_at
FROM product
WHERE bucket_id = 10 AND NOT is_deleted
ORDER BY created_at DESC, product_id ASC
LIMIT 20;
```

Predicate này không có `status=1`; nếu cần public catalogue phải lọc trạng thái nữa. Khi lấy nhiều bucket rồi sort toàn cục, không suy ra index sẽ loại mọi sort: prefix bucket thay đổi giữa các nhóm. Đọc plan của chính câu query thực tế.

### 4.7. `idx_live_product_image_key`

**Lời trình bày:**

> “MongoDB có index trên `images.key` để tra ngược product nào còn tham chiếu một object ảnh. Partial filter chỉ lập index cho document chưa xóa. Vì images là array, index có thể là multikey; engine sẽ thể hiện điều đó trong explain.”

Trong mongosh, chạy từng lệnh riêng:

```javascript
use oldshop_polyglot
```

```javascript
db.product_details.getIndexes()

const ref = db.product_details.findOne({
  deleted: false,
  'images.0.key': {$exists: true}
});
if (!ref) throw new Error('Chưa có document ảnh để demo');
const objectKeyQuery = {deleted: false, 'images.key': ref.images[0].key};

db.product_details.find(objectKeyQuery).explain('executionStats')
db.product_details.find(objectKeyQuery)
  .hint('idx_live_product_image_key').explain('executionStats')
db.product_details.find(objectKeyQuery)
  .hint({$natural: 1}).explain('executionStats')
```

Query cần phù hợp partial filter; index này không có `unique:true`. Nó không tìm bằng caption và không chứa byte ảnh. Trong MongoDB, ứng dụng không chọn `USING gin` như PostgreSQL; key/options trong catalog xác định loại index.

### 4.8. Cách chứng minh hiệu quả và phân biệt ba loại hash

**Thao tác:** trình chiếu catalog và plan của cùng query, filter, dataset, limit. Lưu kết quả thực tế theo bảng:

| Query/index | Returned rows | Keys/documents hoặc buffers | Sort/recheck | Thời gian | Ghi chú |
|---|---:|---|---|---|---|
| Điền từ lần đo thực tế | | | | | Owner, kích thước dữ liệu, cache |

**Lời trình bày:**

> “Cấu hình index tồn tại chưa chứng minh query đã dùng nó. Em đọc execution plan, số dòng trả về và lượng dữ liệu phải kiểm tra. Trên bảng nhỏ, planner chọn quét tuần tự vẫn có thể hợp lý. Một lần đo 0 ms không có nghĩa truy vấn không tốn chi phí.”

- PostgreSQL: xem scan type, index name, actual rows, buffers, sort và execution time.
- MongoDB: xem `IXSCAN/COLLSCAN`, `indexName`, `nReturned`, `totalKeysExamined`, `totalDocsExamined`, `executionTimeMillis`.
- Neo4j: xem constraint/index ONLINE; khi đo query dùng EXPLAIN/PROFILE phù hợp. Kết quả plan phụ thuộc phiên bản và câu query.
- Mongo `$natural` là baseline cho cùng filter, không cần drop index. `hint` chứng minh cách chạy được chỉ định, không chứng minh planner tự chọn index đó.
- Mọi index tăng chi phí ghi và dung lượng. Thêm index theo workload, không lập index mọi field.

| Hash | Công dụng | Không được nhầm với |
|---|---|---|
| SHA-256 prefix-u64be của seller | Chọn bucket 0–255 | B-tree/GIN/full-text |
| SHA-256 JSON catalog đã chuẩn hóa | Kiểm revision/drift index release | Hash tìm bản ghi; `sha256sum` raw file có thể khác |
| Query-shape hash trong explain Mongo | Nhận diện hình dạng truy vấn tùy phiên bản | Bucket ID hoặc digest catalog |

## 5. Cấu trúc JSON: ba document chính

### 5.1. Contract và cách đọc

**Lời trình bày:**

> “MongoDB linh hoạt ở object attributes và dữ liệu nhúng, nhưng lớp ngoài của document vẫn có contract. Pydantic kiểm kiểu và field, validator MongoDB kiểm document lưu trữ. Hệ thống dùng schema_version, ID thống nhất và cờ deleted để quản lý vòng đời.”

- MongoDB lưu **BSON**; JSON dưới đây là cách biểu diễn để trình bày. Datetime ISO-8601 trong mẫu tương ứng BSON Date khi được lưu đúng pipeline, không phải yêu cầu lưu string bằng insert thủ công.
- `_id` có quy tắc `product:<id>`, `review:<id>`, `order:<id>`.
- `schema_version` là version contract document, khác version seed recipe và index release.
- Object/array nhúng không phải SQL FK. Kiểm contract không tự chứng minh ID SQL và object MinIO tồn tại.
- Response API chi tiết sản phẩm được tổng hợp từ nhiều kho; không coi response đó là nguyên document MongoDB.

### 5.2. `product_details` — ProductDetails

**Lời trình bày:**

> “Document sản phẩm chứa mô tả và dữ liệu linh hoạt. `images` là reference tới object; `image_metadata` là annotation theo cùng image_id. Việc tách hai mảng cho phép SQL quản lý membership còn người bán sửa annotation trong MongoDB.”

Mẫu minh họa theo contract, không khẳng định object/ID dưới đây tồn tại:

```json
{
  "_id": "product:101086",
  "schema_version": 1,
  "product_id": 101086,
  "category_id": 2,
  "description": "Máy tính đã qua sử dụng",
  "video_url": null,
  "weight_grams": 1000,
  "dimensions": {"length": 50.0, "width": 30.0, "height": 10.0, "unit": "cm"},
  "dimensions_raw": "50x30x10 cm",
  "condition": {"grade": 8, "warranty_months": 3, "defects": []},
  "attributes": {"brand": "DemoBrand", "ram_gb": 8},
  "tags": ["máy tính", "đã qua sử dụng"],
  "images": [
    {
      "bucket": "product-images",
      "key": "products/demo/computer-front.jpg",
      "image_id": 501086,
      "content_type": "image/jpeg",
      "size": 120000,
      "is_primary": true,
      "display_order": 0
    }
  ],
  "image_metadata": [
    {
      "image_id": 501086,
      "caption": "Máy tính đời mới X, mặt trước",
      "description": "Vỏ màu đen, màn hình còn nguyên"
    }
  ],
  "metadata_revision": 1,
  "graph_pending_revision": null,
  "metadata_seed_owner": null,
  "updated_at": "2026-11-30T08:00:00Z",
  "deleted": false,
  "etl": {
    "synced_at": "2026-11-30T08:00:02Z",
    "source_updated_at": "2026-11-30T08:00:00Z",
    "run_id": null,
    "source_created_at": null
  }
}
```

Các field nên chỉ trực tiếp khi nói:

- `product_id`: nối logic tới SQL; giá/tồn kho hiện tại không được lấy từ mẫu document này.
- `attributes`: object linh hoạt; outer schema vẫn strict.
- `images[].bucket/key`: reference object; `images[].image_id`: identity gắn với SQL membership.
- `image_metadata[].image_id`: gắn caption/description với đúng ảnh.
- `metadata_revision`: phiên bản annotation; `graph_pending_revision`: công việc đồng bộ đang chờ. Giá trị null không tự chứng minh đã có annotation.
- `etl`: thời điểm đồng bộ và provenance; không phải distributed transaction log.

**Ví dụ liên hệ lỗi đã gặp:** có `description: "Máy tính đời mới X"` nhưng `image_metadata: []` thì tìm từng ảnh theo “đời” vẫn có thể trả rỗng. Cần nhập metadata riêng của ảnh.

### 5.3. `reviews` — ReviewDocument

**Lời trình bày:**

> “Review document kết hợp dữ liệu đánh giá từ SQL với trạng thái moderation và evidence do MongoDB quản lý. Evidence cũng chỉ tham chiếu object, không nhúng file binary vào document.”

```json
{
  "_id": "review:601086",
  "schema_version": 1,
  "review_id": 601086,
  "product_id": 101086,
  "buyer_id": 100002,
  "type": "review",
  "rating": 5,
  "title": "Đúng mô tả",
  "content": "Sản phẩm hoạt động tốt",
  "status": "pending",
  "moderation": null,
  "evidence": [],
  "created_at": "2026-11-30T09:00:00Z",
  "updated_at": null,
  "deleted": false,
  "etl": {
    "synced_at": "2026-11-30T09:00:02Z",
    "source_updated_at": null,
    "run_id": null,
    "source_created_at": null
  }
}
```

Quy tắc cần nhớ: `type="review"` có rating 1–5; `type="report"` dùng rating 0. Các field `status`, `moderation`, `evidence` thuộc Mongo-owned; ETL SQL giữ nguyên chúng khi cập nhật bản chiếu.

### 5.4. `order_snapshots` — OrderSnapshot

**Lời trình bày:**

> “OrderSnapshot nhúng buyer reference, items và payments để đọc một document theo đơn hàng. Các số tiền có hậu tố _vnd là số nguyên. Giá tại thời điểm mua là snapshot, còn các field có hậu tố _current phản ánh thông tin hiện tại khi projection được cập nhật.”

```json
{
  "_id": "order:701086",
  "schema_version": 1,
  "order_id": 701086,
  "buyer": {"id": 100002, "region": "unknown"},
  "items": [
    {
      "product_id": 101086,
      "quantity": 2,
      "price_at_purchase_vnd": 5000000,
      "subtotal_vnd": 10000000,
      "title_current": "Máy tính đời mới X",
      "category_id_current": 2,
      "seller_id_current": 100003
    }
  ],
  "payments": [],
  "total_amount_vnd": 10000000,
  "shipping_fee_vnd": 50000,
  "discount_amount_vnd": 0,
  "final_amount_vnd": 10050000,
  "voucher_id": null,
  "voucher_current": null,
  "order_status": 0,
  "order_date": "2026-11-30T08:30:00Z",
  "deleted": false,
  "etl": {
    "synced_at": "2026-11-30T08:30:02Z",
    "source_updated_at": null,
    "run_id": null,
    "source_created_at": null
  }
}
```

Nếu có payment, mỗi phần tử chứa `transaction_id`, `method_id`, `status_code`, `amount_vnd` và `fraud_score` tùy chọn. Không tự đổi các mã trạng thái SQL sang một nhãn mới không có trong contract.

Pipeline kiểm chất lượng bổ sung:

```text
subtotal_vnd = quantity × price_at_purchase_vnd
total_amount_vnd = tổng subtotal của items
final_amount_vnd = total_amount_vnd + shipping_fee_vnd - discount_amount_vnd
```

Kiểm đúng kiểu JSON chưa đủ bảo đảm các công thức và reference; cần pipeline chất lượng và verifier. OrderSnapshot là bản đọc có thể cập nhật trạng thái/current fields, không phải archive bất biến toàn bộ đơn hàng và cũng không thay PostgreSQL để quyết định thanh toán/tồn kho.

### 5.5. Thao tác kiểm chứng document thực

Trong mongosh, dùng hai lần nhập riêng để tránh dán `use` và query thành cùng một câu:

```javascript
use oldshop_polyglot
```

```javascript
db.getName()
db.getCollectionNames()
db.getCollectionInfos({name: 'product_details'})
db.product_details.findOne({deleted: false})
db.reviews.findOne({deleted: false})
db.order_snapshots.findOne({deleted: false})
```

Nếu `findOne` trả null, kiểm database đang chọn, tổng document và filter `deleted`; không kết luận lỗi schema chỉ từ một giá trị null. Trong projection MongoDB, `{product_id:1}` nghĩa là hiển thị field, không phải chỗ thay bằng ID sản phẩm.

Lệnh validate theo sáu model và đối soát cross-store nằm tại [hướng dẫn demo, mục 8.3](HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md#83-kiểm-contract-thay-vì-chỉ-nhìn-swagger). Collection rỗng chỉ chứng minh chưa có document để kiểm, không phải PASS dữ liệu mẫu.

## 6. Câu hỏi phản biện và câu trả lời gợi ý

### Câu 1. Hệ thống phân tán theo chiến lược nào và vận hành ra sao?

> “Product được phân bố ngang theo 256 bucket xác định từ seller_id. Core giữ directory và mapping bucket–owner. API resolve site và epoch, kiểm lease trước khi truy cập. Khi chuyển site, hệ thống freeze nguồn, copy, verify rồi cutover epoch mới. FDW phục vụ báo cáo đọc liên site; đường ghi dùng owner trực tiếp.”

Minh chứng: contract hash, `bucket_assignment`, `bucket_lease`, cùng fixture trước/sau move và request API sau cutover.

### Câu 2. Vì sao không dùng product_id chia chẵn–lẻ?

> “Repository có mô hình cũ như vậy, nhưng contract bucket V2 hiện tại dùng seller_id. Cách này giữ các sản phẩm của cùng seller trong một đơn vị phân bổ và tách mapping site khỏi ID. Nếu thêm site, em chuyển bucket thay vì thay công thức chẵn–lẻ hay cấp lại ID.”

### Câu 3. Tra cứu dữ liệu phi cấu trúc như ảnh bằng cách nào?

> “Byte ảnh nằm trong MinIO. Hệ thống gắn ảnh với image_id và annotation. Neo4j tìm token trong caption/description, trả ứng viên; SQL kiểm visibility và membership; Mongo kiểm annotation hiện tại. Backend trả URL rồi frontend tải ảnh. Đây là tìm qua metadata của dữ liệu phi cấu trúc, chưa có nhận diện pixel hay embedding.”

### Câu 4. Quản lý hợp nhất dữ liệu có cấu trúc, bán cấu trúc và phi cấu trúc như thế nào?

> “Mỗi nhóm dữ liệu có nguồn chính rõ ràng. ID chung nối SQL với document và graph; bucket/key nối reference với file. ETL dựng các bản chiếu và giữ nguyên trường Mongo-owned. API tổng hợp dữ liệu khi đọc, kiểm lại nguồn nghiệp vụ trước khi trả kết quả tìm kiếm. Verifier kiểm những quan hệ mà FK của từng database không thể kiểm xuyên kho.”

### Câu 5. Tại sao không lưu tất cả vào PostgreSQL hoặc MongoDB?

> “Phần nghiệp vụ cần ràng buộc và transaction nằm trong SQL. Thuộc tính linh hoạt và object nhúng thuận tiện trong document. File lớn được lưu bằng object storage. Graph phục vụ workload quan hệ và full-text ảnh đang triển khai. Đổi lại, hệ thống phải xử lý đồng bộ, lỗi từng kho và đối soát; lựa chọn này có chi phí vận hành.”

### Câu 6. Bốn kho có nhất quán ngay lập tức không?

> “Không. Transaction SQL bảo vệ phần dữ liệu trong transaction đó; projection Mongo/graph đồng bộ bất đồng bộ. Revision và pending tránh mất cập nhật khi ACK. API revalidate giúp không trả một số kết quả cũ đã không còn hợp lệ, nhưng dữ liệu mới chưa lên index vẫn có thể chưa được tìm thấy.”

### Câu 7. Neo4j lỗi thì hệ thống có dừng hết không?

> “Các endpoint cần graph có thể trả 503 và delivery chờ xử lý. CRUD SQL không lấy Neo4j làm nguồn quyết định tồn kho. Tuy vậy, còn phải xét các dependency khác của từng endpoint; em không khẳng định mọi chức năng đều hoạt động khi một kho bất kỳ lỗi.”

### Câu 8. Site B mất kết nối có tự chuyển sang A không?

> “Không có automatic failover owner trong implementation này. Request cần B có thể thất bại tạm thời. Một bản shadow giữ ở A không được tự mở ghi, vì có thể thiếu cập nhật mới. Chuyển owner cần quy trình xác nhận dữ liệu và lease/epoch, tránh hai nơi cùng ghi.”

### Câu 9. Có hai site thì đã là HA chưa?

> “Chưa đủ. Phân bố dữ liệu khác với sao chép dự phòng. Core và các dịch vụ trên A vẫn là phụ thuộc tập trung; B có thể chỉ là VM. Muốn tuyên bố HA cần replication, failover và kiểm thử lỗi theo failure domain, cùng số đo RPO/RTO.”

### Câu 10. FDW có đồng bộ hoặc copy dữ liệu không?

> “FDW cho phép truy vấn dữ liệu từ xa. Nó không biến foreign table thành bản replica local. Trong bài này, mặt báo cáo ghép foreign view rồi lọc owner/epoch; khi thiếu site cần thiết, không coi kết quả là báo cáo đầy đủ.”

### Câu 11. Phân mảnh và replication khác nhau thế nào?

> “Phân mảnh chia tập dữ liệu hoặc tập cột thành các phần. Replication tạo bản sao. Bucket A/B phân bố product; replica PostgreSQL nếu được triển khai là sao chép. Nguồn frozen sau move là shadow phục hồi, không phải replica đang tự đồng bộ.”

### Câu 12. Chứng minh phân mảnh không mất/trùng dữ liệu thế nào?

> “Kiểm contract và assignment để mỗi bucket có một owner active; kiểm product đúng seller/bucket và lease. Dữ liệu phụ thuộc theo product. Khi tổng hợp, chỉ lấy owner/epoch hiện tại nên shadow không được tính lần hai. Với tách dọc, đối soát JOIN các fragment theo user_id để tái tạo dữ liệu.”

### Câu 13. Vì sao có thể có cùng product_id ở A và B sau move?

> “Nguồn được giữ frozen để phục hồi. Hai row vật lý không đồng nghĩa hai owner phục vụ. Core mapping, epoch và lease xác định bản nào active. Không cộng row vật lý ở cả hai site để tính inventory.”

### Câu 14. Backup SQL có phục hồi được cả ứng dụng không?

> “Chưa đủ. Cần Core và owner SQL, metadata MongoDB, byte MinIO, cấu hình/credential được quản lý riêng. Neo4j có thể rebuild từ nguồn phục hồi. Cần diễn tập ở clone và kiểm API, không chỉ thấy pg_restore hoàn tất.”

### Câu 15. Chuyển bucket có chuyển file MinIO sang B không?

> “Không trong topology hiện tại. Move chuyển dữ liệu SQL và quyền sở hữu bucket; object storage vẫn dùng chung trên A. Reference giữ nguyên. Nếu muốn phân tán/replicate object storage phải triển khai chiến lược riêng.”

### Câu 16. Tại sao index đúng nhưng query vẫn Seq Scan/COLLSCAN?

> “Planner chọn theo chi phí, selectivity, kích thước dữ liệu và điều kiện query. Query có thể không thỏa partial predicate hoặc không phù hợp key/operator. Em kiểm plan thật; không ép kết luận mọi query phải dùng index, cũng không dùng một lần explain để thay benchmark API.”

### Câu 17. Các index có dùng cùng thuật toán hash không?

> “Không. PostgreSQL dùng B-tree hoặc GIN theo catalog. MongoDB có key/options riêng. Neo4j có uniqueness và full-text. SHA-256 chia bucket và SHA-256 kiểm catalog giải quyết hai việc khác; chúng không thay cấu trúc nội bộ của các index này.”

### Câu 18. JSON linh hoạt có nghĩa không có schema không?

> “Không. Document có model strict và validator BSON. Attributes là phần linh hoạt có chủ đích. Tính hợp lệ của kiểu chưa thay kiểm reference SQL, công thức tiền và object thực tế; các phần đó cần pipeline chất lượng và verifier.”

### Câu 19. Đổi tên/giá sản phẩm có làm sai lịch sử đơn hàng không?

> “Giá tại lúc mua nằm ở price_at_purchase và subtotal của item. Snapshot có thể bổ sung title_current/category_id_current để phục vụ đọc thông tin hiện tại. Em phân biệt hai ngữ nghĩa đó, không dùng giá hiện tại của product thay giá lúc mua.”

### Câu 20. Vì sao worker done nhưng tìm ảnh vẫn rỗng?

> “Done chỉ cho biết delivery đã được xử lý. Có thể chưa có annotation, từ khóa không khớp token, sản phẩm chưa public, graph khác namespace/generation hoặc ảnh không còn thuộc sản phẩm. Em kiểm lần lượt Mongo image_metadata, Image node/full-text, SQL visibility và response items.”

### Câu 21. Khi ETL chưa kịp tạo document, người bán có lưu được caption lúc đăng không?

> “Có ở bản sửa hiện tại. API metadata kiểm quyền và membership từ SQL, rồi có thể khởi tạo document theo pipeline chuẩn nếu chưa có. Insert chỉ đặt mặc định khi chưa tồn tại, tránh xóa trường Mongo-owned do ETL hoặc thao tác khác đã tạo. Sau đó annotation được cập nhật với revision/pending.”

### Câu 22. Có cân bằng tải tự động khi seller lớn tập trung vào một bucket không?

> “Chưa. Hash giúp phân bố identity theo contract nhưng không bảo đảm tải bằng nhau. Hệ thống hỗ trợ move bucket có kiểm soát; quyết định chuyển cần dựa trên số lượng dữ liệu, lưu lượng và tải đo được. Một seller rất lớn vẫn có thể gây lệch tải trong bucket.”

## 7. Lời kết và bảng bằng chứng

**Lời kết gợi ý:**

> “Qua phần trình bày, em đã chỉ ra cách hệ thống phối hợp bốn mô hình lưu trữ bằng identity chung, quyền sở hữu dữ liệu theo trường và ETL/projection. Phần SQL được phân bố bằng bucket với owner và epoch rõ ràng; FDW phục vụ đọc liên site; move và backup/restore có mục đích riêng.
>
> Index được chọn theo workload, còn document được kiểm bằng contract và đối soát cross-store. Các khả năng em báo cáo đạt sẽ gắn với bằng chứng cụ thể trên môi trường demo.”

Điền bảng trước khi báo cáo; không tự điền số liệu minh họa thành kết quả thực:

| Hạng mục | Bằng chứng cần có | Kết quả thực tế |
|---|---|---|
| Hợp nhất một product | Cùng product/image ID ở SQL, Mongo, Neo4j và object key MinIO | Chưa điền |
| ETL/worker | Delivery, revision, pending trước/sau | Chưa điền |
| Tìm ảnh frontend | Annotation, API items, ảnh hiển thị đúng | Chưa điền |
| A/B qua mạng | Endpoint kết nối, identity site, bucket/owner | Chưa điền |
| Move A→B→A | Plan, operation ID, epoch/lease, snapshot và API | Chưa điền |
| FDW | Tổng hợp đúng owner, không tính shadow hai lần | Chưa điền |
| Backup/restore | Archive checksum, clone identity, đối soát nội dung | Chưa điền |
| Sáu index | Catalog, inventory và plan query phù hợp | Chưa điền |
| Ba document | Document thật đã che thông tin nhạy cảm, validate và reference | Chưa điền |

## 8. Bản trả lời nhanh khi thời gian phản biện ngắn

**Phân tán:** “Hash seller vào 256 bucket; Core giữ mapping; owner ghi theo lease/epoch; move qua freeze–copy–verify–cutover; FDW đọc báo cáo.”

**Hợp nhất:** “SQL giữ nghiệp vụ; Mongo giữ document/annotation; MinIO giữ file; Neo4j giữ graph/full-text; ID/reference nối các kho; ETL giữ đúng quyền sở hữu field.”

**Tìm ảnh:** “Nhập caption → Mongo revision/pending → worker cập nhật Neo4j → full-text tìm ứng viên → đối chiếu SQL/Mongo → trả URL → frontend tải ảnh.”

**Nhất quán:** “SQL transaction trong từng nguồn, projection eventual; retry/idempotency/revision và verifier giúp phục hồi/đối soát; không có ACID toàn bốn kho.”

**Index:** “Chọn từ filter và sort: B-tree cho ID/thứ tự; GIN trigram cho title; constraint key cho node; Mongo images.key cho reference ảnh; đo bằng plan thật.”

## 9. Nguồn đối chiếu trong repository

| Nội dung | Source chính |
|---|---|
| Topology A/B từ xa | [remote-b overlay](../deploy/docker-compose.polyglot.remote-b.yml), [hướng dẫn vận hành](HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md) |
| Hash/bucket và cấp ID | [bucket-v2.json](../database/distributed/contracts/bucket-v2.json), [allocation.py](../backend/app/services/allocation.py) |
| Routing, identity, lease | [db.py](../backend/app/buckets/db.py), [catalogue.py](../backend/app/buckets/catalogue.py), [003_site.sql](../database/distributed/bucket/003_site.sql) |
| Hàng đợi và graph projection | [projection.py](../backend/app/buckets/projection.py), [documents.py](../backend/app/buckets/documents.py) |
| Extract/transform/load và quyền sở hữu field | [extract.py](../backend/etl/extract.py), [transform.py](../backend/etl/transform.py), [load.py](../backend/etl/load.py), [document pipeline](../backend/etl/pipelines/documents.py) |
| API ảnh và Neo4j | [bucket API](../backend/app/buckets/api.py), [image_metadata.py](../backend/app/services/image_metadata.py), [neo4j.py](../backend/app/services/neo4j.py) |
| Form đăng bán và Shop | [product-manage.ts](../frontend/src/app/features/seller/product-manage/product-manage.ts), [shop.ts](../frontend/src/app/features/shop/shop.ts) |
| FDW bucket | [bucket_fdw.py](../backend/scripts/bucket_fdw.py), [view site](../database/distributed/bucket/011_polyglot_site.sql) |
| Move và phục hồi | [move_bucket.py](../backend/scripts/move_bucket.py), [bucket_backup_check.py](../backend/scripts/bucket_backup_check.py), [bucket_restore_verify.py](../backend/scripts/bucket_restore_verify.py) |
| Phân mảnh nội bộ và tách dọc | [002_partitioning.sql](../database/04_migrations/002_partitioning.sql), [003_vertical_split.sql](../database/04_migrations/003_vertical_split.sql) |
| Catalog và index graph | [catalog.json](../database/indexing/catalog.json), [bucket.json](../database/indexing/bucket.json), [Neo4j schema](../database/neo4j/001_schema.cypher), [bucket_indexes.py](../backend/scripts/bucket_indexes.py) |
| Contract JSON/BSON | [schemas/documents.py](../backend/app/schemas/documents.py), [mongo_schema.py](../backend/app/services/mongo_schema.py) |
| Lệnh demo chi tiết | [hướng dẫn bucket/index/Neo4j/JSON](HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md), [query SQL](demo/postgres_sites.sql), [query Mongo](demo/mongodb_indexing.mongosh.js), [query Neo4j](demo/neo4j_queries.cypher) |
