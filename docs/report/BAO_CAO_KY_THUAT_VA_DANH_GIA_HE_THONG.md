# BÁO CÁO KỸ THUẬT VÀ ĐÁNH GIÁ HỆ THỐNG CƠ SỞ DỮ LIỆU OLDSHOP

**Đề tài:** Hệ thống thương mại điện tử Chợ Cũ — OldShop.  
**Học phần:** Cơ sở dữ liệu nâng cao.  
**Ngày đối chiếu mã nguồn và tài liệu:** 29/11/2026, múi giờ Việt Nam (UTC+07:00).  
**Phạm vi:** PostgreSQL, MongoDB, MinIO, Neo4j, JSON/BSON, ETL, indexing, phân mảnh ngang/dọc, bucket v2, triển khai A/B và sao lưu–phục hồi.  
**Đối tượng đánh giá chính:** target bucket v2 polyglot; kiến trúc legacy được dùng để giải thích lịch sử phát triển và bằng chứng thực nghiệm tương ứng.

> Báo cáo được lập bằng cách đọc mã nguồn, cấu hình, tài liệu và kết quả đã lưu. Lần biên soạn này không khởi động/dừng dịch vụ, chạy lại benchmark, thay đổi dữ liệu hoặc diễn tập restore. Số liệu thực thi luôn đi kèm nguồn và phạm vi; ví dụ JSON và lệnh kiểm chứng không phải kết quả chạy mới.

<a id="loi-cam-on"></a>
## LỜI CẢM ƠN

Nhóm thực hiện xin gửi lời cảm ơn đến giảng viên phụ trách học phần Cơ sở dữ liệu nâng cao đã hướng dẫn kiến thức về thiết kế dữ liệu, tổ chức hệ thống phân tán và phương pháp đánh giá hệ quản trị cơ sở dữ liệu. Những kiến thức này là cơ sở để nhóm xây dựng, đối chiếu và giải thích kiến trúc lưu trữ của hệ thống OldShop.

Quá trình thực hiện giúp nhóm vận dụng mô hình quan hệ, document, object storage và đồ thị vào một bài toán thương mại điện tử cụ thể. Nhóm cũng nhận thức rõ hơn sự khác nhau giữa có thiết kế, có mã triển khai, có kết quả thử nghiệm và đạt yêu cầu vận hành. Nhóm mong nhận được góp ý để tiếp tục hoàn thiện sản phẩm và phương pháp kiểm chứng.

<a id="muc-luc"></a>
## MỤC LỤC

- [LỜI CẢM ƠN](#loi-cam-on)
- [MỞ ĐẦU](#mo-dau)
- [NỘI DUNG](#noi-dung)
- [1. Giới thiệu và phương pháp đánh giá](#s-1)
  - [1.1. Bài toán và mục tiêu kiến trúc](#s-1-1)
  - [1.2. Quy ước trạng thái và nguồn](#s-1-2)
  - [1.3. Đối chiếu sáu yêu cầu](#s-1-3)
- [2. Tổng quan các thành phần và kiến trúc Docker](#s-2)
  - [2.1. Vai trò và quyền sở hữu dữ liệu](#s-2-1)
  - [2.2. Sơ đồ kiến trúc tổng thể](#s-2-2)
  - [2.3. Số service theo chế độ triển khai](#s-2-3)
  - [2.4. Chức năng toàn bộ service của stack dữ liệu](#s-2-4)
  - [2.5. Các Compose khác và cách tránh đếm trùng](#s-2-5)
- [3. Thiết kế dữ liệu quan hệ, JSON và media](#s-3)
  - [3.1. PostgreSQL](#s-3-1)
    - [3.1.1. Nguồn schema và chuỗi migration](#s-3-1-1)
    - [3.1.2. Bảng, khóa và quan hệ](#s-3-1-2)
    - [3.1.3. ERD và giới hạn sơ đồ hiện hữu](#s-3-1-3)
  - [3.2. MongoDB: JSON/BSON và validator](#s-3-2)
    - [3.2.1. Nguồn chuẩn và trường dữ liệu](#s-3-2-1)
    - [3.2.2. Ví dụ JSON theo schema triển khai](#s-3-2-2)
    - [3.2.3. Nhúng, tham chiếu và đánh đổi](#s-3-2-3)
  - [3.3. MinIO và quan hệ media](#s-3-3)
  - [3.4. Neo4j: mô hình graph và phạm vi sử dụng](#s-3-4)
- [4. Kiến trúc phân tán và chiến lược phân phối dữ liệu](#s-4)
  - [4.1. Phân biệt các cơ chế tổ chức và sao chép dữ liệu](#s-4-1)
  - [4.2. Phân mảnh ngang và tái dựng dữ liệu](#s-4-2)
  - [4.3. Phân mảnh dọc người dùng và tính không mất mát](#s-4-3)
  - [4.4. Hợp đồng 256 bucket và định tuyến người bán](#s-4-4)
  - [4.5. Lease, epoch và quy trình chuyển bucket](#s-4-5)
  - [4.6. Transaction, reservation và giới hạn nhất quán](#s-4-6)
  - [4.7. Máy A/B, phân phối mạng và miền lỗi](#s-4-7)
  - [4.8. Backup từ A sang B và phục hồi toàn hệ polyglot](#s-4-8)
- [5. Quy trình ETL và luồng xử lý dữ liệu](#s-5)
  - [5.1. Mục đích và các pipeline](#s-5-1)
  - [5.2. Trigger, transform, upsert và bảo đảm xử lý](#s-5-2)
  - [5.3. Tệp triển khai, lịch chạy và tham số](#s-5-3)
  - [5.4. Kết quả ETL đã lưu](#s-5-4)
- [6. Thiết kế indexing và kiểm chứng hiệu quả](#s-6)
  - [6.1. Kiểm kê và các phiên bản](#s-6-1)
  - [6.2. Cơ sở lựa chọn index PostgreSQL](#s-6-2)
  - [6.3. MongoDB: đủ 19 index nền và phần bổ sung bucket](#s-6-3)
  - [6.4. JSON cấu hình, snapshot và cơ chế áp dụng](#s-6-4)
  - [6.5. Benchmark hiện có và bảng đối chiếu trước/sau](#s-6-5)
    - [6.5.1. Điều kiện đo và thiếu mốc trước](#s-6-5-1)
    - [6.5.2. Đọc EXPLAIN PostgreSQL](#s-6-5-2)
    - [6.5.3. Đọc executionStats MongoDB](#s-6-5-3)
  - [6.6. Index mới ở mức đề xuất](#s-6-6)
  - [6.7. Index Neo4j và cách sử dụng bucket_product_key](#s-6-7)
- [7. Đánh giá kết quả triển khai](#s-7)
  - [7.1. Tổng hợp theo trạng thái bằng chứng](#s-7-1)
  - [7.2. Tính nhất quán của tài liệu và sản phẩm báo cáo](#s-7-2)
- [8. Hạn chế và kế hoạch hoàn thiện sản phẩm](#s-8)
  - [8.1. Nguyên tắc tiến độ](#s-8-1)
  - [8.2. Bảng tiến độ và việc còn lại](#s-8-2)
- [9. Kết luận và mức độ đáp ứng yêu cầu](#s-9)
- [10. Phụ lục đường dẫn và hướng dẫn kiểm chứng](#s-10)
  - [10.1. Nguồn triển khai chính](#s-10-1)
  - [10.2. Bảng đọc bằng chứng và hướng dẫn kiểm chứng](#s-10-2)
  - [10.3. Nguồn còn thiếu để nâng mức kết luận](#s-10-3)
- [KẾT LUẬN](#ket-luan)
- [Tài liệu tham khảo](#tai-lieu-tham-khao)

*Markdown không có số trang cố định. Mục lục sử dụng liên kết đến các phần; số trang được cập nhật khi xuất sang Word/PDF.*

<a id="mo-dau"></a>
## MỞ ĐẦU

Hệ thống thương mại điện tử cần quản lý nhiều nhóm dữ liệu có yêu cầu khác nhau. Giá, số lượng tồn kho, ví, đơn hàng và thanh toán cần giao dịch và ràng buộc chặt chẽ. Thuộc tính sản phẩm thay đổi theo danh mục cần cấu trúc linh hoạt. Ảnh/video cần lưu nội dung byte và phục vụ tải xuống. Chức năng tìm sản phẩm liên quan cần khai thác quan hệ giữa các thực thể. Đồng thời, việc phân phối dữ liệu và phục hồi khi xảy ra lỗi làm tăng yêu cầu về định danh, quyền sở hữu và tính nhất quán.

OldShop áp dụng kiến trúc kết hợp nhiều công nghệ: PostgreSQL giữ dữ liệu nghiệp vụ quan hệ; MongoDB quản lý thuộc tính linh hoạt và các bản đọc; MinIO lưu object media; Neo4j lưu đồ thị dẫn xuất phục vụ tìm kiếm và quan hệ sản phẩm. Phiên bản bucket v2 bổ sung core điều phối và các PostgreSQL site lưu tập sản phẩm theo bucket người bán.

Báo cáo giải thích kiến trúc theo mã nguồn hiện có, đánh giá các phép thử đã lưu và xác định công việc cần làm để nâng mức kết luận. Báo cáo DOCX tham khảo được sử dụng cho cách trình bày và bối cảnh môn học; nội dung kỹ thuật được đối chiếu lại với repository, không sao chép các thống kê cũ sang phiên bản mới.

<a id="noi-dung"></a>
## NỘI DUNG

<a id="s-1"></a>
## 1. Giới thiệu và phương pháp đánh giá

<a id="s-1-1"></a>
### 1.1. Bài toán và mục tiêu kiến trúc

OldShop hỗ trợ tài khoản mua/bán, đăng sản phẩm, kiểm duyệt, quản lý giỏ hàng, đặt hàng, giao dịch và phản hồi. Một người dùng có thể đồng thời là người mua và người bán. Đơn hàng có thể chứa sản phẩm của nhiều người bán, vì vậy không thể mặc định một `seller_id` duy nhất cho toàn đơn.

Mục tiêu kỹ thuật gồm: phân định nguồn ghi chuẩn của từng trường; giữ ràng buộc nghiệp vụ; hỗ trợ document có thuộc tính mở nhưng kiểm soát được; tách byte media khỏi bảng; định tuyến đến đúng site; tạo các bản đọc có thể dựng lại; kiểm chứng index bằng kế hoạch thực thi; phục hồi có đối soát thay vì chỉ tạo được tệp backup.

Lựa chọn nhiều hệ lưu trữ làm tăng khả năng biểu diễn dữ liệu, đồng thời tạo chi phí vận hành. Hệ thống phải xử lý sự kiện lặp, ghi thành công ở một kho nhưng lỗi ở kho khác, phiên bản projection cũ và tình huống nguồn sở hữu thay đổi trong khi yêu cầu đang chạy.

<a id="s-1-2"></a>
### 1.2. Quy ước trạng thái và nguồn

| Ký hiệu | Trạng thái | Căn cứ và giới hạn |
|---|---|---|
| TK | Đã thiết kế | Có mô hình/đặc tả; không tự xác nhận đã chạy. |
| HT | Có triển khai | Có DDL, code, Compose hoặc công cụ thực hiện. |
| BC | Có bằng chứng thực thi đã lưu | Có output cụ thể; kết luận chỉ áp dụng cho phiên bản, dữ liệu và môi trường của output đó. |
| QS | Có quan sát do người vận hành cung cấp | Ví dụ ảnh Neo4j trong phiên làm việc; chỉ xác nhận nội dung trực tiếp nhìn thấy. |
| CB | Chưa đủ bằng chứng nghiệm thu | Có thể đã làm trong thực tế, nhưng thiếu artifact để người khác đánh giá độc lập. |

Các trạng thái có thể cùng tồn tại. Một chức năng có HT+BC ở lab vẫn có thể CB đối với yêu cầu production. Đường dẫn liên kết trong tài liệu tính từ thư mục `docs/report/`; đường dẫn trong dấu mã tính từ gốc repository.

Thứ tự ưu tiên nguồn: (1) SQL, contract, model và code để xác định hành vi triển khai; (2) JSON/log thực thi để xác định kết quả; (3) runbook để xác định quy trình; (4) báo cáo/sơ đồ cũ để giải thích lịch sử. Không gộp số liệu ngày 05/11, 11/11, 17/11 và 27/11 thành một lần thử.

Tài liệu vận hành ngày 28/11 mô tả máy A Linux Mint và máy B Ubuntu VM. Báo cáo ghi nhận cấu hình A/B này, nhưng không suy ra hai máy vật lý độc lập. Ảnh Browser do người dùng cung cấp xác nhận có kết nối Neo4j và dữ liệu node; không thay thế log nghiệm thu toàn topology. Nguồn: [vận hành A/B](../HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md), [validation polyglot](../evidence/polyglot/validation.json).

<a id="s-1-3"></a>
### 1.3. Đối chiếu sáu yêu cầu

Sáu nhóm dưới đây là khung đối chiếu nội dung báo cáo tham khảo, không phải xác nhận đã nhận được một rubric chấm điểm độc lập từ giảng viên.

| STT | Nhóm yêu cầu | Nội dung đáp ứng trong báo cáo |
|---|---|---|
| 1 | Tổng hợp thiết kế dữ liệu | Chương 2–3: vai trò, ownership, bảng/khóa, document, object và graph. |
| 2 | Thiết kế và đánh giá phân tán | Chương 4: phân mảnh, partition, bucket, FDW, A/B và phục hồi. |
| 3 | Thiết kế JSON | Mục 3.2, Chương 5: kiểu dữ liệu, required/default, validator, embedding/reference và biến đổi. |
| 4 | Thiết kế indexing | Chương 6: kiểm kê theo release, lựa chọn index, hash, query plan và giới hạn benchmark. |
| 5 | Kế hoạch hoàn thiện | Chương 8: khoảng trống, ưu tiên, đầu ra và điều kiện nghiệm thu. |
| 6 | Tổng hợp phục vụ báo cáo/thuyết trình | Chương 7, 9–10: ma trận đánh giá, kết luận và các lệnh kiểm chứng. |

<a id="s-2"></a>
## 2. Tổng quan các thành phần và kiến trúc Docker

<a id="s-2-1"></a>
### 2.1. Vai trò và quyền sở hữu dữ liệu

| Thành phần | Dữ liệu/trách nhiệm chính | Dữ liệu không nên coi là nguồn ghi chuẩn ở đây |
|---|---|---|
| PostgreSQL core | Người dùng, quyền, cart/order/payment, directory, cấp ID, mapping bucket, journal thao tác và trạng thái projection. | Không chứa byte ảnh/video; không là chủ sở hữu annotations Mongo. |
| PostgreSQL owner site | Sản phẩm, giá/tồn kho, quan hệ ảnh, reservation/stock operation, lease và sự kiện tại site. | Bản shadow không là owner đang hoạt động. |
| MongoDB | `attributes`, `tags`, annotation ảnh và các field do Mongo sở hữu; sáu nhóm document nghiệp vụ/read model. | Giá/tồn kho hiển thị hoặc snapshot không thay nguồn giao dịch PostgreSQL. |
| MinIO | Byte ảnh, video và avatar theo bucket/key. | Không quản lý giá, membership hay quyền sở hữu bucket SQL. |
| Neo4j | Projection node/relationship, full-text metadata ảnh và gợi ý quan hệ; có thể dựng lại từ nguồn. | Không quyết định trừ tồn kho, thanh toán hoặc xác thực. |
| Worker | Chuyển đổi, delivery, retry, reconcile, cập nhật trạng thái và cleanup có kiểm reference. | Không tạo transaction ACID chung cho mọi hệ lưu trữ. |

Ownership được xác định ở mức trường, không chỉ ở mức document. ETL dùng cập nhật một phần để giữ nguyên thuộc tính/annotation do Mongo quản lý. API tìm ảnh nhận ứng viên từ Neo4j rồi kiểm lại SQL/Mongo trước khi trả kết quả. Nguồn: [load](../../backend/etl/load.py), [field ownership](../../backend/etl/pipelines/documents.py), [bucket API](../../backend/app/buckets/api.py).

<a id="s-2-2"></a>
### 2.2. Sơ đồ kiến trúc tổng thể

```mermaid
flowchart TB
  Client[Trình duyệt] --> Front[Angular / Nginx]
  subgraph A[Máy A: Linux Mint]
    Front --> API[FastAPI]
    API --> Core[(PostgreSQL core)]
    API --> SiteA[(PostgreSQL site A)]
    API --> SiteC[(PostgreSQL site C: mở rộng)]
    API --> Mongo[(MongoDB)]
    API --> Minio[(MinIO: byte media)]
    API --> Graph[(Neo4j: projection)]
    Core --> Routing[Directory / bucket assignment / epoch]
    Routing --> API
    Core --> Events[Outbox / app_event / app_delivery]
    SiteA --> Events
    SiteC --> Events
    Events --> Worker[Worker projection và bảo trì]
    Worker --> Mongo
    Worker --> Graph
    Worker --> Minio
    Core --> FDW[FDW / bucket_reporting.product]
    FDW --> SiteA
    FDW --> SiteC
  end
  subgraph B[Máy B: Ubuntu VM]
    SiteB[(PostgreSQL site B)]
  end
  API -->|DSN qua mạng| SiteB
  SiteB --> Events
  FDW --> SiteB
```

Đây là sơ đồ logic theo overlay remote B. Các mũi tên sự kiện biểu thị luồng đọc/ghi qua kết nối, không phải message broker riêng. Trong mô hình lab được tài liệu mô tả, VM B còn nằm trên cùng laptop với A; hai khối trên chưa phải hai miền lỗi phần cứng độc lập.

Sơ đồ và nguồn chi tiết hiện có: [kiến trúc polyglot](../diagram/polyglot/08_kien_truc_tong_quat.svg), [luồng Neo4j](../diagram/polyglot/11_neo4j_flow.svg).

<a id="s-2-3"></a>
### 2.3. Số service theo chế độ triển khai

Service được đếm theo tên sau khi ghép base và overlay; không cộng các khai báo override như container mới. Bảng là kiểm kê cấu hình, không phải kết quả `docker ps` ngày lập báo cáo.

| Chế độ | Service được chọn | Tiến trình dài hạn/helper | Job một lần | Giải thích |
|---|---:|---:|---:|---|
| Bucket base, không profile | 6 | 6 | 0 | core, site-a, site-b, mongo, neo4j, backend. |
| Bucket base + app + tools + expansion | 10 | 10 | 0 | Thêm worker, frontend, tools, site-c. |
| Bucket + polyglot, không profile | 8 | 7 | 1 | Thêm MinIO và job minio-init. |
| Polyglot local + app + tools + expansion | 12 | 11 | 1 | Bốn SQL endpoint core/A/B/C, Mongo, Neo4j, MinIO, backend/worker/frontend/tools và init. |
| Polyglot local + các profile trên + recovery | 14 | 12 | 2 | Thêm restore-minio và restore-minio-init. |
| Polyglot remote B: phần A, app + tools + expansion | 11 | 10 | 1 | site-b local chuyển sang profile local-site-b và không được chọn. |
| A như trên + một PostgreSQL site-b trên B | 12 trên hai môi trường | 11 | 1 | Không đếm container site-b local đã dừng như owner thứ hai. |
| Legacy distributed mặc định | 9 | 6 | 3 | Kiến trúc primary/Mongo replica set và ETL cũ. |
| Legacy distributed + resilience | 13 | 9 | 4 | Thêm PG standby, Mongo2/3 và mongo-expand. |

`tools` là helper thường được giữ chạy để `exec`, không phải một hệ quản trị dữ liệu mới. Các service profile `recovery` không cần chạy thường xuyên. Nguồn: [bucket base](../../deploy/docker-compose.bucket.yml), [polyglot overlay](../../deploy/docker-compose.polyglot.yml), [remote B](../../deploy/docker-compose.polyglot.remote-b.yml), [legacy distributed](../../deploy/docker-compose.distributed.yml).

<a id="s-2-4"></a>
### 2.4. Chức năng toàn bộ service của stack dữ liệu

| Service polyglot | Chức năng | Dữ liệu bền vững/phạm vi |
|---|---|---|
| core | Directory, phân công bucket, transaction trung tâm, các bảng vận hành. | PostgreSQL volume riêng, DB oldshop_core. |
| site-a | Owner sản phẩm theo bucket tại A. | DB oldshop_1. |
| site-b | Owner theo bucket tại B; local hoặc remote theo chế độ. | DB oldshop_2; không đồng thời dùng hai đích làm owner. |
| site-c | Site mở rộng và diễn tập move. | DB oldshop_3, profile expansion. |
| mongo | Document và metadata; cấu hình polyglot là mongod đơn, không phải replica set legacy. | Volume Mongo, DB oldshop_polyglot. |
| neo4j | Graph projection và full-text index. | Volume graph, namespace dataset/generation. |
| minio | Object storage S3 cho media. | polyglot_objects. |
| minio-init | Tạo bucket private và quyền truy cập ứng dụng. | Job một lần; không lưu object thay MinIO. |
| backend | API, route owner, giao dịch, ghép dữ liệu, media gateway. | Không chạy bootstrap legacy vì BUCKET_MODE/SKIP_DB_INIT. |
| worker | Consumer SQL/Mongo/graph, khôi phục thao tác và bảo trì. | Entry point scripts.graph worker. |
| frontend | Giao diện Angular/Nginx; proxy API/media. | Static application image. |
| tools | Setup, migration, seed, index verification, backup và kiểm thử. | Source mount chỉ đọc theo Compose; quyền quản trị tách runtime. |
| restore-minio | Object store riêng cho diễn tập restore. | Volume polyglot_restore_objects. |
| restore-minio-init | Khởi tạo bucket/quyền của store phục hồi. | Job một lần, profile recovery. |

Runtime polyglot dùng role PostgreSQL `bucket_app` và Mongo user ứng dụng; tools giữ quyền quản trị để tạo schema/database clone. Neo4j lab vẫn dùng credential quản trị, nên chưa thể coi là cấu hình phân quyền production hoàn chỉnh. `depends_on` và healthcheck hỗ trợ startup; không tự cung cấp failover sau startup. Nguồn: [runbook polyglot](../runbooks/polyglot.md).

Legacy distributed có các service khác: `pg-primary`, `pg-replica`, `mongo1/2/3`, `mongo-init`, `mongo-expand`, `mongo-schema-init`, `minio`, `minio-init`, `backend`, `frontend`, `etl-worker`, `etl-test`. Trong đó init/expand/schema-init/minio-init là job khởi tạo; `etl-test` là helper theo command thực tế, không mặc định là toàn bộ pytest suite.

<a id="s-2-5"></a>
### 2.5. Các Compose khác và cách tránh đếm trùng

| Tệp | Mục service trong tệp | Tên khai báo (có thể là override) |
| --- | --- | --- |
| [deploy/docker-compose.bucket-ab-a.yml](../../deploy/docker-compose.bucket-ab-a.yml) | 9 | `core`, `site-a`, `site-c`, `mongo`, `neo4j`, `backend`, `worker`, `frontend`, `tools` |
| [deploy/docker-compose.bucket.yml](../../deploy/docker-compose.bucket.yml) | 10 | `core`, `site-a`, `site-b`, `site-c`, `mongo`, `neo4j`, `backend`, `worker`, `frontend`, `tools` |
| [deploy/docker-compose.distributed.yml](../../deploy/docker-compose.distributed.yml) | 14 | `pg-primary`, `pg-replica`, `mongo1`, `mongo2`, `mongo3`, `mongo-init`, `mongo-expand`, `minio`, `minio-init`, `mongo-schema-init`, `backend`, `etl-worker`, `etl-test`, `frontend` |
| [deploy/docker-compose.elk.yml](../../deploy/docker-compose.elk.yml) | 5 | `elasticsearch`, `es-setup`, `kibana`, `filebeat`, `grafana` |
| [deploy/docker-compose.gui.yml](../../deploy/docker-compose.gui.yml) | 1 | `mongo1` |
| [deploy/docker-compose.loki.yml](../../deploy/docker-compose.loki.yml) | 3 | `loki`, `promtail`, `grafana` |
| [deploy/docker-compose.monitoring.yml](../../deploy/docker-compose.monitoring.yml) | 4 | `prometheus`, `node-exporter`, `postgres-exporter`, `grafana` |
| [deploy/docker-compose.polyglot.dev.yml](../../deploy/docker-compose.polyglot.dev.yml) | 2 | `backend`, `worker` |
| [deploy/docker-compose.polyglot.remote-b.yml](../../deploy/docker-compose.polyglot.remote-b.yml) | 4 | `site-b`, `backend`, `worker`, `tools` |
| [deploy/docker-compose.polyglot.yml](../../deploy/docker-compose.polyglot.yml) | 14 | `core`, `site-a`, `site-b`, `site-c`, `mongo`, `neo4j`, `minio`, `minio-init`, `restore-minio`, `restore-minio-init`, `backend`, `worker`, `frontend`, `tools` |
| [deploy/docker-compose.yml](../../deploy/docker-compose.yml) | 4 | `postgres`, `backend`, `frontend`, `caddy` |
| [deploy/sites/compose.catalog.yml](../../deploy/sites/compose.catalog.yml) | 1 | `catalogue` |
| [deploy/sites/compose.site-a.yml](../../deploy/sites/compose.site-a.yml) | 1 | `pg-a` |
| [deploy/sites/compose.site-b.yml](../../deploy/sites/compose.site-b.yml) | 1 | `pg-b` |
| [docker-compose.yml](../../docker-compose.yml) | 3 | `postgres`, `backend`, `frontend` |

Kiểm kê đọc tĩnh nhận diện 15 tệp Compose trong repository hiện tại. Không dùng thống kê 10 tệp của báo cáo cũ. `polyglot.dev` chỉ đổi cách mount source của backend/worker; `polyglot.remote-b` đổi DSN/profile, không bổ sung một Mongo hoặc một backend mới. `bucket-ab-a` là phương án cấu hình A riêng, không cộng thêm vào stack polyglot đang chọn. PostgreSQL `pg-a/pg-b` của FDW v1 và `site-a/site-b` của bucket v2 là hai dòng triển khai cần phân biệt.

Các địa chỉ demo polyglot: frontend `57700`, API `57780`, core/A/B/C `57730/57731/57732/57733`, Mongo `57717`, MinIO API/Console `57790/57791`, Neo4j Browser/Bolt `57774/57787`. Remote B trong overlay hiện trỏ `192.168.56.101:57732`; địa chỉ này là cấu hình lab, cần đối chiếu lại khi đổi mạng.

<a id="s-3"></a>
## 3. Thiết kế dữ liệu quan hệ, JSON và media

<a id="s-3-1"></a>
### 3.1. PostgreSQL

<a id="s-3-1-1"></a>
#### 3.1.1. Nguồn schema và chuỗi migration

Nguồn chuẩn là [schema baseline](../../database/01_schema/), [migration](../../database/04_migrations/), [bootstrap](../../backend/scripts/init_db.py) và [migration runner](../../backend/scripts/migrate.py). Baseline có 18 bảng nghiệp vụ. Sau tách user thành bốn bảng, có 21 bảng nghiệp vụ; cộng các bảng ETL/cleanup và lịch sử migration, cấu trúc legacy có 28 bảng logic. Partition con không được cộng như một thực thể nghiệp vụ mới.

| Migration | Thay đổi |
|---|---|
| 001_indexes.sql | Index theo workload, trigram, catalogue và unique cart/product. |
| 002_partitioning.sql | Order HASH bốn partition; system_log RANGE theo tháng, DEFAULT và khóa ghép. |
| 003_vertical_split.sql | User core/profile/secret/wallet; view users_full và kiểm tái dựng. |
| 004_media_metadata.sql | content_type, size_bytes cho quan hệ ảnh. |
| 005_etl_outbox.sql | Outbox, provenance thời gian, runs/state và aggregate bán hàng. |
| 006_media_cleanup.sql | Hàng đợi xóa media, retry và trigger liên quan. |
| 007_indexing_v2.sql | Bổ sung index và chốt snapshot index-v1. |
| 008_fragmentation_seller_index.sql | Index seller/date/id, chốt index-v2-fragmentation. |

Bucket v2 không chỉ đổi DSN của database legacy. Bootstrap schema-only từ chối database legacy không rỗng và áp phần mở rộng core/site theo installation/dataset/contract digest. Thư mục [bucket DDL](../../database/distributed/bucket/) có 15 tệp 001–015, được áp theo vai trò và lịch sử setup, không phải 15 migration đều áp giống nhau cho mọi site. Các phần mở rộng gồm event/delivery, directory/lease, reservation/stock operation, seed ledger/manifest, payment/fulfillment, graph generation, runtime binding và index release. Nguồn: [bucket_schema](../../backend/scripts/bucket_schema.py), [bucket_setup](../../backend/scripts/bucket_setup.py).

<a id="s-3-1-2"></a>
#### 3.1.2. Bảng, khóa và quan hệ

| Nhóm/bảng | Khóa, quan hệ và vai trò |
|---|---|
| user_core | user_id PK; danh tính, email/username, trạng thái/trust/time; gốc các FK người dùng. |
| user_profile | user_id vừa PK vừa FK core; tên, điện thoại, địa chỉ, avatar. |
| user_secret | user_id PK/FK; password hash và token xác thực/reset. |
| user_wallet | user_id PK/FK; balance dạng NUMERIC. |
| role, user_role | Quan hệ người dùng–vai trò nhiều–nhiều. |
| category | category_id PK; parent_id tự tham chiếu; trạng thái danh mục. |
| product | product_id PK; seller/category/approver; giá, số lượng, trạng thái và soft-delete; bucket_id/revision trên site. |
| product_image | image_id PK; product_id FK tại site; URL, thứ tự, primary, content type và size. |
| shopping_cart, shopping_cart_item | Giỏ theo người dùng; unique cart/product; reservation_id trong bucket. |
| contact_info | Địa chỉ liên hệ thuộc người dùng. |
| order, order_detail | Buyer, địa chỉ, phương thức, tiền; line product/quantity/price; bucket line có product_snapshot JSONB. |
| transaction, payment_method, voucher | Giao dịch tiền, phương thức và giảm giá; không dùng graph quyết định thanh toán. |
| review | Review/report liên hệ buyer/product; rating 0 biểu thị report theo hợp đồng ứng dụng. |
| system_log, violation_log, system_feedback | Nhật ký, xử lý vi phạm và liên hệ; không mặc định mọi nội dung nhạy cảm được sao sang Mongo. |
| etl_outbox, etl_time_origin, etl_runs, etl_state | Sự kiện, nguồn thời gian, lịch sử chạy và trạng thái xử lý. |
| report_daily_sales, media_deletions, schema_migrations | Aggregate, cleanup media và lịch sử schema. |

Trong bucket v2, các bảng `order_detail`, `shopping_cart_item`, `review` tại core tham chiếu `catalogue_directory(product_id)` thay vì FK trực tiếp đến product ở database khác. Đó là điểm định danh ổn định, không phải FK xuyên mạng đến owner site. Lifecycle và quy trình provisioning/recovery bảo đảm ý nghĩa nghiệp vụ bổ sung cho FK này.

| Bảng bucket trọng yếu | Ý nghĩa kỹ thuật |
|---|---|
| site_registry | Danh sách site, alias DSN và trạng thái active. |
| bucket_assignment | 256 bucket; owner_site_id, ownership_epoch, mapping_revision, active/moving. |
| catalogue_directory | product_id PK, seller_id, bucket_id, lifecycle và operation_id. |
| seller_bucket | Ghi nhận seller/bucket ở core/site theo vai trò. |
| bucket_installation | Dataset, contract/schema digest, instance/site identity. |
| bucket_lease | Quyền phục vụ ghi tại site: active/frozen/staging và epoch. |
| global_id_allocator | Cấp khoảng ID integer theo entity tại core. |
| stock_reservation, stock_operation | Giữ/commit/release tồn kho và chống lặp thao tác tại owner. |
| commerce_operation | UUID thao tác, request_hash, payload/state/result để phục hồi. |
| app_event, app_delivery | Event nguồn và ACK/retry riêng cho Mongo/graph. |
| bucket_moves | Nhật ký move, source/target/epoch, state, checksum/details. |
| seed_runs, seed_entities, seed_manifest | Run/hash, ánh xạ ID và manifest dữ liệu tái lập. |
| graph_projection_state, bucket_worker_state | Generation graph và sức khỏe worker. |
| bucket_index_release | Ràng buộc revision/digest index với release nền. |

Một số kiểm tra nghiệp vụ nằm ngoài DDL: địa chỉ phải thuộc buyer; seller không tự mua; tổng tiền khớp từng line; reservation không bị commit/release hai lần. Vì vậy, đánh giá cần cả constraint, API và test lỗi, không chỉ ERD.

<a id="s-3-1-3"></a>
#### 3.1.3. ERD và giới hạn sơ đồ hiện hữu

```mermaid
erDiagram
  USER_CORE ||--o| USER_PROFILE : profile
  USER_CORE ||--o| USER_SECRET : secret
  USER_CORE ||--o| USER_WALLET : wallet
  USER_CORE ||--o{ CATALOGUE_DIRECTORY : seller
  BUCKET_ASSIGNMENT ||--o{ CATALOGUE_DIRECTORY : routes
  SITE_REGISTRY ||--o{ BUCKET_ASSIGNMENT : owns
  USER_CORE ||--o{ ORDER : buys
  ORDER ||--o{ ORDER_DETAIL : contains
  CATALOGUE_DIRECTORY ||--o{ ORDER_DETAIL : references
  CATALOGUE_DIRECTORY ||--o{ REVIEW : references
  BUCKET_LEASE ||--o{ PRODUCT : hosts
  PRODUCT ||--o{ PRODUCT_IMAGE : images
  PRODUCT ||--o{ STOCK_RESERVATION : reserves
```

ERD rút gọn trình bày core và site cùng hình để giải thích, nhưng không biểu diễn một FK vật lý từ `CATALOGUE_DIRECTORY` đến `PRODUCT` xuyên database. Việc khớp product/directory được verifier và giao thức ứng dụng kiểm tra.

Sơ đồ [ERD khái niệm polyglot](../diagram/polyglot/01_erd_khai_niem.svg) và [Class Diagram JSON](../diagram/polyglot/09_json_class_overview.svg) phù hợp để thuyết trình; DDL là nguồn constraint đầy đủ. [07_erd_current.dbml](../diagram/07_erd_current.dbml) phản ánh lớp legacy 28 bảng, chưa bao phủ toàn bộ extension bucket. Hình baseline 18 bảng không được ghi nhãn là ERD hiện hành đầy đủ.

Các bảng con user có quan hệ tối đa một dòng theo PK/FK; FK không buộc mọi core luôn có đủ profile/secret/wallet khi ghi SQL trực tiếp. ORM/API phải tạo đủ trong transaction. Những khác biệt model/DDL được ghi trong báo cáo cũ cần tái kiểm trước khi khẳng định đã khắc phục; báo cáo này không tự sửa schema.

<a id="s-3-2"></a>
### 3.2. MongoDB: JSON/BSON và validator

<a id="s-3-2-1"></a>
#### 3.2.1. Nguồn chuẩn và trường dữ liệu

Hợp đồng document đặt tại [documents.py](../../backend/app/schemas/documents.py). [mongo_schema.py](../../backend/app/services/mongo_schema.py) chuyển JSON Schema từ model sang BSON validator; [init_mongo.py](../../backend/scripts/init_mongo.py) áp validator/index. Không coi ví dụ JSON trong tài liệu thiết kế cũ là nguồn chuẩn nếu khác model hiện tại.

Envelope chung gồm `_id` là string, `schema_version = 1` và `deleted` boolean. Model strict, từ chối field ngoài hợp đồng; mặc định ứng dụng không có nghĩa Mongo server tự điền default cho một lệnh insert trực tiếp. `attributes` là object mở cho JsonValue trong khi cấu trúc ngoài vẫn được kiểm soát. Ngày giờ yêu cầu timezone tại lớp ứng dụng, được lưu BSON Date; integer ánh xạ BSON int/long, number có thể là double/int/long.

| Collection | Cấu trúc và quy tắc chính |
|---|---|
| product_details | product_id/category_id; description/video_url; weight/dimensions/condition; attributes/tags; images và image_metadata; updated_at, revision và provenance. |
| order_snapshots | order_id; buyer; items tối thiểu một; payments; tiền `_vnd` integer; voucher_current; order_date, status và etl. |
| reviews | review/product/buyer IDs; type/rating; nội dung; moderation/evidence do Mongo sở hữu; report iff rating=0. |
| system_logs | log_id + created_at; actor/action/resource; payload đã chọn; TTL 90 ngày. |
| violation_logs | target_user_id, reason/action, created_at; actor_id nullable vì nguồn không có actor riêng. |
| contact_messages | feedback/user ID, subject/content/status, attachments; projection hiện dùng nội dung đã rút gọn. |

Ngoài sáu collection hợp đồng có `etl_errors` và các collection nội bộ như `_index_catalog_state`, `bucket_installation`. Chúng không phải sáu document nghiệp vụ bổ sung. `schema_version` của document độc lập với phiên bản seed recipe, migration và index release.

`ProductDetails` phân biệt `images` (membership/reference ảnh) với `image_metadata` (caption/description theo image_id). `metadata_revision` và `graph_pending_revision` theo dõi cập nhật metadata; không yêu cầu bằng `catalogue_revision` của PostgreSQL. `metadata_seed_owner` hỗ trợ replay seed không ghi đè metadata đã thuộc người dùng.

Tiền trong order snapshot dùng số nguyên VND không âm; voucher discount có trường chuỗi decimal để giữ ý nghĩa chính xác. Trường hậu tố `_current` phản ánh lookup hiện tại, không được trình bày như snapshot bất biến của mọi thuộc tính tại thời điểm mua.

<a id="s-3-2-2"></a>
#### 3.2.2. Ví dụ JSON theo schema triển khai

Các giá trị dưới đây là dữ liệu minh họa hợp đồng, không phải trích xuất từ database hiện tại. ISO-8601 trong JSON được parser chuyển thành datetime/BSON Date; không insert nguyên chuỗi ngày giờ vào Mongo nếu validator đòi BSON Date.

**Ví dụ ProductDetails:**

```json
{
  "_id": "product:100001",
  "schema_version": 1,
  "deleted": false,
  "product_id": 100001,
  "category_id": 2,
  "description": "Máy tính đã qua sử dụng, hoạt động ổn định.",
  "video_url": "/media/videos/products/100001/0123456789abcdef0123456789abcdef.mp4",
  "weight_grams": 1800,
  "dimensions": {"length": 32.0, "width": 22.0, "height": 2.0, "unit": "cm"},
  "dimensions_raw": "32x22x2 cm",
  "condition": {"grade": 8, "warranty_months": 1, "defects": ["Xước nhẹ vỏ"]},
  "attributes": {"brand": "ExampleBrand", "ram_gb": 16, "color": "silver"},
  "tags": ["laptop", "do-cu"],
  "images": [
    {
      "bucket": "product-images",
      "key": "products/demo/laptop.jpg",
      "content_type": "image/jpeg",
      "size": 123456,
      "image_id": 100001,
      "is_primary": true,
      "display_order": 0
    }
  ],
  "image_metadata": [
    {"image_id": 100001, "caption": "Laptop bạc", "description": "Ảnh mặt trước máy tính"}
  ],
  "metadata_revision": 2,
  "graph_pending_revision": null,
  "metadata_seed_owner": null,
  "updated_at": "2026-11-29T09:00:00+07:00",
  "etl": {
    "synced_at": "2026-11-29T09:00:05+07:00",
    "source_updated_at": "2026-11-29T09:00:00+07:00",
    "run_id": null,
    "source_created_at": null
  }
}
```

**Ví dụ OrderSnapshot:**

```json
{
  "_id": "order:100001",
  "schema_version": 1,
  "deleted": false,
  "order_id": 100001,
  "buyer": {"id": 100003, "region": "unknown"},
  "items": [
    {
      "product_id": 100001,
      "quantity": 1,
      "price_at_purchase_vnd": 3000000,
      "subtotal_vnd": 3000000,
      "title_current": "Laptop đã qua sử dụng",
      "category_id_current": 2,
      "seller_id_current": 100004
    }
  ],
  "payments": [],
  "total_amount_vnd": 3000000,
  "shipping_fee_vnd": 30000,
  "discount_amount_vnd": 0,
  "final_amount_vnd": 3030000,
  "voucher_id": null,
  "voucher_current": null,
  "order_status": 0,
  "order_date": "2026-11-29T09:10:00+07:00",
  "etl": {"synced_at": "2026-11-29T09:10:05+07:00"}
}
```

Hai mẫu minh họa envelope, embedded object/array, reference ID, đơn vị tiền và timezone. Chúng không chứng minh các ID/key/object đang tồn tại. Tính hợp lệ schema và tính nhất quán liên kho là hai phép kiểm khác nhau. [Sơ đồ chi tiết ProductDetails](../diagram/polyglot/10_json_product_detail.svg) hỗ trợ giải thích phần nhúng.

<a id="s-3-2-3"></a>
#### 3.2.3. Nhúng, tham chiếu và đánh đổi

| Lựa chọn | Lợi ích | Đánh đổi/biện pháp |
|---|---|---|
| Nhúng condition/dimensions/attributes/tags | Đọc thuộc tính cùng document; hỗ trợ nhiều loại hàng. | Cần đơn vị, kiểu, giới hạn và validator; object mở không có nghĩa mọi giá trị đều có ích để index. |
| Nhúng images/image_metadata | Đọc theo sản phẩm, cập nhật annotation theo revision. | Không nhúng byte ảnh; kiểm image_id thật thuộc sản phẩm; giới hạn số metadata entry. |
| Nhúng buyer/items/payments vào snapshot | Giảm ghép khi đọc lịch sử đơn. | Có độ trễ ETL; field `_current` có thể thay đổi; không dùng snapshot để chốt thanh toán. |
| Giữ ID tham chiếu SQL | Giữ định danh xuyên kho và khả năng đối soát. | Mongo không tự có FK sang SQL; API/verifier phải kiểm. |
| Partial upsert | Không ghi đè attributes/tags/moderation khi replay nguồn SQL. | Cần danh sách ownership thống nhất và test replay. |

Mongo flexible schema không đồng nghĩa schema-free. Validator kiểm trường/kiểu/giới hạn; model/transform còn kiểm các quan hệ như report–rating và tổng tiền. Server validator không tự truy vấn SQL hay MinIO để chứng minh reference tồn tại. Cơ chế validation được MongoDB mô tả tại [Schema Validation](https://www.mongodb.com/docs/manual/core/schema-validation/).

<a id="s-3-3"></a>
### 3.3. MinIO và quan hệ media

MinIO giữ nội dung byte, PostgreSQL giữ membership/URL và thông tin ảnh, Mongo giữ reference/annotation, Neo4j giữ projection tìm kiếm. Theo [storage.py](../../backend/app/services/storage.py), key bắt đầu `videos/` ánh xạ product-videos; key bắt đầu `products/` ánh xạ product-images; đường avatar `users/` ánh xạ user-avatars. Hợp đồng video dùng `/media/videos/products/{product_id hoặc seed}/{file}.mp4`; đường `products/...mp4` không phải đường media hợp lệ của hàm này. Cấu hình attachments tồn tại nhưng không được suy ra rằng mọi luồng attachment đã upload vào một bucket riêng qua hàm định tuyến này.

| Lớp | Ví dụ biểu diễn | Vai trò |
|---|---|---|
| SQL product_image | image_id, product_id, image_url, content_type, size_bytes | Membership và metadata quan hệ. |
| Mongo images[] | bucket, key, image_id, size, is_primary, display_order | Reference document đến object. |
| Mongo image_metadata[] | image_id, caption, description | Nội dung do người dùng quản lý. |
| MinIO | bucket + key + byte nội dung | Object thực. |
| Neo4j Image | key, image_id, search_text/search_text_folded | Tìm từ và nối về sản phẩm. |

Gateway `/media` phục vụ object private qua backend, hỗ trợ metadata HTTP và byte range cho video. Bucket private không đồng nghĩa đã có mã hóa đầu cuối hoặc versioning; cần cấu hình/bằng chứng riêng để kết luận các tính năng đó.

Cleanup không được xóa object chỉ vì một bảng local không còn URL. Cần kiểm reference tại core/site, Mongo và retained shadow, đồng thời retry khi một nguồn không truy cập được. Bản shadow của bucket có thể khiến object được giữ lâu hơn, là đánh đổi ưu tiên tránh mất dữ liệu. MinIO trong topology hiện tại nằm ở A; chuyển bucket SQL A→B không tự chuyển byte object sang một MinIO trên B. Nguồn: [maintenance](../../backend/app/buckets/maintenance.py), [init MinIO](../../deploy/data/minio/init.sh).

<a id="s-3-4"></a>
### 3.4. Neo4j: mô hình graph và phạm vi sử dụng

Graph gồm các label nghiệp vụ `User`, `Product`, `Category`, `Image`, `Order`, `OrderItem`, `Review`. Các đường quan hệ chính:

```mermaid
flowchart LR
  U[User] -->|SELLS| P[Product]
  P -->|IN_CATEGORY| C[Category]
  P -->|HAS_IMAGE| I[Image]
  U -->|PLACED| O[Order]
  O -->|HAS_ITEM| L[OrderItem]
  L -->|OF_PRODUCT| P
  U -->|WROTE| R[Review]
  R -->|REVIEWS| P
```

Node được định danh bằng chuỗi `{dataset}:g{generation}:{kind}:{id}`. Ví dụ `demo-v3-polyglot:g1:product:100001` chỉ là minh họa, cần lấy key thật từ dữ liệu khi demo. Key là chuỗi ghép, không phải SHA-256. Generation hỗ trợ dựng graph phục hồi riêng và tránh trộn dữ liệu cũ vào truy vấn mới.

Hai chức năng hiện có: (1) full-text tìm caption/description đã chiếu lên Image, trả image/product ID; (2) tìm sản phẩm cùng danh mục, khác seller và xếp theo tín hiệu đồng mua từ đơn đã giao. Đây là tìm văn bản và duyệt quan hệ, không phải vector similarity hoặc nhận dạng pixel. Độ nhất quán graph là eventual; API phải lọc lại trạng thái hiển thị/membership từ nguồn. Nguồn: [Neo4j service](../../backend/app/services/neo4j.py), [projection](../../backend/app/buckets/projection.py), [schema graph](../../database/neo4j/001_schema.cypher).

<a id="s-4"></a>
## 4. Kiến trúc phân tán và chiến lược phân phối dữ liệu

<a id="s-4-1"></a>
### 4.1. Phân biệt các cơ chế tổ chức và sao chép dữ liệu

| Cơ chế | Đơn vị thay đổi | Hiện thực trong dự án | Không được đồng nhất với |
|---|---|---|---|
| Phân mảnh ngang | Tập hàng | Product theo seller/bucket trên các site; image/reservation là mảnh dẫn xuất. | Chia cột hoặc nhân bản toàn bộ bảng. |
| Phân mảnh dọc | Nhóm cột, giữ khóa tái dựng | user_core/profile/secret/wallet. | Tự động phân phối bốn bảng sang bốn máy. |
| Partition | Phần vật lý của một bảng logic | Order HASH, log RANGE trong PostgreSQL. | Bốn máy/owner site hay Hash Index. |
| Replication | Sao chép thay đổi | PG WAL standby và Mongo replica set trong legacy resilience. | Backup độc lập hoặc sharding Mongo. |
| Bucket routing | Ánh xạ nhóm hàng đến owner | 256 bucket, directory, mapping, lease/epoch. | Hàm băm index tìm bản ghi. |
| Backup/restore | Archive/bản phục hồi ở mốc dữ liệu | Dump, BSON, byte object, clone và rebuild graph. | Move owner hoặc tự động failover. |

PostgreSQL partition có thể giúp pruning khi điều kiện truy vấn xác định được partition; không bảo đảm mọi truy vấn sẽ nhanh hơn. Với bảng nhỏ, quét tuần tự có thể hợp lý. Tham khảo [PostgreSQL Table Partitioning](https://www.postgresql.org/docs/16/ddl-partitioning.html).

<a id="s-4-2"></a>
### 4.2. Phân mảnh ngang và tái dựng dữ liệu

Ở FDW v1, [hợp đồng site](../../backend/app/services/fragment_router.py) và [DDL site](../../database/distributed/01_site_schema.sql) tổ chức product theo vị trí seller; ảnh theo product. Reference như category/user identity được nạp phục vụ truy vấn/constraint local. Global view kết hợp mảnh qua postgres_fdw. Đây là dòng triển khai khác bucket v2; không dùng DSN/port v1 để nghiệm thu topology polyglot.

Trong bucket v2, đặt `P_s` là tập product có bucket đang thuộc site s. Tập sản phẩm có hiệu lực được tái dựng từ hợp các owner fragment:

```text
P_active = UNION ALL(P_s với bucket/lease/epoch khớp owner hiện hành)
```

Ba điều kiện cần kiểm: đầy đủ so với directory/manifest nguồn; không trùng owner đối với cùng product_id; giữ đủ image/reservation/stock operation phụ thuộc. Sau move, nguồn có thể còn shadow vật lý, nên tính rời nhau áp dụng cho owner view đang phục vụ, không phải yêu cầu mọi bảng vật lý tuyệt đối không trùng ID.

`bucket_reporting.product` tại core kết hợp các view owner qua FDW, kiểm identity và lease trước khi chấp nhận tính đầy đủ. Site mất kết nối hoặc mapping đang chuyển phải báo lỗi thay vì trả kết quả thiếu như thể đầy đủ. FDW là đường đọc báo cáo, không phải giao thức commit giao dịch toàn hệ. Nguồn: [bucket_fdw](../../backend/scripts/bucket_fdw.py).

<a id="s-4-3"></a>
### 4.3. Phân mảnh dọc người dùng và tính không mất mát

[Migration 003](../../database/04_migrations/003_vertical_split.sql) đổi user thành user_core và tạo profile/secret/wallet. Các bảng con có PK/FK user_id và ON DELETE CASCADE. View `users_full` INNER JOIN theo user_id để tái dựng 20 cột gốc; migration kiểm hai chiều `EXCEPT ALL` trước/sau trong transaction.

| Mảnh | Nhóm thuộc tính | Mục đích |
|---|---|---|
| user_core | Danh tính, trạng thái, thời điểm, trust | Truy cập thường dùng và FK. |
| user_profile | Họ tên, điện thoại, địa chỉ, avatar | Hồ sơ và PII. |
| user_secret | Password hash, random key, token/expiry | Giới hạn truy cập dữ liệu xác thực. |
| user_wallet | Balance | Truy cập ví theo giao dịch. |

Lợi ích là không phải đọc secret/wallet cho mọi truy vấn hồ sơ, đồng thời có cơ sở phân quyền riêng. Đánh đổi là join và phối hợp ghi nhiều bảng. View là đường đọc, không có INSTEAD OF trigger ghi. FK từ con đến cha không ép mọi cha có đủ con; cần kiểm dòng thiếu bằng LEFT JOIN và giữ transaction khi tạo user. Đây là phân mảnh dọc trong cùng database, chưa phải bằng chứng bốn mảnh chạy trên bốn host.

<a id="s-4-4"></a>
### 4.4. Hợp đồng 256 bucket và định tuyến người bán

[bucket-v2.json](../../database/distributed/contracts/bucket-v2.json) chốt số bucket, owner key, thuật toán, dữ liệu dẫn xuất và chính sách ID. [allocation.py](../../backend/app/services/allocation.py) tính:

```text
input     = ASCII("oldshop:seller:v1:" + str(global_seller_id))
digest    = SHA256(input)
value     = unsigned_big_endian_uint64(digest[0:8])
bucket_id = value % 256
```

Các test vector được lưu trong [runtime evidence](../evidence/bucket_site_neo4j/runtime.json): seller 3→197, 8→94, 12→2, 101→37, 202→75. Đây là vector kiểm thuật toán, không biểu thị seller hiện đang ở site nào. Site được xác định qua bảng mapping; thêm site không làm thay đổi công thức bucket cho seller.

Mọi sản phẩm của cùng seller nằm trong cùng bucket. Cách này tạo tính cục bộ cho thao tác seller và dữ liệu phụ thuộc, nhưng seller lớn có thể tạo hot bucket. SHA-256 không bảo đảm lượng sản phẩm hoặc lưu lượng bằng nhau giữa site. Có 256 bucket cũng không có nghĩa mỗi site giữ đúng 1/3 dữ liệu.

ID product/image được core cấp theo khoảng integer, không phải hash. Route product: product_id → catalogue_directory → bucket_id → bucket_assignment/site_registry → owner DSN. Route seller có thể tính bucket trực tiếp rồi tra mapping. Core là điểm phụ thuộc của metadata định tuyến, chưa có bằng chứng core HA.

<a id="s-4-5"></a>
### 4.5. Lease, epoch và quy trình chuyển bucket

Trigger tại site kiểm `oldshop.ownership_epoch` so với `bucket_lease`; chỉ active lease khớp epoch mới được ghi. Product ID/seller/bucket không được thay tùy ý. Điều này chặn yêu cầu dùng route cũ sau khi owner đổi. Binding installation còn đối chiếu core UUID/dataset/contract để tránh nối nhầm database cùng tên.

Quy trình [move_bucket.py](../../backend/scripts/move_bucket.py):

1. Tạo plan từ owner/epoch hiện tại, ghi operation ID.
2. Chuyển mapping sang moving và đóng băng lease nguồn; dữ liệu đích ở staging.
3. Copy product, image, reservation và stock operation cần thiết.
4. Đọc lại nguồn/đích, so sánh dữ liệu chuẩn hóa và checksum.
5. Cập nhật owner/epoch/mapping tại core trong khi state còn moving.
6. Kích hoạt lease đích ở epoch mới, rồi chốt mapping active và operation complete; yêu cầu dùng mapping đang moving còn bị từ chối.
7. Giữ nguồn frozen như shadow; reconcile projection và kiểm lại invariant.

Nếu bước kiểm thất bại, không tự chuyển owner; công cụ có resume cho operation đã gián đoạn. Shadow không được FDW đếm như owner. Hướng dẫn demo sử dụng cửa sổ dừng writer, vì vậy không kết luận live migration không gián đoạn hoặc move an toàn dưới tải đồng thời chỉ từ quy trình này.

[Runtime evidence](../evidence/bucket_site_neo4j/runtime.json) ghi mười move hoàn tất A↔C cho bucket 51 với epoch tăng. Kết quả này không được đổi nhãn thành mười move A↔B qua VM: topology và đích thử khác nhau.

<a id="s-4-6"></a>
### 4.6. Transaction, reservation và giới hạn nhất quán

Tồn kho ở owner site được giữ bằng reservation; core lưu commerce operation và kết quả. Operation UUID/request_hash giúp nhận diện retry cùng yêu cầu và từ chối tái sử dụng ID với nội dung khác. Các bước giữ/commit/release và recovery xử lý gián đoạn giữa core và owner. Nguồn: [commerce](../../backend/app/buckets/commerce.py), [catalogue](../../backend/app/buckets/catalogue.py).

Đây là giao thức ứng dụng phối hợp nhiều transaction cục bộ, không phải PostgreSQL 2PC bao phủ Mongo/MinIO/Neo4j. Kết luận đúng là at-least-once delivery kết hợp idempotency/revision và phục hồi; không khẳng định global exactly-once. Projection có thể trễ, vì vậy API giao dịch quyết định từ nguồn SQL.

Nếu Neo4j lỗi, các tính năng graph có thể không dùng được trong khi luồng Mongo còn tiếp tục. Nếu owner site lỗi, thao tác cần dữ liệu site đó không được giả vờ thành công. Readiness và capability tách phạm vi; heartbeat worker không chứng minh backlog bằng không hoặc mọi document đã đối soát đủ.

<a id="s-4-7"></a>
### 4.7. Máy A/B, phân phối mạng và miền lỗi

Overlay remote B đặt PostgreSQL B tại `192.168.56.101:57732`; core/A/C, Mongo, MinIO, Neo4j, app/worker ở A. Site-b local bị đưa vào profile riêng để tránh hai endpoint cùng được xem là B. Tài liệu vận hành ngày 28/11 ghi Site B đã chuyển sang VM, nhưng báo cáo không chạy lại kết nối để xác nhận trạng thái tức thời.

Host A và VM B là hai môi trường hệ điều hành/giao tiếp mạng, dùng để demo DSN remote và độc lập tiến trình. Nếu cùng laptop/ổ đĩa thì lỗi phần cứng có thể làm cả hai mất. Đây chưa là HA hai host vật lý, và B không tự là standby của A: B giữ fragment khác, không có toàn bộ dữ liệu A.

Mốc 727 product tại B trong tài liệu vận hành là số ở thời điểm tài liệu; các số 706/718 ở evidence cũ thuộc dataset/mốc khác. Không đưa các số này vào cùng bảng như một snapshot hiện thời. Nguồn: [vận hành A/B](../HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md), [overlay remote](../../deploy/docker-compose.polyglot.remote-b.yml).

<a id="s-4-8"></a>
### 4.8. Backup từ A sang B và phục hồi toàn hệ polyglot

**Ba hoạt động cần phân biệt:**

| Hoạt động | Đầu ra | Có đổi owner đang phục vụ không? |
|---|---|---|
| Move bucket A→B | Dữ liệu owner ở B, mapping/epoch mới; A có thể giữ shadow. | Có, theo giao thức move. |
| Backup/restore A→B | Archive của A và database clone mới trên PostgreSQL B. | Không; clone giữ identity A. |
| Full polyglot restore | SQL core/site, Mongo, media, cấu hình và graph generation phục hồi. | Chỉ khi có quy trình cutover riêng; rehearsal không tự đổi traffic. |

Hướng dẫn [demo backup A/B](../HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md) có dump custom bằng client PostgreSQL 16, phục hồi A vào database mới trên B, và chiều ngược lại. SCP là phương án chép archive để chứng minh tệp nằm ở B; pg_restore kết nối TCP cũng truyền dữ liệu sang server B dù archive vẫn lưu trên A.

Clone A trên B giữ `bucket_installation` của nguồn A. Không sửa thủ công identity để đăng ký nó như owner B. Đối soát cần count, PK, nội dung, image/reservation/stock operation và constraint, không chỉ `count(product)`.

| Phạm vi | Công cụ/đầu ra hiện có | Mức kết luận |
|---|---|---|
| PostgreSQL production legacy | backup-db.sh: dump một DB + media volume local; restore-db.sh thay DB hiện tại. | Không phải full backup bucket polyglot; không dùng script ghi đè để demo clone. |
| Backup A→B | Runbook dump/restore TCP/SCP, clone database tên mới. | HT; chưa tìm thấy artifact chuyên biệt chứng minh toàn quy trình A→B đã nghiệm thu. |
| SQL core + active sites | bucket_backup_check dump/restore DB mới, so count/hash. | Có BC lab trong validation 27/11. |
| MongoDB | BSON của collection, validator/options/index phục hồi sang DB mới. | Có BC lab; không chỉ sao JSON hiển thị. |
| MinIO | Byte/checksum, bucket/key; restore endpoint riêng. | Có BC lab với separate_minio=true, 34 object. |
| Neo4j | Rebuild generation mới từ các nguồn clone; kiểm invariant và HTTP. | Có BC lab; không phải tuyên bố archive graph độc lập bao gồm mọi thay đổi ngoài projection. |

Nguồn [bucket_backup_check](../../backend/scripts/bucket_backup_check.py) tạo clone SQL trên các server đã cấu hình và Mongo DB clone; không tự chứng minh mọi database clone đã nằm trên máy B. `--restore-endpoint` khác nguồn chứng minh store media riêng; nếu bỏ tham số, kiểm prefix trong store cũ có phạm vi hẹp hơn. [bucket_restore_verify](../../backend/scripts/bucket_restore_verify.py) chuyển DSN clone, sửa FDW clone, dựng graph generation riêng và kiểm HTTP.

Điều kiện sao lưu nhiều kho là dừng/điều phối mọi writer trong cửa sổ bảo trì, chờ reconcile phù hợp và ghi mốc dữ liệu. Không có snapshot ACID toàn hệ chỉ vì từng pg_dump nhất quán cục bộ. Sao tệp đúng SHA-256 chứng minh tệp không đổi trên đường truyền, chưa chứng minh có thể restore.

Validation ngày 27/11 ghi restore PASS, SQL scopes A/B/C/core, Mongo phục hồi, MinIO riêng 34 object, graph generation 124129073, HTTP đích phục hồi hoạt động, thời gian 138,158 giây. Đó là thời gian của phép thử local đã lưu, chưa là RTO cam kết và chưa chứng minh disaster recovery qua hai host vật lý. RPO/RTO cần mốc ghi cuối, thời điểm sự cố, hoàn tất restore và nghiệm thu chức năng.

<a id="s-5"></a>
## 5. Quy trình ETL và luồng xử lý dữ liệu

<a id="s-5-1"></a>
### 5.1. Mục đích và các pipeline

ETL tạo bản đọc đã chuẩn hóa từ SQL, bảo tồn field do Mongo sở hữu, đưa media vào storage abstraction và tạo aggregate. Phiên bản bucket mở rộng source access để đọc đúng owner, đồng thời phân phối sự kiện đến Mongo và graph độc lập.

| Pipeline | Nguồn → đích | Giá trị nghiệp vụ |
|---|---|---|
| Product projection | Owner SQL + image refs → product_details | Mô tả, điều kiện, dimensions, reference ảnh và provenance. |
| Core document projection | SQL order/review/log/feedback → các document tương ứng | Snapshot, nhật ký, dữ liệu đọc. |
| Metadata graph | Mongo annotations → Neo4j Image | Search text có dấu/bỏ dấu và revision. |
| Catalogue graph | SQL product/user/category/image → graph | Duyệt quan hệ, membership và visibility. |
| Order/review graph | Core và directory → graph | Đường mua hàng, review, tín hiệu đồng mua. |
| Aggregate | SQL nghiệp vụ → report_daily_sales | Báo cáo bán hàng theo ngày/seller/category. |
| Media copy/cleanup | File/reference → MinIO hoặc backend lưu trữ | Bảo toàn byte, thu gom khi đủ điều kiện. |

Nguồn: [etl pipelines](../../backend/etl/pipelines/), [bucket documents](../../backend/app/buckets/documents.py), [projection bucket](../../backend/app/buckets/projection.py).

<a id="s-5-2"></a>
### 5.2. Trigger, transform, upsert và bảo đảm xử lý

```mermaid
sequenceDiagram
  participant W as API / SQL writer
  participant S as SQL nguồn
  participant C as Worker
  participant M as MongoDB
  participant G as Neo4j
  W->>S: Ghi nghiệp vụ và event trong transaction cục bộ
  C->>S: Lấy event pending / boundary
  C->>M: Transform + partial upsert
  M-->>C: Thành công
  C->>S: ACK target Mongo
  C->>G: MERGE node/edge và kiểm revision
  G-->>C: Thành công
  C->>S: ACK target graph
  Note over C,G: Target lỗi được retry riêng; không tạo global transaction
```

Legacy dùng `etl_outbox`; bucket bổ sung `app_event` và `app_delivery(event_id,target)`. Dữ liệu/sự kiện được ghi trong cùng transaction SQL cục bộ. Consumer đọc lại nguồn để tạo bản mới nhất, thay vì tin rằng mọi payload sự kiện là snapshot hoàn chỉnh.

Transform kiểm tiền VND, tổng line/tổng đơn, timezone và provenance; dimensions được chuẩn hóa hoặc giữ dimensions_raw. Review rating=0 được ánh xạ report. Contact/violation nhạy cảm có nội dung giữ tại PostgreSQL, projection dùng thông điệp rút gọn; không coi ETL là sao chép toàn bộ PII.

Load dùng `$set` cho field SQL-owned và `$setOnInsert` cho mặc định Mongo-owned; không `replace_one` toàn document. Với product, attributes/tags/image_metadata/revisions được bảo tồn. Với review, status/moderation/evidence được giữ. Hard delete có thể được biểu diễn bằng `deleted=true` để giữ metadata; log hết retention có xử lý riêng.

Consumer bucket gom event theo entity và chốt boundary; ACK chỉ event đã được bao phủ. Event mới hơn còn pending. Mongo annotation dùng cập nhật có điều kiện theo metadata_revision trước khi xóa graph_pending_revision, tránh ACK nhầm bản mới. Graph catalogue_revision và metadata_revision là hai trục độc lập.

Nếu đích ghi thành công nhưng ACK thất bại, event có thể lặp. Upsert/MERGE, operation key và kiểm revision làm retry an toàn trong phạm vi đã thiết kế. Không có bảo đảm global exactly-once; test phải kiểm mất/trùng/ghi đè và các điểm gián đoạn.

<a id="s-5-3"></a>
### 5.3. Tệp triển khai, lịch chạy và tham số

| Luồng | Entry point/tham số | Chu kỳ và lưu ý |
|---|---|---|
| Legacy ETL | python -m etl.run full/incremental/reconcile/worker/status/retry-dead | Worker mặc định poll 60 giây, batch 100; max attempts 5, backoff cơ sở 15 giây, cap 900 giây theo code legacy. |
| Bucket projection | python -m scripts.graph worker | Vòng lặp sleep 5 giây theo entry point; không suy ra độ trễ hội tụ luôn 5 giây. |
| Bucket event retry | app_delivery, core document outbox | Nhánh bucket dùng delay 15 giây và chuyển dead ở lần lỗi thứ năm; khác backoff legacy. |
| Init/reconcile | scripts.graph init/backfill/reconcile/rebuild | Thao tác quản trị; rebuild cần generation riêng. |
| Kiểm tình trạng | scripts.graph status/health | Có backlog/heartbeat; không thay kiểm dữ liệu. |
| Legacy deep-check | etl.run worker | Sau initialization, reconcile theo mốc ngày UTC được lưu; không phải cron độc lập đã được xác nhận cài trên host. |

Phải phân biệt `etl-worker` legacy với `worker` polyglot. Không chạy hai consumer quản trị/chạy reconcile tùy tiện cùng lúc trên target đang ghi. Advisory lock và event boundary hỗ trợ điều phối nhưng không thay kế hoạch bảo trì. Nguồn: [ETL run](../../backend/etl/run.py), [graph CLI](../../backend/scripts/graph.py), [config](../../backend/app/core/config.py).

<a id="s-5-4"></a>
### 5.4. Kết quả ETL đã lưu

| Nguồn evidence | Nội dung được ghi nhận | Giới hạn |
|---|---|---|
| day5_rollout.json, day5_worker_latency.json | Rollout/độ trễ worker legacy. | Chỉ áp môi trường/lượt chạy trong tệp, không thay số đo polyglot. |
| bucket_site_neo4j/delivery.json | Delivery Mongo/graph theo target. | Snapshot backlog không chứng minh mọi thời điểm đều bằng không. |
| bucket_site_neo4j/runtime.json | Product/graph counts, seed/moves và HTTP samples. | Demo-v2 kèm test fixture; không phải demo-v3 cùng mốc. |
| polyglot/validation.json | 26 integration pass, smoke qua frontend proxy, graph_search, cleanup; probe graph lỗi nhưng Mongo delivery tiếp tục. | Báo cáo tổng hợp lab 27/11; cần log chi tiết cho từng ca nếu muốn tái lập kiểm toán. |

Trong `runtime.json`, verification ghi 1.053 product, 2.000 image, 1.053 graph product; graph_counts có 2.003 Image. Số liệu có fixture/tombstone và phạm vi đếm khác nhau nên không tự kết luận mất hoặc dư dữ liệu chỉ từ count toàn label. Phải so namespace, visibility, deleted và membership tại cùng mốc.

<a id="s-6"></a>
## 6. Thiết kế indexing và kiểm chứng hiệu quả

<a id="s-6-1"></a>
### 6.1. Kiểm kê và các phiên bản

| Nguồn | Revision | PG root | B-tree | GIN | Application | Constraint | Mongo khai báo |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Snapshot index-v1 | index-v1 | 98 | 95 | 3 | 61 | 37 | 19 |
| Catalog hiện tại | index-v2-fragmentation | 99 | 96 | 3 | 62 | 37 | 19 |
| Extension bucket-polyglot-v1 | bucket-polyglot-v1 | 4 | 4 | 0 | 4 | 0 | 1 |

`catalog.json` hiện là `index-v2-fragmentation`: 99 PostgreSQL root definition, gồm 62 application và 37 constraint, 96 B-tree và 3 GIN. `index-v1` có 98 root definition; không dùng số 98 làm kiểm kê hiện tại. Index con của partition là vật lý triển khai, không cộng lẫn với root definition trong thống kê thiết kế.

`bucket.json` bổ sung bốn B-tree và một Mongo index. Verifier core dùng nền + ba extension phù hợp, site dùng 15 nền thuộc product/product_image + ba extension phù hợp; đây là tập kiểm mong đợi theo scope của script, không phải tuyên bố mọi DB vật lý chỉ có chừng đó index. Index ngoài catalog, constraint của extension và partition con vẫn có thể tồn tại. Nguồn: [bucket_indexes](../../backend/scripts/bucket_indexes.py).

Không có khai báo PostgreSQL USING HASH hoặc Mongo direction hashed trong các catalog hiện tại. Hash có ba vai trò cần tách: digest release cấu hình; băm seller để phân bucket; checksum đối soát/archive. Query shape hash Mongo là metadata của engine, không là thuật toán index do ứng dụng lựa chọn.

<a id="s-6-2"></a>
### 6.2. Cơ sở lựa chọn index PostgreSQL

B-tree giữ thứ tự khóa và hỗ trợ equality/range; compound index phục vụ điều kiện và thứ tự theo các cột dẫn đầu. GIN là chỉ mục đảo cho thành phần như token/trigram. Hash Index PostgreSQL chỉ phục vụ equality đơn giản, nên không thay thế nhu cầu khoảng giá, ngày và sort của workload. Cơ sở thuật toán: [PostgreSQL Index Types](https://www.postgresql.org/docs/16/indexes-types.html).

| Tên | Bảng | Key | Loại | Thứ tự | Predicate | Chiến lược |
| --- | --- | --- | --- | --- | --- | --- |
| `idx_etl_outbox_pending` | `etl_outbox` | `available_at`, `event_id` | BTREE | available_at ASC NULLS LAST; event_id ASC NULLS LAST | `status IN ["pending", "dead"]` | Chọn event đến hạn theo available_at/event_id. |
| `order_day4_new_buyer_id_order_date_idx` | `order` | `buyer_id`, `order_date` | BTREE | buyer_id ASC NULLS LAST; order_date DESC NULLS FIRST | `is_deleted = false` | Lịch sử theo buyer và thời điểm; qua HASH parent. |
| `idx_product_catalogue` | `product` | `category_id`, `created_at` | BTREE | category_id ASC NULLS LAST; created_at DESC NULLS FIRST | `(status = 1 AND is_deleted = false)` | Danh mục cố định rồi ngày mới nhất cho sản phẩm visible. |
| `idx_product_description_trgm` | `product` | `description gin_trgm_ops` | GIN | Không ASC/DESC | `(status = 1 AND is_deleted = false)` | LIKE/ILIKE có trigram trên description với predicate visible. |
| `idx_product_price` | `product` | `price` | BTREE | price ASC NULLS LAST | `is_deleted = false` | Khoảng giá/thứ tự giá trên sản phẩm chưa xóa. |
| `idx_product_title` | `product` | `to_tsvector('english', title)` | GIN | Không ASC/DESC | `is_deleted = false` | Full-text SQL theo biểu thức tsvector english tương thích. |
| `idx_product_title_trgm` | `product` | `title gin_trgm_ops` | GIN | Không ASC/DESC | `(status = 1 AND is_deleted = false)` | LIKE/ILIKE có trigram trên title với predicate visible. |
| `product_pkey` | `product` | `product_id` | BTREE | product_id ASC NULLS LAST | `Không` | Tra cứu ID, uniqueness; có thể làm điểm truy cập detail/update. |
| `idx_product_visible_seller_date_id` | `product` | `seller_id`, `created_at`, `product_id` | BTREE | seller_id ASC NULLS LAST; created_at DESC NULLS FIRST; product_id ASC NULLS LAST | `(status = 1 AND is_deleted = false)` | Seller cố định, mới nhất và tie-break ID; đã release008. |
| `app_delivery_pending` | `app_delivery` | `target`, `available_at`, `event_id` | BTREE | target ASC NULLS LAST; available_at ASC NULLS LAST; event_id ASC NULLS LAST | `status = "pending"` | Target + thời điểm đến hạn + event cho queue pending. |
| `app_event_entity_boundary` | `app_event` | `entity`, `entity_id`, `event_id` | BTREE | entity ASC NULLS LAST; entity_id ASC NULLS LAST; event_id ASC NULLS LAST | `Không` | Gom/chốt boundary sự kiện theo entity và ID. |
| `catalogue_directory_seller` | `catalogue_directory` | `seller_id`, `product_id` | BTREE | seller_id ASC NULLS LAST; product_id ASC NULLS LAST | `Không` | Tra directory theo seller rồi product_id. |
| `product_bucket_date` | `product` | `bucket_id`, `created_at`, `product_id` | BTREE | bucket_id ASC NULLS LAST; created_at DESC NULLS FIRST; product_id ASC NULLS LAST | `is_deleted = false` | Lọc bucket tại owner, mới nhất và product_id phân định. |

`ASC/DESC` là hướng của từng cột trong compound index, không phải sắp xếp mọi cột độc lập. Khi category_id hoặc seller_id được cố định, các cột tiếp theo hỗ trợ thứ tự trong nhóm đó. Partial index chỉ có thể được dùng nếu planner chứng minh điều kiện truy vấn phù hợp predicate. Index `product_bucket_date` có created_at/product_id trong từng bucket; truy vấn nhiều bucket có thể vẫn cần sort/merge toàn cục.

Ba GIN nền gồm title tsvector, title trigram và description trigram. Tsvector cần biểu thức/operator tương thích; không tự phục vụ mọi ILIKE. API catalogue có tìm `%term%`, nên GIN trigram là loại liên quan hơn cho đường đó, nhưng vẫn phải đọc plan thực. GIN không trả kết quả theo thứ tự giá/ngày.

Các tên `order_day4_new_*` là tên index được giữ qua migration/rename, dù bảng hiện tên `order`. Không đổi tên chúng trong báo cáo thành tên suy đoán từ một migration cũ. Tra cứu product_id dùng unique B-tree sẵn có; thêm Hash Index cho cùng mục đích cần đo lợi ích và chi phí ghi.

Index tăng chi phí INSERT/UPDATE/DELETE, WAL, dung lượng, vacuum và migration. Không thêm mọi cột filter vào index một cách cơ học. Cột ít phân biệt như boolean thường cần partial/compound theo workload, hoặc planner có thể chọn seq scan hợp lý.

<a id="s-6-3"></a>
### 6.3. MongoDB: đủ 19 index nền và phần bổ sung bucket

| STT | Collection | Tên index | Key/hướng | Loại | Options | Chiến lược |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `product_details` | `product_id_1` | `product_id: 1` | Có thứ tự/compound | `{"unique": true}` | Định danh sản phẩm duy nhất. |
| 2 | `product_details` | `category_id_1_attributes.brand_1` | `category_id: 1, attributes.brand: 1` | Có thứ tự/compound | Mặc định | Category dẫn đầu, brand kế tiếp; không mặc định tối ưu brand-only. |
| 3 | `product_details` | `idx_product_attributes` | `attributes.$**: 1` | Wildcard có thứ tự | Mặc định | Wildcard thuộc tính động; cần explain từng query. |
| 4 | `product_details` | `idx_live_product_image_key` | `images.key: 1` | Có thứ tự/compound | `{"partialFilterExpression": {"deleted": false}}` | Reference ảnh chưa xóa, hỗ trợ kiểm object còn được dùng. |
| 5 | `product_details` | `description_text_tags_text` | `description: text, tags: text` | Text | Mặc định | Tìm văn bản description/tags bằng text operator. |
| 6 | `reviews` | `review_id_1` | `review_id: 1` | Có thứ tự/compound | `{"unique": true}` | Định danh review/report duy nhất. |
| 7 | `reviews` | `product_id_1_created_at_-1` | `product_id: 1, created_at: -1` | Có thứ tự/compound | Mặc định | Danh sách review theo sản phẩm và ngày giảm. |
| 8 | `reviews` | `type_1_status_1` | `type: 1, status: 1` | Có thứ tự/compound | `{"partialFilterExpression": {"type": "report", "status": "pending"}}` | Hàng chờ report pending theo partial filter. |
| 9 | `order_snapshots` | `order_id_1` | `order_id: 1` | Có thứ tự/compound | `{"unique": true}` | Định danh snapshot đơn duy nhất. |
| 10 | `order_snapshots` | `buyer.id_1_order_date_-1` | `buyer.id: 1, order_date: -1` | Có thứ tự/compound | Mặc định | Lịch sử đơn của buyer mới nhất. |
| 11 | `order_snapshots` | `order_status_1_order_date_-1` | `order_status: 1, order_date: -1` | Có thứ tự/compound | Mặc định | Đơn theo trạng thái rồi ngày. |
| 12 | `system_logs` | `log_id_1_created_at_1` | `log_id: 1, created_at: 1` | Có thứ tự/compound | `{"unique": true}` | Khóa nguồn log ghép theo ID và thời gian. |
| 13 | `system_logs` | `created_at_1` | `created_at: 1` | Có thứ tự/compound | `{"expireAfterSeconds": 7776000}` | TTL 90 ngày trên BSON Date; xóa nền. |
| 14 | `system_logs` | `action_1_actor_id_1_created_at_-1` | `action: 1, actor_id: 1, created_at: -1` | Có thứ tự/compound | Mặc định | Tra audit theo action/actor và thời điểm. |
| 15 | `violation_logs` | `log_id_1` | `log_id: 1` | Có thứ tự/compound | `{"unique": true}` | Định danh violation log duy nhất. |
| 16 | `violation_logs` | `target_user_id_1_created_at_-1` | `target_user_id: 1, created_at: -1` | Có thứ tự/compound | Mặc định | Lịch sử vi phạm của target user. |
| 17 | `contact_messages` | `feedback_id_1` | `feedback_id: 1` | Có thứ tự/compound | `{"unique": true}` | Định danh feedback duy nhất. |
| 18 | `contact_messages` | `status_1_created_at_-1` | `status: 1, created_at: -1` | Có thứ tự/compound | Mặc định | Danh sách liên hệ theo status/ngày. |
| 19 | `etl_errors` | `resolved_1_last_at_1` | `resolved: 1, last_at: 1` | Có thứ tự/compound | Mặc định | Theo dõi lỗi ETL chưa xử lý và thời gian cuối. |

Đây là 19 index ứng dụng/ETL khai báo trong catalog nền, không bao gồm index `_id_` mặc định của mỗi collection. Bucket thêm `graph_metadata_pending` trên `product_details.graph_pending_revision` tăng tập quản lý Mongo lên 20 khai báo khi ghép hai catalog, vẫn chưa là số index vật lý toàn DB.

Các hướng `1/-1` biểu diễn tăng/giảm; `text` là chỉ mục văn bản. Wildcard `attributes.$**` hỗ trợ thuộc tính động, không bảo đảm mọi query kết hợp filter/sort đều được tối ưu. Text compound description/tags là một index, không đếm thành hai. TTL `7776000` giây tương ứng 90 ngày, áp dụng trường ngày giờ; việc xóa là tác vụ nền nên không cam kết xóa đúng từng giây.

Các field array như images.key có thể tạo multikey index. Unique ID bảo vệ định danh logic ngoài `_id`; index partial ảnh đang sống giúp kiểm reference cho cleanup. `graph_metadata_pending` hỗ trợ consumer tìm metadata cần chiếu; phải đọc explain vì điều kiện `$ne:null` và độ chọn lọc có thể khiến planner chọn cách khác.

<a id="s-6-4"></a>
### 6.4. JSON cấu hình, snapshot và cơ chế áp dụng

Luồng quản trị index:

```text
Workload + query plan
  -> JSON catalog đã validate
  -> snapshot bất biến + revision + SHA-256 chuẩn hóa
  -> migration/release binding
  -> plan / apply theo engine và scope
  -> verify catalog thực tế
  -> đo lại truy vấn và chi phí ghi
```

[index_config.py](../../backend/app/services/index_config.py) kiểm kiểu/tên/method/key/options và tính digest từ payload model chuẩn hóa với key order cố định. Vì vậy `sha256sum file.json` trên raw bytes có thể khác digest catalog sau validate/default. Đây là mã băm kiểm nội dung cấu hình, không phải hàm tìm bản ghi.

[releases.json](../../database/indexing/releases.json) gắn index-v1 với migration007 và index-v2-fragmentation với008. [index_releases.py](../../backend/app/services/index_releases.py) kiểm checksum migration, snapshot và header; không sửa lịch sử đã áp để hợp thức hóa catalog mới. Extension bucket có snapshot bucket-polyglot-v1 và SQL binding ở [015_index_release.sql](../../database/distributed/bucket/015_index_release.sql).

PostgreSQL compiler chỉ tạo index ứng dụng; index constraint được inventory và đối chiếu. Mongo apply dùng create_index khi phù hợp, từ chối conflict cần xem xét; không tự drop/rebuild chỉ vì JSON bỏ một khai báo. Verify index vật lý và digest release là hai lớp kiểm bổ sung cho nhau.

<a id="s-6-5"></a>
### 6.5. Benchmark hiện có và bảng đối chiếu trước/sau

<a id="s-6-5-1"></a>
#### 6.5.1. Điều kiện đo và thiếu mốc trước

Có ba nhóm dữ liệu khác nhau: benchmark hiện trạng legacy 05/11; lần đo legacy 11/11; thí nghiệm candidate index trên dataset tổng hợp riêng. Không lấy thời gian nhóm thứ nhất làm before rồi nhóm thứ hai làm after, vì không có thiết kế đối chứng tương ứng.

| Query legacy | Median ms 05/11 (5 mẫu) | Median ms 11/11 (30 mẫu) | Rows mỗi lần 11/11 |
| --- | --- | --- | --- |
| Catalogue | 0.3470 | 0.5510 | 100 |
| Catalogue theo category | 0.5990 | 0.8620 | 100 |
| Tìm nội dung | 5.1110 | 7.8150 | 45 |
| Lịch sử buyer | 0.1190 | 0.1580 | 20 |
| Đơn theo seller | 0.3830 | 0.5825 | 16 |
| Order PK/pruning | 0.0200 | 0.0395 | 1 |
| Ảnh sản phẩm | 0.0810 | 0.1285 | 2 |
| Chọn event ETL | 0.0700 | 0.0660 | 0 |

Lượt 11/11 có 30 mẫu và 1 warmup theo summary, PostgreSQL 1.001 product/2.001 image/31 order, Mongo 1.001 product_details/31 order_snapshots. Review/cart/log rỗng nên nhiều ca skipped. Đây là server execution time, không gồm toàn bộ HTTP và render frontend. Query không trả hàng hoặc Mongo 0 ms không chứng minh không có chi phí.

Nguồn: [manifest 05/11](../benchmark/manifest.json), [manifest 11/11](../benchmark/du-lieu-du-an-20261111_232057/manifest.json), [PG 11/11](../benchmark/du-lieu-du-an-20261111_232057/pg/summary.json), [Mongo 11/11](../benchmark/du-lieu-du-an-20261111_232057/mongo/summary.json).

Thí nghiệm candidate tại [fragmentation_indexing/results.json](../benchmark/fragmentation_indexing/results.json) dùng 30 mẫu, 3 warmup, concurrency1, warm cache, 20.000 hàng A/10.000 hàng B; kiểm từng candidate riêng. Đây mới là nhóm có trường before/after:

| Candidate | Read p95 trước ms | Read p95 sau ms | Write p95 trước ms | Write p95 sau ms | Index bytes | Trạng thái/giới hạn |
| --- | --- | --- | --- | --- | --- | --- |
| `idx_product_visible_category_date_id` | 1.079 | 0.944 | 84.318 | 78.818 | 827392 | Candidate; không tự áp dụng từ số đo này. |
| `idx_product_visible_seller_date_id` | 2.453 | 0.838 | 109.217 | 70.300 | 827392 | Đã có trong catalog/migration008 hiện tại; số đo thuộc thí nghiệm cũ. |
| `idx_product_visible_price_id` | 1.590 | 0.718 | 69.077 | 104.549 | 1269760 | Candidate; không tự áp dụng từ số đo này. |
| `idx_product_image_order` | 4.707 | 12.829 | 398.799 | 414.423 | 425984 | Candidate; không tự áp dụng từ số đo này. |
| Mongo candidate theo attributes.brand | 52.117 | 5.129 | Xem write_cost trong nguồn | Xem write_cost trong nguồn | Xem nguồn | Thí nghiệm 20.000 document; không phải chỉ số HTTP polyglot. |

Không phải candidate nào cũng tốt: candidate ảnh có p95 tăng trong thí nghiệm, nên không kết luận index luôn tăng tốc. Dữ liệu synthetic và write sample không gồm commit/fsync giới hạn khả năng suy rộng. Tệp benchmark cũ ghi seller candidate_only, nhưng catalog/migration008 hiện đã có seller index; trạng thái phát hành phải lấy nguồn mới, không giữ nguyên nhãn candidate cho index đã release.

<a id="s-6-5-2"></a>
#### 6.5.2. Đọc EXPLAIN PostgreSQL

Ví dụ kiểm trên site chứa sản phẩm, dùng bucket thật thay số minh họa:

```sql
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT product_id, created_at
FROM product
WHERE bucket_id = 37 AND NOT is_deleted
ORDER BY created_at DESC, product_id ASC
LIMIT 20;
```

Đọc theo thứ tự: node scan/index name; actual rows/loops; Index Cond và Filter; Rows Removed by Filter; Sort và phương pháp/bộ nhớ; Shared Hit/Read Blocks; Planning Time và Execution Time. `Index Scan` không tự chứng minh toàn truy vấn tối ưu; seq scan có thể hợp lý trên bảng nhỏ hoặc khi lấy nhiều hàng.

Đối với order PK, xác nhận partition pruning bằng nhánh thực sự chạy, không chỉ nhìn tên parent. Đối với FDW, xem Remote SQL/pushdown và chi phí kết nối; EXPLAIN local không cho biết toàn bộ index remote nếu không đo tại remote. Số query plan tại một mốc không thay p95 tải đồng thời.

<a id="s-6-5-3"></a>
#### 6.5.3. Đọc executionStats MongoDB

```javascript
const sample = db.product_details.findOne({deleted: false});
if (sample) {
  db.product_details.find({product_id: sample.product_id})
    .explain("executionStats");
}
```

Đọc `winningPlan` và stage IXSCAN/COLLSCAN hoặc biểu diễn engine tương ứng; `indexName`; `nReturned`; `totalKeysExamined`; `totalDocsExamined`; `executionTimeMillis`. Tỷ lệ docs examined/nReturned là chỉ dấu công việc, không phải một SLA chung. Covered query có thể giảm fetch nhưng không suy ra chỉ từ có index.

So cùng filter với `$natural` hoặc hint index có sẵn có thể minh họa scan khác nhau, không cần drop index. Hint bỏ qua một phần lựa chọn planner; explain không đại diện đầy đủ plan cache/HTTP. Cần lưu dataset/filter/sort/projection/limit và kết quả ngang nhau trước khi so thời gian. Script demo chỉ đọc: [mongodb_indexing.mongosh.js](../demo/mongodb_indexing.mongosh.js).

<a id="s-6-6"></a>
### 6.6. Index mới ở mức đề xuất

| Đề xuất còn cần đánh giá | Mục tiêu | Điều kiện xem xét |
|---|---|---|
| Compound category/date/id hoàn chỉnh | Catalogue có category và tie-break ID | Query thật, plan/sort hiện tại, selectivity và chi phí ghi; không đồng nhất với idx_product_catalogue hai cột. |
| Partial price/id cho sản phẩm visible | Filter giá + keyset pagination | Benchmark trên dữ liệu đại diện; predicate phải khớp API. |
| Image product/display_order/id | Thứ tự ảnh theo product | Kết quả candidate lịch sử không tốt; chưa có cơ sở áp dụng chỉ từ lý thuyết. |
| Mongo index bổ sung theo trường attributes phổ biến | Query thật còn quét nhiều hoặc sort | Phải chứng minh wildcard/compound hiện có chưa đủ, cân nhắc index size/write. |
| Graph property index mới | Điểm bắt đầu MATCH chưa có index phù hợp | PROFILE query thật; không thêm index cho mọi relationship chỉ để tăng số lượng. |

`idx_product_visible_seller_date_id` không nằm trong danh sách đề xuất chưa phát hành vì đã có trong catalog hiện tại. Mọi index mới cần revision/snapshot/migration mới và kiểm scope, không sửa release cũ để demo.

<a id="s-6-7"></a>
### 6.7. Index Neo4j và cách sử dụng bucket_product_key

| Tên index | Key | Loại | Cách sắp xếp | Mã băm | Chiến lược |
| --- | --- | --- | --- | --- | --- |
| `bucket_user_key` | `User.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | MERGE người bán/người mua; nối SELLS/PLACED/WROTE. |
| `bucket_product_key` | `Product.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | Exact lookup/MERGE sản phẩm, điểm bắt đầu traversal. |
| `bucket_image_key` | `Image.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | MERGE/cập nhật metadata đúng ảnh. |
| `bucket_category_key` | `Category.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | MERGE danh mục và nối IN_CATEGORY. |
| `bucket_order_key` | `Order.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | MERGE đơn, nối đường mua hàng. |
| `bucket_orderitem_key` | `OrderItem.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | MERGE line và nối OF_PRODUCT. |
| `bucket_review_key` | `Review.key` | RANGE backing UNIQUE | Không khai báo ASC/DESC | Không cấu hình hash tra cứu | MERGE review và nối REVIEWS. |
| `image_metadata_text` | `Image.search_text, Image.search_text_folded` | FULLTEXT / Lucene | Query ORDER BY score DESC, image_id ASC | Không cấu hình hash tra cứu | Tìm token từ caption/description, nối về Product. |

Bảy UNIQUE constraint nghiệp vụ tạo RANGE backing index cùng tên; full-text tạo rõ bằng CREATE FULLTEXT INDEX. Init còn có constraint/index cho `GraphSchemaMigration.key` và `GraphInstallation.key`, là metadata hạ tầng, không trộn với bảy thực thể nghiệp vụ. Unique constraint và backing index không được đếm thành hai index khác nhau. Cơ chế được Neo4j mô tả tại [constraints and backing indexes](https://neo4j.com/docs/cypher-manual/current/schema/constraints/create-constraints/#constraints-and-backing-indexes).

Đối với `bucket_product_key`, schema `(p:Product).key` được dùng cho MATCH/MERGE exact lookup. Index tìm node bắt đầu; việc đi tiếp theo HAS_IMAGE/IN_CATEGORY là traversal quan hệ. Không cấu hình ASC/DESC trong DDL này; thứ tự kết quả cần ORDER BY. Chuỗi key không hash; SHA-256 trong initialize chỉ kiểm checksum tệp migration graph.

Full-text `image_metadata_text` dùng analyzer standard-no-stop-words trên search_text/search_text_folded. Ứng dụng chuẩn hóa Unicode và tạo query token; trả score rồi ORDER BY score DESC, image_id ASC. Đây là thứ tự kết quả truy vấn, không phải một cột ASC của full-text index. Nguồn: [Neo4j service](../../backend/app/services/neo4j.py), [full-text documentation](https://neo4j.com/docs/cypher-manual/current/indexes/search-indexes/full-text-indexes/).

<a id="s-7"></a>
## 7. Đánh giá kết quả triển khai

<a id="s-7-1"></a>
### 7.1. Tổng hợp theo trạng thái bằng chứng

| Hạng mục | Trạng thái | Kết quả hiện có | Nguồn | Giới hạn |
| --- | --- | --- | --- | --- |
| Seed demo-v3-polyglot | HT+BC | 40 user; 1.000 product; 2.000 image; 120 order; 240 line; 56 review; replay cùng hash. | [validation27/11](../evidence/polyglot/validation.json) | Bộ seed xác định, không phải tải production. |
| Integration polyglot | HT+BC | 26 passed; 83,35 giây. | [validation27/11](../evidence/polyglot/validation.json) | Trong isolated one-host Docker lab. |
| Legacy regression | BC | 229 passed; 85 skipped. | [validation27/11](../evidence/polyglot/validation.json) | Skip không được tính là pass. |
| Seed profile unit tests | BC | 11 passed. | [validation27/11](../evidence/polyglot/validation.json) | Phạm vi profile, không thay mọi test nghiệp vụ. |
| Failure probes | BC | Neo4j/MinIO/Mongo/siteB PASS; Mongo delivery tiếp tục khi graph lỗi. | [validation27/11](../evidence/polyglot/validation.json) | Các tình huống cụ thể; không là HA mất host. |
| Restore polyglot | HT+BC | SQL core/A/B/C, Mongo, MinIO riêng34 object, graph generation mới, HTTP đích;138,158 giây. | [validation27/11](../evidence/polyglot/validation.json) | Không là RTO cam kết hoặc nghiệm thu A→B vật lý. |
| Index verification | HT+BC | PASS; Neo4j PASS; read_only và explain. | [validation27/11](../evidence/polyglot/validation.json) | Xác nhận tập kiểm của verifier ở lần chạy. |
| Move bucket | HT+BC | Mười operation complete A↔C bucket51, epoch tăng. | [runtime](../evidence/bucket_site_neo4j/runtime.json) | Demo cũ có fixture; không đổi nhãn thành A↔B remote. |
| Định tuyến A/VM B | HT; tài liệu vận hành | Overlay remoteB và hướng dẫn28/11 mô tả siteB đã chuyển. | [vận hành](../HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md) | Chưa có bộ manifest/output mới được thu trong lần biên soạn. |
| Neo4j Browser | QS | Người dùng chạy query, ảnh có5 node/2 records. | Ảnh do người dùng cung cấp trong phiên làm việc | Chưa lưu vào repository; không là benchmark. |
| Backup A→B | HT+CB nghiệm thu | Có hướng dẫn dump/restore clone, checksum/SCP. | [demo backup](../HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md) | Thiếu artifact chạy chuyên biệt được tìm thấy. |
| Production/HA/cutover | CB | Artifact không tuyên bố đã hoàn thành. | [not_claimed](../evidence/polyglot/validation.json) | Cần test và môi trường riêng. |

Evidence polyglot ngày 27/11 đủ để kết luận đã có triển khai và thử nghiệm tích hợp trên lab cô lập. Không mở rộng kết luận sang SLA production, automatic failover, cutover traffic legacy, remote CI hoặc hai miền lỗi vật lý, vì chính artifact loại trừ các tuyên bố này.

Ở mặt tích cực, thiết kế có ownership rõ, contract allocation xác định, fencing theo epoch, projection dựng lại được và restore có đối soát byte. Điểm cần chú ý là core/directory tập trung, MinIO/Mongo/Neo4j đơn tại A, độ trễ giữa kho và chi phí vận hành nhiều loại storage. B nằm trong VM cải thiện khả năng demo mạng nhưng chưa giải quyết lỗi phần cứng chung.

Ảnh Browser trong phiên làm việc trả về năm node và hai records cho một sản phẩm là QS về dữ liệu graph và kết nối. Thời gian khoảng 600 ms hiển thị trong Browser thuộc một truy vấn và giao diện cụ thể, không phải p95 hoặc tốc độ toàn hệ. Chưa có tệp ảnh/log tương ứng được lưu ở đường dẫn evidence riêng trong lần viết báo cáo này.

<a id="s-7-2"></a>
### 7.2. Tính nhất quán của tài liệu và sản phẩm báo cáo

| Thông tin cũ/có thể gây nhầm | Cách trình bày trong báo cáo hiện tại |
|---|---|
| Kiến trúc chỉ PG–Mongo–MinIO | Thêm Neo4j, owner site, directory và projection bucket. |
| 10 Compose/37 khai báo/29 tên | Kiểm kê lại theo 15 tệp hiện có, giải thích overlay và profile. |
| 98 PG index hoặc 61 application | Chỉ đúng index-v1; hiện 99 root, 62 application. |
| 19 Mongo index là toàn hệ | 19 nền +1 bucket, không gồm _id_ và index nội bộ khác. |
| Có B nghĩa là có replica A | B là owner fragment, khác standby/backup. |
| Host A + VM B nghĩa là chịu lỗi hai máy | Ghi đúng cùng laptop và miền lỗi. |
| Move SQL nghĩa là media chuyển sang B | Object store vẫn tại A; reference giữ nguyên. |
| Graph full-text là AI ảnh | Chỉ tìm từ trên metadata ảnh. |
| PASS cũ nghĩa là runtime hiện đang đúng | Giữ ngày/phạm vi của evidence, thu kiểm chứng mới khi nghiệm thu. |
| Hai lần đo hiện trạng nghĩa là before/after | Chỉ dùng before/after trong thí nghiệm có đối chứng phù hợp. |

Một số liên kết trong README trỏ đến tài liệu đã bị xóa trong working tree. Báo cáo mới dùng nguồn đang tồn tại và không khôi phục/xóa tài liệu khác. Tệp DOCX tham khảo không được coi là bằng chứng runtime hoặc lệnh thao tác cần thực hiện.

<a id="s-8"></a>
## 8. Hạn chế và kế hoạch hoàn thiện sản phẩm

<a id="s-8-1"></a>
### 8.1. Nguyên tắc tiến độ

Ưu tiên công việc có tác động đến tính đúng dữ liệu và khả năng phục hồi trước tối ưu tốc độ. Mỗi công việc cần đầu ra có thể kiểm lại: manifest môi trường, input/fixture, lệnh, output, timestamp, source revision và tiêu chí đạt. Không gán ngày hoàn thành hoặc người phụ trách khi chưa có kế hoạch được thống nhất.

Tách configuration_status, correctness_status và performance_status. Index khớp catalog có thể PASS cấu hình nhưng chưa đo hiệu năng. Bài kiểm collection rỗng có thể xác nhận schema nhưng không xác nhận document thực. Một probe dependency khôi phục được không bằng HA hoặc chịu mất host.

<a id="s-8-2"></a>
### 8.2. Bảng tiến độ và việc còn lại

| Ưu tiên | Công việc | Hiện trạng | Đầu ra/điều kiện nghiệm thu |
|---|---|---|---|
| P1 | Chốt manifest topology A/VM B | Có overlay và hướng dẫn, chưa thu snapshot mới trong báo cáo. | Commit/dirty diff, image digest, Compose/profiles, endpoint đã lọc secret, container/DB identity. |
| P1 | Nghiệm thu backup A→B | Có quy trình; thiếu artifact chuyên biệt. | Dump thành công, archive SHA ở hai phía, clone DB trên B, count/hash/constraint và fixture nghiệp vụ khớp. |
| P1 | Lưu full restore độc lập | Có BC lab27/11. | Report SQL/Mongo/media/graph, storage endpoint riêng, HTTP clone, mốc dữ liệu và thời gian. |
| P1 | Kiểm đầy đủ/rời nhau/tái dựng owner fragment | Có verifier/source; BC nhiều thời điểm. | Directory/manifest so owner view, FK/derived rows/epoch, không tính shadow như owner. |
| P1 | Kiểm lỗi giữa các bước commerce/move | Có recovery/resume. | Ca crash/timeout, không trừ tồn kho hai lần, không double-owner, resume đúng. |
| P1 | Đối soát mảnh user | Migration kiểm dữ liệu lúc tách. | Không có core thiếu con; tạo/xóa user qua API và quyền đọc secret đúng phạm vi. |
| P2 | Thu bộ hình Neo4j cho báo cáo | Đã có QS Browser. | Graph có edge, SHOW INDEXES, PROFILE, full-text, related và path order cùng namespace. |
| P2 | Đo convergence/backlog ETL | Có probe và trạng thái. | Mốc trước/sau, revision nguồn/đích, lỗi kéo dài, retry/dead/replay, thời gian hội tụ. |
| P2 | Benchmark workload hiện tại | Có legacy/current và synthetic candidate. | Dữ liệu/cấu hình cố định, baseline/after hợp lệ, p50/p95, chi phí ghi/size, query result ngang nhau. |
| P2 | Kiểm coverage test skipped | Có 85 skip trong legacy regression polyglot. | Ghi rõ lý do, chạy prerequisite phù hợp hoặc loại khỏi phạm vi có giải thích. |
| P2 | Đồng bộ tài liệu và sơ đồ | Có nhiều lớp legacy/bucket. | Không broken link chính; nguồn schema/version rõ; hình không mâu thuẫn code. |
| P3 | Phân quyền/TLS/backup off-host | Runtime đã giảm quyền một phần. | Credential graph tối thiểu, ACL/TLS mạng, retention, kiểm restore định kỳ. |
| P3 | Hai máy vật lý, HA và tải thực | Chưa được nghiệm thu. | Miền lỗi độc lập, failure model, failover/cutover có kiểm chứng, mục tiêu SLA/RPO/RTO. |

P1/P2/P3 là mức ưu tiên đề xuất, không phải cam kết tiến độ hoặc kết quả đã thực hiện.

<a id="s-9"></a>
## 9. Kết luận và mức độ đáp ứng yêu cầu

| Nhóm yêu cầu | Mức đáp ứng có thể bảo vệ bằng nguồn hiện có | Phần chưa đủ kết luận |
|---|---|---|
| Thiết kế dữ liệu | Có schema quan hệ, document contract, object references và graph projection. | Kiểm lại toàn bộ ràng buộc trên runtime hiện tại và bộ hình cuối. |
| Phân tán | Có ngang/dọc/partition, FDW v1 và bucket v2 có owner/epoch/move. | Không mặc định HA, global snapshot hay hai host vật lý độc lập. |
| JSON | Có kiểu, field ownership, validator sinh từ model, sample và pipeline. | Cross-store reference/byte consistency cần verifier ngoài schema. |
| Indexing | Có catalog/snapshot/release, 19+1 Mongo, PG theo scope và Neo4j. | Chưa có benchmark before/after của toàn workload polyglot và write overhead đầy đủ. |
| Kế hoạch hoàn thiện | Có khoảng trống, ưu tiên và tiêu chí đầu ra cụ thể. | Thời hạn/người phụ trách phải được chốt riêng. |
| Báo cáo và demo | Có nguồn, lệnh, sơ đồ và bảng đánh giá. | Cần lưu kết quả thực A/B, ảnh/plan và backup acceptance vào gói nộp. |

Ở mức nghiên cứu–thực nghiệm, hệ thống đã vượt mô hình một database đơn bằng việc tách nguồn dữ liệu, xây projection và điều phối owner theo bucket. Bằng chứng lab cho thấy các luồng tích hợp, lỗi dịch vụ và restore đã được thử. Kết luận phù hợp là hệ thống có triển khai kỹ thuật và kiểm chứng đáng kể trong phạm vi lab; chưa đạt cơ sở để tuyên bố production HA, không gián đoạn hoặc disaster recovery giữa hai máy vật lý.

<a id="s-10"></a>
## 10. Phụ lục đường dẫn và hướng dẫn kiểm chứng

<a id="s-10-1"></a>
### 10.1. Nguồn triển khai chính

| Nhóm | Nguồn |
| --- | --- |
| Schema PostgreSQL | [database/01_schema/](../../database/01_schema/) |
| Migration001–008 | [database/04_migrations/](../../database/04_migrations/) |
| Contract bucket | [database/distributed/contracts/bucket-v2.json](../../database/distributed/contracts/bucket-v2.json) |
| DDL bucket | [database/distributed/bucket/](../../database/distributed/bucket/) |
| Allocation/routing | [backend/app/services/allocation.py](../../backend/app/services/allocation.py) |
| Runtime site identity | [backend/app/buckets/db.py](../../backend/app/buckets/db.py) |
| Catalogue/commerce | [backend/app/buckets/commerce.py](../../backend/app/buckets/commerce.py) |
| Move/resume | [backend/scripts/move_bucket.py](../../backend/scripts/move_bucket.py) |
| FDW owner reporting | [backend/scripts/bucket_fdw.py](../../backend/scripts/bucket_fdw.py) |
| Document model | [backend/app/schemas/documents.py](../../backend/app/schemas/documents.py) |
| BSON validator | [backend/app/services/mongo_schema.py](../../backend/app/services/mongo_schema.py) |
| Storage MinIO/local | [backend/app/services/storage.py](../../backend/app/services/storage.py) |
| Cleanup/heartbeat | [backend/app/buckets/maintenance.py](../../backend/app/buckets/maintenance.py) |
| ETL legacy | [backend/etl/run.py](../../backend/etl/run.py) |
| Bucket projection | [backend/app/buckets/projection.py](../../backend/app/buckets/projection.py) |
| Bucket-aware document | [backend/app/buckets/documents.py](../../backend/app/buckets/documents.py) |
| Graph service | [backend/app/services/neo4j.py](../../backend/app/services/neo4j.py) |
| Graph schema | [database/neo4j/001_schema.cypher](../../database/neo4j/001_schema.cypher) |
| Index catalog | [database/indexing/catalog.json](../../database/indexing/catalog.json) |
| Bucket index catalog | [database/indexing/bucket.json](../../database/indexing/bucket.json) |
| Index contracts/compiler | [backend/app/services/index_config.py](../../backend/app/services/index_config.py) |
| Index release validation | [backend/app/services/index_releases.py](../../backend/app/services/index_releases.py) |
| Verify scope SQL/Mongo/graph | [backend/scripts/bucket_indexes.py](../../backend/scripts/bucket_indexes.py) |
| Backup/clone | [backend/scripts/bucket_backup_check.py](../../backend/scripts/bucket_backup_check.py) |
| Restore application verifier | [backend/scripts/bucket_restore_verify.py](../../backend/scripts/bucket_restore_verify.py) |
| Polyglot evidence | [docs/evidence/polyglot/validation.json](../../docs/evidence/polyglot/validation.json) |
| Source diagrams | [docs/diagram/polyglot/README.md](../../docs/diagram/polyglot/README.md) |
| Manual consistency template | [docs/templates/manual-consistency-report.template.json](../../docs/templates/manual-consistency-report.template.json) |

**Kiểm kê đầy đủ 99 index PostgreSQL trong catalog hiện tại:** bảng sau được trích từ JSON cấu hình, không phải truy vấn index vật lý ngày 29/11. NULLS/order ghi theo khai báo hoặc mặc định compiler; GIN không có ASC/DESC.

| STT | Tên index | Bảng | Key/biểu thức | Loại | Thứ tự | Duy nhất | Quản lý | Predicate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `category_name_key` | `category` | `name` | BTREE | name ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 2 | `category_pkey` | `category` | `category_id` | BTREE | category_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 3 | `idx_category_created_at` | `category` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 4 | `idx_category_is_active` | `category` | `is_active` | BTREE | is_active ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 5 | `idx_category_name_active` | `category` | `name` | BTREE | name ASC NULLS LAST | UNIQUE | application | `is_deleted = false` |
| 6 | `idx_category_parent` | `category` | `parent_id` | BTREE | parent_id ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 7 | `contact_info_pkey` | `contact_info` | `contact_id` | BTREE | contact_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 8 | `idx_contact_info_default` | `contact_info` | `is_default` | BTREE | is_default ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 9 | `idx_contact_info_user` | `contact_info` | `user_id` | BTREE | user_id ASC NULLS LAST | Không unique | application | `Không` |
| 10 | `etl_outbox_pkey` | `etl_outbox` | `event_id` | BTREE | event_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 11 | `idx_etl_outbox_entity_pending` | `etl_outbox` | `entity_type`, `entity_key`, `event_id` | BTREE | entity_type ASC NULLS LAST; entity_key ASC NULLS LAST; event_id ASC NULLS LAST | Không unique | application | `status <> "done"` |
| 12 | `idx_etl_outbox_pending` | `etl_outbox` | `available_at`, `event_id` | BTREE | available_at ASC NULLS LAST; event_id ASC NULLS LAST | Không unique | application | `status IN ["pending", "dead"]` |
| 13 | `idx_etl_outbox_pending_event` | `etl_outbox` | `event_id`, `available_at` | BTREE | event_id ASC NULLS LAST; available_at ASC NULLS LAST | Không unique | application | `status IN ["pending", "dead"]` |
| 14 | `etl_runs_pkey` | `etl_runs` | `run_id` | BTREE | run_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 15 | `idx_etl_runs_aggregate_success` | `etl_runs` | `ended_at` | BTREE | ended_at DESC NULLS FIRST | Không unique | application | `(status = "success" AND details ? "aggregate")` |
| 16 | `idx_etl_runs_started` | `etl_runs` | `started_at` | BTREE | started_at DESC NULLS FIRST | Không unique | application | `Không` |
| 17 | `etl_state_pkey` | `etl_state` | `name` | BTREE | name ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 18 | `etl_time_origin_pkey` | `etl_time_origin` | `source_table`, `source_key`, `field_name` | BTREE | source_table ASC NULLS LAST; source_key ASC NULLS LAST; field_name ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 19 | `idx_media_deletions_due` | `media_deletions` | `available_at`, `deletion_id` | BTREE | available_at ASC NULLS LAST; deletion_id ASC NULLS LAST | Không unique | application | `status = "pending"` |
| 20 | `media_deletions_pkey` | `media_deletions` | `deletion_id` | BTREE | deletion_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 21 | `media_deletions_url_path_key` | `media_deletions` | `url_path` | BTREE | url_path ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 22 | `idx_order_voucher_lookup` | `order` | `voucher_id` | BTREE | voucher_id ASC NULLS LAST | Không unique | application | `Không` |
| 23 | `order_day4_new_buyer_id_idx` | `order` | `buyer_id` | BTREE | buyer_id ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 24 | `order_day4_new_buyer_id_order_date_idx` | `order` | `buyer_id`, `order_date` | BTREE | buyer_id ASC NULLS LAST; order_date DESC NULLS FIRST | Không unique | application | `is_deleted = false` |
| 25 | `order_day4_new_order_date_idx` | `order` | `order_date` | BTREE | order_date ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 26 | `order_day4_new_order_status_idx` | `order` | `order_status` | BTREE | order_status ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 27 | `order_day4_new_pkey` | `order` | `order_id` | BTREE | order_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 28 | `idx_order_detail_order` | `order_detail` | `order_id` | BTREE | order_id ASC NULLS LAST | Không unique | application | `Không` |
| 29 | `idx_order_detail_product_order` | `order_detail` | `product_id`, `order_id` | BTREE | product_id ASC NULLS LAST; order_id ASC NULLS LAST | Không unique | application | `Không` |
| 30 | `order_detail_pkey` | `order_detail` | `order_detail_id` | BTREE | order_detail_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 31 | `payment_method_method_name_key` | `payment_method` | `method_name` | BTREE | method_name ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 32 | `payment_method_pkey` | `payment_method` | `payment_method_id` | BTREE | payment_method_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 33 | `idx_product_catalogue` | `product` | `category_id`, `created_at` | BTREE | category_id ASC NULLS LAST; created_at DESC NULLS FIRST | Không unique | application | `(status = 1 AND is_deleted = false)` |
| 34 | `idx_product_category` | `product` | `category_id` | BTREE | category_id ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 35 | `idx_product_created_at` | `product` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 36 | `idx_product_description_trgm` | `product` | `description gin_trgm_ops` | GIN | Không ASC/DESC | Không unique | application | `(status = 1 AND is_deleted = false)` |
| 37 | `idx_product_price` | `product` | `price` | BTREE | price ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 38 | `idx_product_seller` | `product` | `seller_id` | BTREE | seller_id ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 39 | `idx_product_status` | `product` | `status` | BTREE | status ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 40 | `idx_product_title` | `product` | `to_tsvector('english', title)` | GIN | Không ASC/DESC | Không unique | application | `is_deleted = false` |
| 41 | `idx_product_title_trgm` | `product` | `title gin_trgm_ops` | GIN | Không ASC/DESC | Không unique | application | `(status = 1 AND is_deleted = false)` |
| 42 | `idx_product_visible_date_id` | `product` | `created_at`, `product_id` | BTREE | created_at DESC NULLS FIRST; product_id ASC NULLS LAST | Không unique | application | `(status = 1 AND is_deleted = false)` |
| 43 | `product_pkey` | `product` | `product_id` | BTREE | product_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 44 | `idx_product_image_product` | `product_image` | `product_id` | BTREE | product_id ASC NULLS LAST | Không unique | application | `Không` |
| 45 | `idx_product_image_url` | `product_image` | `image_url` | BTREE | image_url ASC NULLS LAST | Không unique | application | `Không` |
| 46 | `product_image_pkey` | `product_image` | `image_id` | BTREE | image_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 47 | `report_daily_sales_pkey` | `report_daily_sales` | `report_date`, `seller_id`, `category_id` | BTREE | report_date ASC NULLS LAST; seller_id ASC NULLS LAST; category_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 48 | `idx_review_buyer` | `review` | `buyer_id` | BTREE | buyer_id ASC NULLS LAST | Không unique | application | `Không` |
| 49 | `idx_review_product` | `review` | `product_id` | BTREE | product_id ASC NULLS LAST | Không unique | application | `Không` |
| 50 | `idx_review_rating` | `review` | `rating` | BTREE | rating ASC NULLS LAST | Không unique | application | `Không` |
| 51 | `review_pkey` | `review` | `review_id` | BTREE | review_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 52 | `idx_role_created_at` | `role` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 53 | `idx_role_name` | `role` | `role_name` | BTREE | role_name ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 54 | `role_pkey` | `role` | `role_id` | BTREE | role_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 55 | `role_role_name_key` | `role` | `role_name` | BTREE | role_name ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 56 | `shopping_cart_pkey` | `shopping_cart` | `cart_id` | BTREE | cart_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 57 | `shopping_cart_user_id_key` | `shopping_cart` | `user_id` | BTREE | user_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 58 | `idx_shopping_cart_item_cart` | `shopping_cart_item` | `cart_id` | BTREE | cart_id ASC NULLS LAST | Không unique | application | `Không` |
| 59 | `idx_shopping_cart_item_product` | `shopping_cart_item` | `product_id` | BTREE | product_id ASC NULLS LAST | Không unique | application | `Không` |
| 60 | `shopping_cart_item_pkey` | `shopping_cart_item` | `cart_item_id` | BTREE | cart_item_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 61 | `uq_cart_product` | `shopping_cart_item` | `cart_id`, `product_id` | BTREE | cart_id ASC NULLS LAST; product_id ASC NULLS LAST | UNIQUE | application | `Không` |
| 62 | `idx_system_feedback_created_at` | `system_feedback` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 63 | `idx_system_feedback_status` | `system_feedback` | `status` | BTREE | status ASC NULLS LAST | Không unique | application | `Không` |
| 64 | `idx_system_feedback_user` | `system_feedback` | `user_id` | BTREE | user_id ASC NULLS LAST | Không unique | application | `Không` |
| 65 | `system_feedback_pkey` | `system_feedback` | `feedback_id` | BTREE | feedback_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 66 | `idx_system_log_action` | `system_log` | `action` | BTREE | action ASC NULLS LAST | Không unique | application | `Không` |
| 67 | `idx_system_log_created_at` | `system_log` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 68 | `idx_system_log_user` | `system_log` | `user_id` | BTREE | user_id ASC NULLS LAST | Không unique | application | `Không` |
| 69 | `system_log_day4_new_pkey` | `system_log` | `log_id`, `created_at` | BTREE | log_id ASC NULLS LAST; created_at ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 70 | `idx_transaction_fraud_score` | `transaction` | `fraud_score` | BTREE | fraud_score ASC NULLS LAST | Không unique | application | `Không` |
| 71 | `idx_transaction_order` | `transaction` | `order_id` | BTREE | order_id ASC NULLS LAST | Không unique | application | `Không` |
| 72 | `idx_transaction_status` | `transaction` | `transaction_status` | BTREE | transaction_status ASC NULLS LAST | Không unique | application | `Không` |
| 73 | `idx_transaction_user` | `transaction` | `user_id` | BTREE | user_id ASC NULLS LAST | Không unique | application | `Không` |
| 74 | `transaction_pkey` | `transaction` | `transaction_id` | BTREE | transaction_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 75 | `transaction_reference_number_key` | `transaction` | `reference_number` | BTREE | reference_number ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 76 | `idx_user_created_at` | `user_core` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 77 | `idx_user_email_active` | `user_core` | `email` | BTREE | email ASC NULLS LAST | UNIQUE | application | `is_deleted = false` |
| 78 | `idx_user_email_verified` | `user_core` | `email_verified` | BTREE | email_verified ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 79 | `idx_user_is_active` | `user_core` | `is_active` | BTREE | is_active ASC NULLS LAST | Không unique | application | `is_deleted = false` |
| 80 | `idx_user_username_active` | `user_core` | `username` | BTREE | username ASC NULLS LAST | UNIQUE | application | `is_deleted = false` |
| 81 | `user_email_key` | `user_core` | `email` | BTREE | email ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 82 | `user_pkey` | `user_core` | `user_id` | BTREE | user_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 83 | `user_username_key` | `user_core` | `username` | BTREE | username ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 84 | `idx_user_profile_avatar_url` | `user_profile` | `avatar_url` | BTREE | avatar_url ASC NULLS LAST | Không unique | application | `Không` |
| 85 | `user_profile_pkey` | `user_profile` | `user_id` | BTREE | user_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 86 | `idx_user_role_role_user` | `user_role` | `role_id`, `user_id` | BTREE | role_id ASC NULLS LAST; user_id ASC NULLS LAST | Không unique | application | `Không` |
| 87 | `user_role_pkey` | `user_role` | `user_id`, `role_id` | BTREE | user_id ASC NULLS LAST; role_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 88 | `user_secret_pkey` | `user_secret` | `user_id` | BTREE | user_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 89 | `user_secret_random_key_key` | `user_secret` | `random_key` | BTREE | random_key ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 90 | `user_wallet_pkey` | `user_wallet` | `user_id` | BTREE | user_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 91 | `idx_violation_log_created_at` | `violation_log` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 92 | `idx_violation_log_user` | `violation_log` | `user_id` | BTREE | user_id ASC NULLS LAST | Không unique | application | `Không` |
| 93 | `violation_log_pkey` | `violation_log` | `log_id` | BTREE | log_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 94 | `idx_voucher_code_active` | `voucher` | `code` | BTREE | code ASC NULLS LAST | UNIQUE | application | `is_active = true` |
| 95 | `idx_voucher_created_at` | `voucher` | `created_at` | BTREE | created_at ASC NULLS LAST | Không unique | application | `Không` |
| 96 | `idx_voucher_valid_to` | `voucher` | `valid_to` | BTREE | valid_to ASC NULLS LAST | Không unique | application | `is_active = true` |
| 97 | `voucher_code_key` | `voucher` | `code` | BTREE | code ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 98 | `voucher_pkey` | `voucher` | `voucher_id` | BTREE | voucher_id ASC NULLS LAST | UNIQUE | constraint | `Không` |
| 99 | `idx_product_visible_seller_date_id` | `product` | `seller_id`, `created_at`, `product_id` | BTREE | seller_id ASC NULLS LAST; created_at DESC NULLS FIRST; product_id ASC NULLS LAST | Không unique | application | `(status = 1 AND is_deleted = false)` |

**Bốn index PostgreSQL extension bucket:**

| Tên | Bảng | Key | Loại | Thứ tự | Predicate |
| --- | --- | --- | --- | --- | --- |
| `app_delivery_pending` | `app_delivery` | `target`, `available_at`, `event_id` | B-tree | target ASC NULLS LAST; available_at ASC NULLS LAST; event_id ASC NULLS LAST | `status = "pending"` |
| `app_event_entity_boundary` | `app_event` | `entity`, `entity_id`, `event_id` | B-tree | entity ASC NULLS LAST; entity_id ASC NULLS LAST; event_id ASC NULLS LAST | `Không` |
| `catalogue_directory_seller` | `catalogue_directory` | `seller_id`, `product_id` | B-tree | seller_id ASC NULLS LAST; product_id ASC NULLS LAST | `Không` |
| `product_bucket_date` | `product` | `bucket_id`, `created_at`, `product_id` | B-tree | bucket_id ASC NULLS LAST; created_at DESC NULLS FIRST; product_id ASC NULLS LAST | `is_deleted = false` |

<a id="s-10-2"></a>
### 10.2. Bảng đọc bằng chứng và hướng dẫn kiểm chứng

Mỗi lượt nghiệm thu nên lưu: ngày giờ `+07:00`, commit/source state, topology, dataset/run/hash, scope database/namespace, query/params, output, kết luận và giới hạn. Không đưa password, token, cookie, DSN có mật khẩu hoặc raw dump vào tài liệu công khai.

**A. Khai báo Compose đúng topology A/VM B — chỉ làm trong terminal trên A:**

```bash
dca() {
  docker compose --env-file deploy/.env.polyglot \
    -f deploy/docker-compose.bucket.yml \
    -f deploy/docker-compose.polyglot.yml \
    -f deploy/docker-compose.polyglot.remote-b.yml \
    --profile app --profile tools --profile expansion "$@"
}
dca config --services
dca ps --all
dca exec -T tools python -m scripts.graph status
dca exec -T tools python -m scripts.bucket_indexes --explain
dca exec -T tools python -m scripts.verify_seed --include-graph
```

Lệnh trên giả định env/container đã có và đúng target. Không chạy lại seed/init để sửa số lượng khi hệ đã có giao dịch. Kết quả cần lưu là identity/site, graph generation, backlog, missing/conflicting index và invariant, không chỉ exit code.

**B. PostgreSQL core — dùng Query Tool/psql đang kết nối core:**

```sql
SELECT current_database();
SELECT site_id, active FROM site_registry ORDER BY site_id;
SELECT owner_site_id, state, count(*) AS buckets
FROM bucket_assignment GROUP BY owner_site_id, state ORDER BY owner_site_id, state;
SELECT lifecycle, count(*) FROM catalogue_directory GROUP BY lifecycle;
SELECT site_id, count(*) FROM bucket_reporting.product GROUP BY site_id;
SELECT * FROM graph_projection_state;
SELECT target, status, count(*) FROM app_delivery GROUP BY target, status;
SELECT bucket_id, source_site, target_site, old_epoch, state
FROM bucket_moves ORDER BY updated_at DESC LIMIT 20;
```

View FDW cần được setup/cấp quyền reporting. Nếu remote lỗi, giữ nguyên thông báo lỗi làm bằng chứng failure behavior; không đổi thành count thiếu. Đối chiếu `bucket_reporting.product` với owner/directory, không với tổng bảng vật lý gồm shadow.

**C. PostgreSQL: phân vùng và mảnh dọc — dùng trên DB chứa schema tương ứng:**

```sql
SELECT relid::regclass, parentrelid::regclass, isleaf, level
FROM pg_partition_tree('public."order"'::regclass);
SELECT relid::regclass, parentrelid::regclass, isleaf, level
FROM pg_partition_tree('public.system_log'::regclass);
SELECT c.user_id,
       p.user_id IS NULL AS missing_profile,
       s.user_id IS NULL AS missing_secret,
       w.user_id IS NULL AS missing_wallet
FROM user_core c
LEFT JOIN user_profile p USING (user_id)
LEFT JOIN user_secret s USING (user_id)
LEFT JOIN user_wallet w USING (user_id)
WHERE p.user_id IS NULL OR s.user_id IS NULL OR w.user_id IS NULL;
```

Kết quả truy vấn cuối rỗng là không tìm thấy core thiếu con tại thời điểm kiểm, không phải ràng buộc SQL tự buộc đủ con. Không SELECT toàn user_secret để chụp báo cáo.

**D. MongoDB — chạy từng câu trong mongosh/Compass shell trên DB đích:**

```javascript
db.getName();
db.getCollectionNames();
db.getCollectionInfos({name: "product_details"});
db.product_details.getIndexes();
db.order_snapshots.getIndexes();
db.product_details.findOne(
  {deleted: false},
  {_id: 1, product_id: 1, attributes: 1, images: 1,
   image_metadata: 1, metadata_revision: 1, graph_pending_revision: 1}
);
const sampleProduct = db.product_details.findOne({deleted: false});
if (sampleProduct) {
  db.product_details.find({product_id: sampleProduct.product_id})
    .explain("executionStats");
}
```

Kiểm BSON Date bằng document/validator, không chỉ nhìn JSON đã stringify. `NO_DOCUMENTS` hoặc collection rỗng phải được ghi đúng phạm vi, không gán PASS chất lượng dữ liệu mẫu.

**E. MinIO Console:** mở `http://localhost:57791`, đăng nhập credential đang cấu hình; lấy bucket/key thật từ `images[]`; tìm đúng object; đối chiếu size/content type và preview. Kiểm checksum byte bằng storage/verifier thay vì cho rằng mọi ETag đều là SHA-256. Chụp object đã lọc thông tin nhạy cảm; không chụp access key/secret.

**F. Neo4j Browser — chạy từng khối, chọn Graph/Table/Plan theo đầu ra:**

```cypher
CYPHER 5
MATCH (p:Product)
WHERE p.deleted = false
RETURN p.key, p.product_id, p.title, p.namespace
LIMIT 10;
```

Sao chép key/namespace thật. Hai lệnh Browser dưới là mẫu cần thay giá trị, không thêm CYPHER phía trước:

```text
:param pkey => 'demo-v3-polyglot:g1:product:100001'
```

```text
:param ns => 'demo-v3-polyglot:g1'
```

```cypher
CYPHER 5
MATCH (p:Product {key: $pkey})
OPTIONAL MATCH (u:User)-[s:SELLS]->(p)
OPTIONAL MATCH (p)-[r:IN_CATEGORY]->(c:Category)
OPTIONAL MATCH (p)-[h:HAS_IMAGE]->(i:Image)
RETURN p, u, s, c, r, i, h;
```

```cypher
SHOW INDEXES
YIELD name, type, state, labelsOrTypes, properties
RETURN name, type, state, labelsOrTypes, properties;
```

```cypher
CYPHER 5
PROFILE
MATCH (p:Product {key: $pkey})
RETURN p.product_id, p.title;
```

Graph phải RETURN cả relationship hoặc path để thể hiện đường nối chắc chắn; không chỉ RETURN giá trị text. Với PROFILE, lưu plan thực, tìm NodeUniqueIndexSeek nếu engine sử dụng unique index. Không điền tên toán tử như kết quả đã đo khi chưa chạy.

Tìm từ thực trong metadata rồi truyền query token:

```cypher
CYPHER 5
MATCH (p:Product {namespace: $ns})-[:HAS_IMAGE]->(i:Image)
WHERE p.visible = true AND p.deleted = false AND i.deleted = false
RETURN p.product_id, i.image_id, i.caption, i.search_text_folded
LIMIT 10;
```

```text
:param token => 'TU_THUC_CO_TRONG_SEARCH_TEXT_FOLDED'
```

```cypher
CYPHER 5
CALL db.index.fulltext.queryNodes('image_metadata_text', $token)
YIELD node AS i, score
MATCH (p:Product)-[:HAS_IMAGE]->(i)
WHERE i.namespace = $ns AND i.deleted = false
  AND p.visible = true AND p.deleted = false
RETURN p.product_id, i.image_id, i.caption, score
ORDER BY score DESC, i.image_id ASC LIMIT 20;
```

```cypher
CYPHER 5
MATCH path=(u:User)-[:PLACED]->(o:Order)-[:HAS_ITEM]->(:OrderItem)-[:OF_PRODUCT]->(p:Product)
WHERE p.namespace = $ns AND coalesce(o.deleted, false) = false
RETURN path LIMIT 10;
```

```cypher
CYPHER 5
MATCH path=(p:Product {key: $pkey})-[:IN_CATEGORY]->(c:Category)<-[:IN_CATEGORY]-(other:Product)
WHERE other.key <> p.key AND other.visible = true
  AND other.deleted = false AND other.seller_id <> p.seller_id
RETURN path LIMIT 20;
```

Query rỗng có thể do key/token không tồn tại, namespace sai hoặc không có ứng viên, không tự là lỗi Neo4j. Đối chiếu thêm `/api/v1/images/search?q=...` và `/api/v1/products/{id}/related` để chứng minh ứng dụng dùng graph.

**G. Backup A→B — quy trình demo cần cửa sổ bảo trì, không phải kết quả đã chạy:**

Các lệnh giả định Linux A, PostgreSQL16 và B đúng endpoint của lab. Dừng frontend/backend/worker, đồng thời bảo đảm không còn writer ngoài ứng dụng. Dùng thư mục archive riêng, không restore đè database nguồn.

```bash
pg16() {
  docker run --rm -i --network host -e PGPASSWORD postgres:16-alpine "$@"
}
umask 077
OLD_REPORT_BACKUP_DIR="$(mktemp -d /tmp/oldshop-report-backup.XXXXXX)"
OLD_REPORT_CLONE_DB="report_a_on_b_$(date +%Y%m%d%H%M%S)"
read -r -s -p 'Password PostgreSQL nguồn A: ' PGPASSWORD
printf '\n'
export PGPASSWORD
dca stop -t 60 frontend backend worker
```

```bash
pg16 pg_dump -h 127.0.0.1 -p 57731 -U bucket_admin -d oldshop_1 \
  --format=custom --no-owner --no-acl > "$OLD_REPORT_BACKUP_DIR/site-A.dump"
```

Chỉ tiếp tục khi dump exit code thành công, file không rỗng và lệnh liệt kê archive thành công:

```bash
test -s "$OLD_REPORT_BACKUP_DIR/site-A.dump"
pg16 pg_restore --list < "$OLD_REPORT_BACKUP_DIR/site-A.dump"
sha256sum "$OLD_REPORT_BACKUP_DIR/site-A.dump"
```

Đọc lại mật khẩu đích B nếu khác A, rồi tạo database clone tên mới:

```bash
read -r -s -p 'Password PostgreSQL đích B: ' PGPASSWORD
printf '\n'
export PGPASSWORD
pg16 createdb -h 192.168.56.101 -p 57732 -U bucket_admin "$OLD_REPORT_CLONE_DB"
pg16 pg_restore -h 192.168.56.101 -p 57732 -U bucket_admin \
  -d "$OLD_REPORT_CLONE_DB" --no-owner --no-acl --exit-on-error \
  < "$OLD_REPORT_BACKUP_DIR/site-A.dump"
```

```bash
pg16 psql -h 192.168.56.101 -p 57732 -U bucket_admin \
  -d "$OLD_REPORT_CLONE_DB" -v ON_ERROR_STOP=1 \
  -c 'SELECT current_database(), count(*) FROM product;'
```

Đối chiếu thêm hash/nội dung bảng và FK, không chốt PASS chỉ bằng count. Clone giữ identity nguồn A. Nếu cần minh chứng file nằm trên B, chép archive bằng SCP đến user SSH thật và so SHA-256; quy trình đầy đủ nằm trong [demo kỹ thuật](../HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md). `/tmp` chỉ là vị trí làm việc; cần chuyển archive/report vào kho backup được quản lý để giữ lâu dài.

Khi đã xác định nguồn còn an toàn, kết thúc phiên kết nối mật khẩu và khởi động lại dịch vụ:

```bash
unset PGPASSWORD
dca up -d --wait --wait-timeout 180 backend worker frontend
```

**H. Full polyglot restore — diễn tập riêng:** trong cửa sổ bảo trì, dùng `restore-minio` profile recovery, `scripts.bucket_backup_check --output THU_MUC_MOI --restore-endpoint restore-minio:9000` theo [runbook](../runbooks/polyglot.md). Lưu report đã lọc, các clone target và HTTP verifier. Đây là bài có tạo dữ liệu phục hồi, khác các lệnh inventory chỉ đọc ở trên; không chạy vào nguồn rồi xóa bằng tay để làm sạch demo.

<a id="s-10-3"></a>
### 10.3. Nguồn còn thiếu để nâng mức kết luận

| Kết luận mong muốn | Bằng chứng tối thiểu còn cần |
|---|---|
| Backup A→B đã hoàn tất | Manifest nguồn/đích, dump/restore exit codes, archive size/SHA tại hai phía hoặc log TCP, clone identity, data/constraint/invariant check. |
| Phục hồi toàn ứng dụng khi A mất | Core+mọi owner+Mongo+byte MinIO+cấu hình phục hồi, graph rebuild và HTTP nghiệp vụ trên hạ tầng còn sống. |
| Chịu lỗi hai host | Hai host vật lý/miền lưu trữ độc lập, ngắt một host, ghi nhận phục hồi và không split-brain. |
| Index tăng tốc workload hiện tại | Before/after cùng dataset/query/hardware/cache, output ngang nhau, nhiều mẫu và write overhead/size. |
| ETL không mất dữ liệu khi lỗi | Ca ghi thành công nhưng ACK lỗi, crash/retry, revision concurrent, dead/replay và kiểm nguồn–đích. |
| Move dưới tải không gián đoạn | Workload concurrent có lỗi/timeout, invariant/epoch/owner, downtime đo được và giao thức tương ứng. |
| Neo4j đã được app sử dụng | Kết quả Browser/PROFILE/full-text cùng namespace và response API có ID đối chiếu được. |
| Đạt SLA/RPO/RTO | Tải mục tiêu, thời gian thử, p95/p99, error rate, mốc ghi cuối và thời gian khôi phục được định nghĩa trước. |

<a id="ket-luan"></a>
## KẾT LUẬN

OldShop tổ chức dữ liệu theo nhu cầu nghiệp vụ: PostgreSQL giữ giao dịch và ràng buộc; MongoDB quản lý document/metadata linh hoạt; MinIO giữ byte media; Neo4j hỗ trợ tìm văn bản và quan hệ. Phân mảnh dọc user, partition order/log và phân phối ngang theo bucket là các lớp kỹ thuật khác nhau, được kết hợp bằng directory, lease/epoch, event và quy trình phục hồi.

Mã nguồn và evidence cho thấy hệ thống đã có thiết kế triển khai, kiểm thử tích hợp, kiểm chứng index và diễn tập restore trong lab. Những điểm mạnh đáng báo cáo là ownership rõ, khả năng tái lập seed, kiểm soát route cũ, projection dựng lại được và restore có đối soát nội dung. Những giới hạn quan trọng là miền lỗi chung A/VM B, các kho đơn tại A, thiếu nghiệm thu backup A→B chuyên biệt và thiếu benchmark tải production.

Báo cáo đánh giá mức đáp ứng trong phạm vi nguồn hiện có. Các nội dung chưa có artifact được chuyển thành tiêu chí nghiệm thu cụ thể để nhóm tiếp tục bổ sung, thay vì ghi nhận như kết quả hoàn thành.

<a id="tai-lieu-tham-khao"></a>
## Tài liệu tham khảo

1. Mã nguồn OldShop tại working tree ngày 29/11/2026; schema/contract/code và evidence được liên kết trực tiếp trong từng phần.
2. [Runbook polyglot](../runbooks/polyglot.md), [hướng dẫn vận hành A/B](../HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md), [hướng dẫn seeding/kiểm thử](../HUONG_DAN_CAU_HINH_SEEDING_VA_KIEM_THU_THONG_NHAT.md), [demo kỹ thuật](../HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md).
3. [Validation polyglot 27/11](../evidence/polyglot/validation.json), [validation bucket/Neo4j 17/11](../evidence/bucket_site_neo4j/validation.json), [benchmark hiện trạng](../benchmark/README.md), [benchmark candidate](../benchmark/fragmentation_indexing/results.json).
4. `Report-AdvancedDatabase.docx`, bản người dùng cung cấp tại `/home/phat/Downloads/Report-AdvancedDatabase.docx`; tham khảo bối cảnh/cấu trúc trình bày, không là nguồn xác nhận runtime mới.
5. PostgreSQL 16, [Index Types](https://www.postgresql.org/docs/16/indexes-types.html) và [Table Partitioning](https://www.postgresql.org/docs/16/ddl-partitioning.html), truy cập ngày 29/11/2026.
6. MongoDB, [Schema Validation](https://www.mongodb.com/docs/manual/core/schema-validation/), [Indexes](https://www.mongodb.com/docs/manual/indexes/), [Explain Results](https://www.mongodb.com/docs/manual/reference/explain-results/), truy cập/đối chiếu theo nguồn chính thức.
7. Neo4j, [Constraints and backing indexes](https://neo4j.com/docs/cypher-manual/current/schema/constraints/create-constraints/#constraints-and-backing-indexes), [Full-text indexes](https://neo4j.com/docs/cypher-manual/current/indexes/search-indexes/full-text-indexes/), [Browser parameters](https://neo4j.com/docs/browser/operations/query-parameters/), truy cập ngày 29/11/2026.
