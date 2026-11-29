# Bộ sơ đồ hệ thống hiện tại — Old Shop bucket v2 polyglot

Đối chiếu source ngày **27/11/2026**, gồm phần hợp nhất bucket v2 polyglot đã được thêm vào working tree. Đây là mô hình của ứng dụng và cấu hình hiện có, không phải thiết kế một hệ thống mới. Các sơ đồ cũ trong thư mục cha được giữ để tham khảo lịch sử.

Deployment tích hợp là `oldshop-polyglot`: giao diện **57700**, API **57780**. Hai deployment trước ở **58080** và **57600** vẫn độc lập; sơ đồ không khẳng định đã chuyển dữ liệu hoặc chuyển người dùng từ hai hệ đó. Cấu hình phân tán hiện được kiểm chứng trong Docker trên một máy, chưa phải nghiệm thu triển khai hai máy vật lý hoặc HA.

## Danh mục sơ đồ

Bổ sung ngày **28/11/2026**: Class Diagram JSON tổng quát/chi tiết và luồng Neo4j (số 9–11) đối chiếu source mới; collection đơn hàng là `order_snapshots`. Đọc [hướng dẫn demo bucket, index, Neo4j và JSON](../../HUONG_DAN_DEMO_BUCKET_INDEXING_NEO4J_JSON.md) cho topology A/B remote và lệnh minh chứng. Các hình 1–8 giữ mốc đối chiếu cũ.

Bổ sung ngày **29/11/2026**: ba sơ đồ số 12–14 mô tả phân tán A/VM B, phân mảnh ngang theo bucket và phân mảnh dọc user. Các hình được chèn vào [báo cáo kỹ thuật và đánh giá hệ thống](../../report/BAO_CAO_KY_THUAT_VA_DANH_GIA_HE_THONG.md). A và VM B hiện cùng laptop; hình không tuyên bố HA giữa hai máy vật lý độc lập.

| Sơ đồ | Bản ảnh | Bản vector để phóng to / đưa vào báo cáo | Nguồn chỉnh sửa |
|---|---|---|---|
| 1. ERD khái niệm | [PNG](01_erd_khai_niem.png) | [SVG](01_erd_khai_niem.svg) | [Mermaid](01_erd_khai_niem.mmd) |
| 2. Use case | [PNG](02_use_case.png) | [SVG](02_use_case.svg) | [Mermaid](02_use_case.mmd) |
| 3. DFD mức 0 — ngữ cảnh | [PNG](03_dfd_muc_0.png) | [SVG](03_dfd_muc_0.svg) | [Mermaid](03_dfd_muc_0.mmd) |
| 4. DFD mức 1 — phân rã hệ thống | [PNG](04_dfd_muc_1.png) | [SVG](04_dfd_muc_1.svg) | [Mermaid](04_dfd_muc_1.mmd) |
| 5. DFD mức 2 — catalogue, media, tìm kiếm | [PNG](05_dfd_muc_2_catalogue.png) | [SVG](05_dfd_muc_2_catalogue.svg) | [Mermaid](05_dfd_muc_2_catalogue.mmd) |
| 6. DFD mức 2 — giỏ, đơn, thanh toán | [PNG](06_dfd_muc_2_commerce.png) | [SVG](06_dfd_muc_2_commerce.svg) | [Mermaid](06_dfd_muc_2_commerce.mmd) |
| 7. DFD mức 2 — seeding, ETL, vận hành | [PNG](07_dfd_muc_2_seed_etl.png) | [SVG](07_dfd_muc_2_seed_etl.svg) | [Mermaid](07_dfd_muc_2_seed_etl.mmd) |
| 8. Kiến trúc tổng quát | [PNG](08_kien_truc_tong_quat.png) | [SVG](08_kien_truc_tong_quat.svg) | [Mermaid](08_kien_truc_tong_quat.mmd) |
| 9. Class Diagram JSON tổng quát | [PNG](09_json_class_overview.png) | [SVG](09_json_class_overview.svg) | [Mermaid](09_json_class_overview.mmd) |
| 10. Class Diagram JSON sản phẩm | [PNG](10_json_product_detail.png) | [SVG](10_json_product_detail.svg) | [Mermaid](10_json_product_detail.mmd) |
| 11. Luồng Neo4j projection/query | [PNG](11_neo4j_flow.png) | [SVG](11_neo4j_flow.svg) | [Mermaid](11_neo4j_flow.mmd) |
| 12. Sơ đồ phân tán A/VM B | [PNG](12_phan_tan_ab.png) | [SVG](12_phan_tan_ab.svg) | [Mermaid](12_phan_tan_ab.mmd) |
| 13. Phân mảnh ngang theo bucket | [PNG](13_phan_manh_ngang_bucket.png) | [SVG](13_phan_manh_ngang_bucket.svg) | [Mermaid](13_phan_manh_ngang_bucket.mmd) |
| 14. Phân mảnh dọc user | [PNG](14_phan_manh_doc_user.png) | [SVG](14_phan_manh_doc_user.svg) | [Mermaid](14_phan_manh_doc_user.mmd) |

## 1. ERD khái niệm

![ERD khái niệm](01_erd_khai_niem.png)

ERD mô tả các thực thể nghiệp vụ, không liệt kê toàn bộ bảng kỹ thuật. Ký hiệu `||` là đúng một, `o|` là không hoặc một, `o{` là không hoặc nhiều, `|{` là một hoặc nhiều. Quan hệ nét đứt là liên kết logic/khác kho hoặc tham chiếu reservation; không hàm ý có khóa ngoại giữa các hệ quản trị dữ liệu. Đơn hoàn tất có ít nhất một chi tiết và một phần giao hàng; ý định checkout dở dang được quản lý riêng qua `commerce_operation`.

- **Người dùng** gộp khái niệm tài khoản, hồ sơ, bí mật đăng nhập và ví; vật lý tương ứng `user_core`, `user_profile`, `user_secret`, `user_wallet`. Quan hệ vai trò nhiều–nhiều triển khai qua `user_role`. Người mua và người bán là hai cách tham gia nghiệp vụ của cùng một tài khoản khách hàng.
- **Hồ sơ JSON** tương ứng document `product_details`; một phần là bản chiếu từ SQL, một phần như `attributes`, `tags`, `image_metadata`, revision thuộc quyền ghi của MongoDB. Document có thể chưa xuất hiện trong khoảng trễ đồng bộ.
- **Đối tượng media** là khái niệm bytes định danh bởi bucket/key trong MinIO, không phải bảng SQL mới. `product_image` giữ tham chiếu ảnh; `product.video_url` giữ tham chiếu video. Nhiều image ID hoặc nhiều sản phẩm có thể dùng chung object, đặc biệt dữ liệu seed; vì vậy không mô hình hóa ảnh/video và object thành quan hệ một–một bắt buộc. Video quản lý nội bộ đi qua `/media`; URL video ngoài nếu có không được coi là một object MinIO.
- **Giữ hàng** thuộc owner site. Giỏ/chi tiết đơn tại core giữ reservation ID; đó là tham chiếu liên site được dịch vụ kiểm tra. Reservation hết hạn/được giải phóng vẫn có thể tồn tại như lịch sử dù mục giỏ đã xóa. Các dòng seed hoặc lịch sử có thể không có reservation.
- **Phần giao hàng** tương ứng `order_fulfillment`, định danh bằng `(order_id, seller_id)`. Một đơn có thể mua từ nhiều người bán. Liên kết sản phẩm của giỏ, chi tiết đơn và review tại core đi qua `catalogue_directory`; dữ liệu sản phẩm thật nằm ở owner site. Chi tiết đơn giữ giá và snapshot để bảo toàn lịch sử.
- **Đánh giá/báo cáo** dùng chung `review`; `rating = 0` biểu diễn báo cáo. **Nhật ký** gộp khái niệm `system_log` và `violation_log`, không đề xuất thay hai bảng bằng một bảng.

Neo4j không thêm thực thể nghiệp vụ gốc vào ERD: các node/edge là dữ liệu suy diễn từ các thực thể đã có.

## 2. Use case

![Use case](02_use_case.png)

Các khối ngoài ranh giới là tác nhân, hình bầu dục là chức năng. Đường liên kết biểu diễn khả năng tương tác, không biểu diễn thứ tự thực thi. `«extend»` nối từ phần mở rộng PayPal về chức năng đặt hàng khi chọn phương thức này. Các liên kết chấm khác có nhãn điều kiện, không phải quan hệ `include` bắt buộc.

Người vận hành CLI là tác nhân vận hành hạ tầng, không phải một role quản trị mới của ứng dụng web. Kiểm duyệt viên/quản trị viên tuân theo quyền của từng API. PayPal, SMTP và webhook hỗ trợ là các tích hợp có trong source, hoạt động khi được cấu hình; bộ sơ đồ không khẳng định đã chạy thử thanh toán/gửi email ra bên ngoài.

## 3. DFD mức 0 — ngữ cảnh

![DFD mức 0](03_dfd_muc_0.png)

Bộ tài liệu này quy ước **mức 0 = sơ đồ ngữ cảnh**, có một tiến trình `0`. Các nhóm tác nhân E1–E5 và dữ liệu qua ranh giới được giữ khi phân rã xuống mức 1.

## 4. DFD mức 1 — phân rã hệ thống

![DFD mức 1](04_dfd_muc_1.png)

Mức 1 phân rã thành năm tiến trình: `1.0` tài khoản, `2.0` catalogue/media/tìm kiếm, `3.0` commerce, `4.0` kiểm duyệt/quản trị, `5.0` seeding/đồng bộ/vận hành. Mỗi mũi tên là dữ liệu được truyền; nhãn hai chiều rút gọn cặp dữ liệu đọc/ghi hoặc yêu cầu/kết quả. Không có luồng tác nhân ghi trực tiếp vào kho dữ liệu.

Các kho D1–D5 giữ nguyên ý nghĩa trong toàn bộ DFD. D2 là nhóm owner sites, không phải một PostgreSQL duy nhất. Mỗi tiến trình là nhóm chức năng logic, không mặc định tương ứng một microservice.

## 5. DFD mức 2 — catalogue, media và tìm kiếm

![DFD mức 2 catalogue](05_dfd_muc_2_catalogue.png)

Phân rã `2.0` thành `2.1`–`2.6`. Tiến trình `5.0` xuất hiện như tiến trình liên quan bên ngoài phần đang phân rã. Tin bán ghi ở owner có lease/epoch hợp lệ; ảnh/video tải vào MinIO rồi SQL lưu key tham chiếu. JSON metadata được validate trước khi cập nhật revision tại MongoDB.

Worker xử lý outbox và metadata pending để tạo bản chiếu, ACK sau thành công và retry khi lỗi. Truy vấn Neo4j chỉ trả ứng viên; API đọc lại SQL/Mongo để lọc quyền, visibility, image membership và revision. Tìm kiếm ảnh hiện dựa trên caption/description/metadata, không phải tìm nội dung pixel, embedding hoặc AI vision. Đồng bộ graph/read model có độ trễ; không có giao dịch ACID chung cho PostgreSQL, MongoDB, MinIO và Neo4j.

## 6. DFD mức 2 — giỏ, đơn và thanh toán

![DFD mức 2 commerce](06_dfd_muc_2_commerce.png)

Phân rã `3.0` thành `3.1`–`3.6`. Giữ hàng bắt đầu khi thêm/sửa giỏ; checkout chốt các reservation hiện có tại từng owner. `commerce_operation` lưu request hash, tiến độ và kết quả để replay/recovery. Nếu thao tác nhiều site dở dang, worker tiếp tục hoặc bù trừ theo trạng thái đã lưu; hệ thống không sử dụng một giao dịch PostgreSQL toàn cục xuyên mọi site.

Nhánh PayPal mô tả chức năng tạo/capture riêng, không ép mọi đơn COD đi qua provider. Seller chỉ xử lý phần đơn mình sở hữu; trạng thái đơn tổng hợp từ các phần giao hàng. Các điều kiện chuyển trạng thái/hủy được kiểm tra trong source, không có nghĩa người mua/người bán có thể hủy ở mọi thời điểm.

## 7. DFD mức 2 — seeding, ETL và vận hành

![DFD mức 2 seed ETL](07_dfd_muc_2_seed_etl.png)

Phân rã `5.0` thành `5.1`–`5.6`. `database/seeding/` chứa profile/schema/manifest phiên bản hóa; `backend/seeding/` chứa bộ máy validate/generate/load. Hai thư mục là cấu hình và mã thực thi của cùng một pipeline. Logical key được gắn global ID qua ledger trước khi route tới bucket; replay cùng dataset không tạo một bộ ID mới. Binary media được kiểm tra checksum và tái sử dụng khi khớp.

ETL dùng chung JSON contract cho sáu read model: `product_details`, `order_snapshots`, `reviews`, `system_logs`, `violation_logs`, `contact_messages`. Bản chiếu giữ nguyên các trường do Mongo sở hữu. Bước vận hành `5.6` nhóm các lệnh độc lập để sơ đồ ở mức khái quát; không hàm ý mỗi lần seed tự động chạy backup, restore hoặc move bucket.

## 8. Kiến trúc tổng quát

![Kiến trúc tổng quát](08_kien_truc_tong_quat.png)

- Bucket là phân mảnh logic theo seller: `SHA-256("oldshop:seller:v1:{seller_id}")`, lấy 8 byte đầu theo unsigned big-endian rồi modulo 256. Core lưu ánh xạ bucket → owner và epoch; global ID không mã hóa site vật lý. Phân bố ban đầu A nhận 0–127, B nhận 128–255; C phục vụ mở rộng/di chuyển, không mặc định là replica.
- Owner giữ product, image references, reservation và stock ledger. Site còn có bản sao các bảng tham chiếu cần thiết như user/category; không vì vậy mà trở thành nguồn ghi chính cho tài khoản hoặc danh mục. Outbox/delivery và lease fencing hỗ trợ đồng bộ và chuyển quyền ghi.
- FDW mới là `postgres_fdw` kết hợp các view PostgreSQL owner hợp lệ thành `bucket_reporting.product`, dùng quyền đọc và kiểm tra mapping/lease/epoch/dataset. FDW này không query MongoDB/MinIO/Neo4j, không thay router checkout và không cung cấp snapshot giao dịch toàn cục. Module FDW v1 ở các lab cũ là luồng riêng.
- MongoDB, MinIO và Neo4j hiện dùng chung cho các owner. PostgreSQL là nguồn chính của nghiệp vụ giao dịch; MongoDB là nguồn chính của JSON mở rộng; MinIO là nguồn bytes; Neo4j là bản chiếu có thể xây lại. Mongo read model không mặc định là nguồn phục vụ mọi API.
- Hình tổng quát rút gọn các đường ACK/recovery để dễ đọc; DFD mức 2 mô tả chi tiết. `577xx` là port localhost được publish bởi cấu hình polyglot; kết nối giữa container dùng service name/port nội bộ. Hình không biểu diễn cluster HA hay replication tự động của các kho.

## 12. Sơ đồ phân tán A/VM B

![Phân tán A/VM B](12_phan_tan_ab.png)

Máy A giữ core, site A/C, ứng dụng, worker, MongoDB, MinIO và Neo4j. PostgreSQL site B chạy trong Ubuntu VM, được kết nối qua `192.168.56.101:57732` theo overlay hiện tại. `577xx` là cổng publish để quản trị; kết nối giữa container trên A dùng service name và cổng nội bộ.

Nét liền biểu diễn truy cập/định tuyến; nét đậm biểu diễn kết nối đến site B qua mạng; nét đứt biểu diễn luồng projection bất đồng bộ do worker xử lý. Worker đọc event qua các kết nối database, không có message broker riêng được thêm vào hình. ACK/recovery/cleanup được rút gọn. Site B lưu fragment khác A, không phải standby hoặc backup tự động của A. Byte media vẫn nằm trong MinIO ở A.

Nguồn: [Compose remote B](../../../deploy/docker-compose.polyglot.remote-b.yml), [Compose polyglot](../../../deploy/docker-compose.polyglot.yml), [vận hành A/B](../../HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md), [allocation](../../../backend/app/services/allocation.py), [projection](../../../backend/app/buckets/projection.py).

## 13. Phân mảnh ngang theo bucket

![Phân mảnh ngang theo bucket](13_phan_manh_ngang_bucket.png)

`PRODUCT_A/B/C` là ký hiệu cho các tập hàng có owner hiệu lực, không phải tên ba bảng mới. Bảng vật lý ở mỗi site vẫn là `product`. Hàm SHA-256 trên seller xác định bucket; bảng mapping tại core xác định site hiện hành. Dải A 0–127 và B 128–255 là phân công khởi tạo, không khẳng định còn nguyên sau move. C chỉ sở hữu những bucket đã được chuyển/gán đến C.

`product_image` và `stock_reservation` phụ thuộc product; `stock_operation` được mang theo khi chuyển bucket để giữ lịch sử/chống lặp thao tác tồn kho. Hợp đọc báo cáo qua FDW chỉ gồm owner view khớp identity/lease/epoch. Bản nguồn frozen còn giữ như shadow không được cộng vào kết quả hợp. Phân mảnh ngang theo hàng khác với partition HASH(order_id) trong một PostgreSQL database.

Nguồn: [contract bucket v2](../../../database/distributed/contracts/bucket-v2.json), [mapping khởi tạo](../../../backend/scripts/bucket_setup.py), [move bucket](../../../backend/scripts/move_bucket.py), [FDW](../../../backend/scripts/bucket_fdw.py).

## 14. Phân mảnh dọc user

![Phân mảnh dọc user](14_phan_manh_doc_user.png)

Migration 003 chia 20 cột user thành bốn nhóm trong cùng PostgreSQL database. `user_id` ở các bảng con vừa là PK vừa là FK đến core, ON DELETE CASCADE. `users_full` chọn lại 20 cột gốc từ INNER JOIN, là view đọc không có INSTEAD OF trigger ghi.

Mỗi core có tối đa một dòng ở từng bảng con, nhưng FK không buộc mọi core luôn có đủ con. Luồng tạo tài khoản phải ghi đủ trong transaction; thiếu một mảnh con khiến core đó không xuất hiện trong view INNER JOIN. Migration kiểm không mất dữ liệu bằng EXCEPT ALL hai chiều giữa dữ liệu trước tách và view sau tách. Nhóm cột hỗ trợ cách truy cập/phân quyền, không có nghĩa bốn nhóm đã được đặt trên bốn host.

Nguồn: [user baseline](../../../database/01_schema/users.sql), [migration phân mảnh dọc](../../../database/04_migrations/003_vertical_split.sql).

Xuất lại riêng từng hình, ví dụ:

```bash
python docs/diagram/polyglot/render.py --only 12 --date 29/11/2026
python docs/diagram/polyglot/render.py --only 13 --date 29/11/2026
python docs/diagram/polyglot/render.py --only 14 --date 29/11/2026
```

`--only` chọn theo tiền tố tên tệp; dùng đủ số hai chữ số để không chọn thêm các hình khác.

## Đối chiếu với source

| Nội dung | Nguồn chính |
|---|---|
| Thực thể và phân quyền | [models](../../../backend/app/models), [API dependencies](../../../backend/app/api/deps.py), [router](../../../backend/app/api/router.py) |
| Bucket/directory/lease/reservation/fulfillment | [SQL bucket](../../../database/distributed/bucket), [router và DB](../../../backend/app/buckets/db.py) |
| Catalogue, commerce, quyền xử lý đơn | [bucket API](../../../backend/app/buckets/api.py), [catalogue](../../../backend/app/buckets/catalogue.py), [commerce](../../../backend/app/buckets/commerce.py) |
| JSON và ETL | [document schemas](../../../backend/app/schemas/documents.py), [shared projection](../../../backend/etl/pipelines/documents.py), [bucket adapter](../../../backend/app/buckets/documents.py), [worker](../../../backend/app/buckets/projection.py) |
| Object storage và graph | [storage](../../../backend/app/services/storage.py), [Neo4j service](../../../backend/app/services/neo4j.py), [cleanup/heartbeat](../../../backend/app/buckets/maintenance.py) |
| Seeding | [cấu hình và assets](../../../database/seeding/README.md), [profile validation](../../../backend/seeding/config.py), [generator](../../../backend/seeding/generate.py), [loader](../../../backend/seeding/load.py) |
| FDW và indexes | [FDW](../../../backend/scripts/bucket_fdw.py), [index verification](../../../backend/scripts/bucket_indexes.py), [index catalog](../../../database/indexing/bucket.json) |
| Deployment / cách chạy | [compose polyglot](../../../deploy/docker-compose.polyglot.yml), [runbook](../../runbooks/polyglot.md) |
| Phạm vi kiểm chứng thực tế | [validation evidence](../../evidence/polyglot/validation.json), [kế hoạch hợp nhất](../../KE_HOACH_HOP_NHAT_BUCKET_V2_POLYGLOT_VA_SEEDING.md) |

## Chỉnh sửa và xuất lại

Sửa file `.mmd` tương ứng bằng trình hỗ trợ Mermaid. SVG/PNG được xuất từ chính file nguồn, không vẽ lại bằng tay. Bộ renderer dùng Mermaid JS và Chrome đã có cục bộ, không gọi dịch vụ vẽ sơ đồ bên ngoài:

```bash
python docs/diagram/polyglot/render.py --mermaid-js /duong/dan/mermaid.min.js
```

Máy hiện tại có bundle Mermaid trong bộ cài Antigravity nên có thể bỏ đối số `--mermaid-js`. Máy khác cần chỉ định bundle riêng, Chrome/Chromium và Pillow. Đây chỉ là công cụ xuất tài liệu, không phải dependency runtime của ứng dụng.
