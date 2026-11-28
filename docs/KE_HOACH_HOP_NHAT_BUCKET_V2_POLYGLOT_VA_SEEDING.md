# Kế hoạch hợp nhất bucket v2, polyglot storage và seeding

Ngày lập: **27/11/2026**, múi giờ Việt Nam.  
Trạng thái cập nhật: **đã triển khai source tích hợp và kiểm chứng trên target local riêng; chưa cutover legacy**.  
Kiến trúc đích: bucket v2 làm luồng ứng dụng chính; PostgreSQL core/site, MongoDB, MinIO và Neo4j cùng phục vụ một tập dữ liệu nghiệp vụ. FDW cung cấp lớp đọc hợp nhất có phạm vi rõ ràng.

## Tiến độ triển khai ngày 27/11/2026

Đầu ra vận hành: [runbook polyglot](runbooks/polyglot.md), [hợp đồng seeding](../database/seeding/README.md), [evidence đã lọc](evidence/polyglot/validation.json). Target mới ở cổng 57700/57780 và dùng image/volume/credential riêng; chưa sửa dữ liệu hoặc chuyển traffic của 58080/57600.

| Nhóm | Phần đã triển khai | Phạm vi còn cần nghiệm thu riêng |
|---|---|---|
| G0–G1 | Topology local, field ownership, profile/asset schema, registry, recipe version, dataset mới, golden hash v2, fingerprint storage và ledger/replay | Hai máy vật lý; mở rộng cấu hình scenario voucher/payment/report khi có yêu cầu dataset cụ thể |
| G2–G3 | MinIO xuyên suốt seed/upload/read/delete/import/backup; shared JSON mapping; sáu read model; ACK/revision, graph membership và tombstone | Triển khai vào dữ liệu thực phải audit lại và đối soát đầy đủ metadata nguồn |
| G4 | Regression reservation/saga/retry, move A–C–A, resume/replay, metadata race, log composite key và review delete | Chưa tiêm lỗi tại mọi phase seed ở quy mô lớn |
| G5 | Catalog bucket có snapshot/release binding, inventory/verify động theo site và Mongo/Neo4j, query plan local | Chưa chốt SLA hoặc benchmark đồng thời trước/sau trên tải production |
| G6 | FDW theo identity/lease/epoch, role app/reporting riêng, capability/heartbeat, lỗi dịch vụ, restore sang SQL/Mongo/MinIO riêng và rebuild graph generation khác | HA/failover, alert qua dịch vụ bên ngoài và nghiệm thu RPO/RTO production |
| G7 | Runner CI chạy local đạt; workflow CI và runbook được bổ sung; regression legacy giữ riêng | Chưa chạy GitHub Actions remote, chưa xử lý vi phạm nghiệp vụ legacy hoặc cutover thật |

Các checkbox bên dưới giữ vai trò checklist nghiệm thu **toàn bộ phạm vi**, không mặc nhiên được đánh dấu hoàn tất chỉ vì đã có source hoặc test local. Số lượng dữ liệu tổng sau integration test có thêm fixture; manifest vẫn phân biệt đúng các ID thuộc seed.

## 1. Kết luận và phạm vi bằng chứng

Dự án đã có nhiều thành phần tích hợp và cơ chế bảo vệ dữ liệu, nhưng chưa có một triển khai duy nhất bao phủ tất cả chúng. Hai giao diện 58080 và 57600 đang gắn với hai stack, kho dữ liệu, volume media và worker khác nhau. Lab FDW là một nhánh riêng.

Ở lần kiểm tra runtime trong phiên rà soát ngày 27/11/2026, các container OldShop trên Docker context `default` đều ở trạng thái dừng; hai cổng frontend không kết nối được. Cấu hình container đã triển khai xác nhận legacy dùng MinIO, bucket A/B dùng media local và kết nối site B tại địa chỉ máy khác. Chưa kiểm chứng được dữ liệu sống hoặc tính sẵn sàng của máy B. MinIO độc lập ở 9090/9091 không phải bằng chứng MinIO của OldShop đang hoạt động.

Kết quả kiểm tra tĩnh và chạy generator trong phiên này:

| Kiểm tra | Kết quả | Giới hạn |
|---|---|---|
| Index catalog | `index-v2-fragmentation`: 99 index PostgreSQL, 19 index MongoDB; schema, snapshot và binding/checksum migration khớp | Chưa đối chiếu index đang tồn tại trong DB |
| Allocation contract | `bucket-v2`, 256 bucket; test vector hash khớp | Chưa đối chiếu toàn bộ mapping/lease runtime |
| `contract-small`, scale 1 | Sinh lặp lại giống nhau; business validator đạt; 12 user, 24 product, 48 image, 12 order, 5 review | Chạy trong bộ nhớ, chưa nạp database |
| `demo-v2`, scale 1 | Sinh lặp lại giống nhau; business validator đạt; 40 user, 1.000 product, 2.000 image, 120 order, 56 review | Không phải nghiệm thu integration |
| `benchmark-v2`, scale 2 | Sinh lặp lại giống nhau; business validator đạt; 40 user, 2.000 product, 4.000 image, 240 order, 113 review | Không phải kết quả benchmark tải |

Hash `demo-v2` hiện tại: `317901cdd82e003a99b8e136928f863e5505f67a19166abe1bc2ad91223fecf4`. Giữ baseline này để phát hiện thay đổi ngoài ý muốn.

### 1.1. Seeding đã thống nhất đến đâu?

Hai vị trí sau **đã có liên kết thực**, không phải hai bộ seed độc lập:

- [`backend/seeding/generate.py`](../backend/seeding/generate.py) là bộ sinh; đọc trực tiếp profile từ `DATABASE_SRC/seeding/datasets/<profile>.json`.
- [`database/seeding/datasets/`](../database/seeding/datasets/) chứa cấu hình dataset: version, dataset ID, random seed, reference time và số lượng cơ bản.
- [`backend/seeding/load.py`](../backend/seeding/load.py) lập plan, bind logical ID sang global ID, chọn owner bằng allocator rồi nạp core/site và projection.
- [`backend/seeding/manifest.py`](../backend/seeding/manifest.py), [`verify_seed.py`](../backend/scripts/verify_seed.py) và ledger SQL ghi nhận/kiểm chứng lần nạp.

Tách **mã thực thi ở backend** và **hợp đồng/cấu hình ở database** là phù hợp. Việc cần làm là hoàn thiện hợp đồng và vòng đời seed, không chỉ di chuyển các file về cùng thư mục.

Các khoảng trống thực tế:

1. Profile được đọc như JSON thông thường; chưa có model/schema cấu hình riêng để kiểm kiểu, miền giá trị, field lạ và quan hệ số lượng ngay từ đầu.
2. Danh sách profile được lặp trong CLI và generator. Thêm dataset phải sửa nhiều nơi; cần một cơ chế registry/discovery được kiểm soát.
3. Category, hai ảnh mỗi product, phân bố trạng thái, giá, lượng tồn, cách chọn seller/buyer, payment scenario và nội dung metadata còn nằm trong Python. JSON hiện là tham số số lượng, chưa mô tả đầy đủ kịch bản dataset.
4. Các quy tắc nghiệp vụ bất biến nên tiếp tục nằm trong code/validator dùng chung. Chỉ đưa những tham số cần thay đổi theo dataset vào cấu hình; không biến toàn bộ business logic thành JSON.
5. Generator bucket hiện chỉ sinh ảnh JPEG từ asset legacy; chưa có danh mục video và kịch bản liên kết video trong dataset mới.
6. Loader seed ghi ảnh vào `MEDIA_DIR`; verifier kiểm `is_file()` trên filesystem. Hai bước chưa dùng cùng abstraction storage để chạy trọn vẹn trên MinIO.
7. Manifest có image checksum nhưng verifier hiện chưa đối chiếu byte/hash đầy đủ cho media và nội dung projection; graph verification chủ yếu đối chiếu tập product/image ID.
8. Dataset hash đã giúp từ chối nội dung thay đổi, nhưng manifest chưa ghi rõ phiên bản recipe/generator và asset manifest như các provenance riêng để chẩn đoán khác biệt.
9. Asset vẫn nằm trong `database/03_seeds/...`, dùng chung với legacy. Danh sách JPEG được glob/sort nên thêm hoặc đổi asset có thể đổi kết quả generator; cần asset manifest có phiên bản.
10. Luồng legacy `init_db`/`init.sql` vẫn nạp SQL seed riêng. Cần phân biệt rõ bootstrap schema, seed tham chiếu và seed nghiệp vụ của từng chế độ; không nạp cả hai vào cùng target.

## 2. Mục tiêu và nguyên tắc

### 2.1. Mục tiêu nghiệm thu

- Một frontend/API bucket phục vụ dữ liệu từ core/site, Mongo, MinIO và Neo4j theo cùng identity/contract.
- Seed từ target trống tạo được dữ liệu liên kết đúng trên mọi kho; có plan, apply, resume, manifest và verify.
- Truy vấn catalogue, metadata, ảnh/video, tìm ảnh, related products và checkout nhiều seller hoạt động trong cùng môi trường.
- Có inventory/index verification, đối soát projection, quan sát lỗi, backup/restore và migration/cutover có thể diễn tập.
- FDW đọc đúng dữ liệu owner hiện hành, phục vụ các truy vấn báo cáo/đối soát được xác định trước.

### 2.2. Nguyên tắc bắt buộc

- Không sửa nội dung dataset đã đóng băng như `demo-v2`; scenario/content mới dùng dataset version/namespace mới. Không chỉnh lịch sử SQL migration hoặc snapshot đã áp dụng.
- Giữ nguyên hash allocation và 256 bucket trong contract v2. Thêm site đổi mapping/epoch qua move, không đổi modulus theo số server.
- ID nghiệp vụ và object key ổn định khi di chuyển bucket. Tính owner theo global seller ID sau bước bind, không theo logical ID của generator.
- Seed replay phát hiện drift, giữ ID và metadata người dùng; không reset tồn kho/đơn đang hoạt động để ép seed thành công.
- Seed dữ liệu demo và import dữ liệu legacy là hai quy trình riêng; import dùng target riêng, không trộn vào demo đã nạp.
- Trước cutover, thực hiện thay đổi trên target kiểm thử riêng và giữ nguồn cũ. Kế hoạch này không tự khởi động dịch vụ, chạy migration hoặc chuyển traffic.
- Mọi kết quả phân biệt rõ: kiểm tra source, kiểm tra trong bộ nhớ, integration local, hai máy và tải đồng thời.

## 3. Kiến trúc và quyền sở hữu dữ liệu

```mermaid
flowchart TD
    UI[Frontend bucket] --> API[FastAPI]
    API --> CORE[(PostgreSQL core)]
    CORE --> ROUTE[Directory / bucket mapping / epoch]
    ROUTE --> A[(Owner site A)]
    ROUTE --> B[(Owner site B)]
    ROUTE -. mở rộng .-> C[(Owner site C)]
    API --> MONGO[(MongoDB metadata)]
    API --> MINIO[(MinIO ảnh / video)]
    CORE --> WORKER[Outbox / projection worker]
    A --> WORKER
    B --> WORKER
    WORKER --> MONGO
    MONGO --> PENDING[Metadata revision / pending]
    PENDING --> WORKER
    WORKER --> GRAPH[(Neo4j projection)]
    API --> GRAPH
    REPORT[Lớp báo cáo / đối soát qua FDW] --> CORE
    REPORT --> A
    REPORT --> B
```

Sơ đồ FDW là kiến trúc đề xuất, không mô tả các view đang tồn tại. Vị trí hosting lớp báo cáo được chốt ở G0.

| Dữ liệu | Nơi có thẩm quyền | Quy tắc |
|---|---|---|
| Identity, role, ví, reference, order/payment/review | PostgreSQL core | Site chỉ nhận reference tối thiểu; không sao chép secret |
| Directory, allocator, bucket map, epoch | PostgreSQL core | Định tuyến qua contract/lease, từ chối owner hoặc epoch sai |
| Product, tồn kho, image membership, reservation | PostgreSQL owner site | Một owner có quyền ghi; ledger hỗ trợ retry và phục hồi |
| Attributes, tags, caption/description ảnh | MongoDB | Revision nguyên tử; SQL projection giữ nguyên trường Mongo sở hữu |
| Byte ảnh/video | MinIO | Private bucket; ứng dụng phục vụ qua `/media`; object key không chứa vị trí site |
| Graph và full-text index | Neo4j | Dựng lại được; SQL/Mongo kiểm lại visibility/membership trước trả kết quả |
| Global views | FDW/reporting | Chỉ đọc; không tạo nguồn ghi hay bản tồn kho độc lập |

Giữ ngữ nghĩa nhất quán theo từng luồng: giao dịch SQL tại owner/core và saga nhiều site; projection Mongo/Neo4j có eventual consistency. Không cam kết mọi kho cùng cập nhật nguyên tử. FDW không tự replication hay tạo snapshot giao dịch toàn hệ.

## 4. Danh sách vấn đề và ưu tiên

P0 là điều kiện cần trước cutover; P1 là hoàn thiện nghiệm thu/tối ưu có bằng chứng; P2 là mở rộng sau baseline.

| ID | Ưu tiên | Vấn đề hiện tại | Kết quả cần có |
|---|---|---|---|
| SYS-01 | P0 | Nhiều stack/endpoint, chưa có target thống nhất | Một topology bucket chính, inventory endpoint/volume/identity rõ ràng |
| SEED-01 | P0 | Hợp đồng profile/recipe/asset chưa đầy đủ | Profile schema, recipe version, asset manifest và registry dùng chung |
| SEED-02 | P0 | Loader/verifier media chỉ dùng local; thiếu video | Seed/verify dùng storage abstraction, ảnh/video có checksum |
| SEED-03 | P0 | Manifest/verification chưa bao phủ nội dung mọi kho | Báo cáo reconciliation SQL–Mongo–object–graph, bảo vệ replay/resume |
| DATA-01 | P0 | Mapping JSON legacy và bucket chưa ngang nhau | Contract field/type/time/unit và mapping chuẩn hóa duy nhất theo semantics |
| STORAGE-01 | P0 | Bucket Compose chưa có luồng MinIO hoàn chỉnh | Provisioning, upload/read/delete, import và backup MinIO được kiểm chứng |
| ETL-01 | P0 | Bucket worker chưa populate đầy đủ read model legacy | Quyết định collection cần giữ và delivery/reconcile cho từng đích |
| TX-01 | P0 | Giao dịch core/site cần nghiệm thu chung sau tích hợp | Reservation, idempotency, saga, compensation/recovery không bán vượt tồn |
| MIG-01 | P0 | Chưa cutover; nguồn legacy có lỗi từng được ghi nhận | Audit mới, import có kiểm chứng, kế hoạch switch và rollback |
| OPS-01 | P0 | Chưa có restore toàn bộ nguồn được kiểm chứng cho MinIO target | Backup đồng bộ thời điểm nghiệp vụ, restore rồi rebuild graph |
| INDEX-01 | P1 | Catalog/scopes chưa bao phủ inventory bucket/graph | Index inventory theo engine/site và đo query trước/sau |
| FDW-01 | P1 | View/contract FDW cũ khác bucket v2 | View đọc mới tôn trọng owner/mapping, không đọc retained shadow |
| OBS-01 | P0/P1 | Readiness chưa phản ánh graph/worker lag | Health theo capability, heartbeat, backlog/dead letter và cảnh báo |
| TEST-01 | P0 | Có test riêng nhưng chưa có nghiệm thu chung mọi kho | Integration + failure/recovery trong topology mới, CI không skip nhầm |
| HA-01 | P2 | Sharding chưa cung cấp HA core/site/storage | Quyết định RPO/RTO và thiết kế replication/failover riêng |

Bằng chứng code chính: [Compose legacy](../deploy/docker-compose.distributed.yml), [Compose bucket A/B](../deploy/docker-compose.bucket-ab-a.yml), [projection](../backend/app/buckets/projection.py), [document models](../backend/app/schemas/documents.py), [storage](../backend/app/services/storage.py), [index scopes](../database/indexing/scopes.json), [Neo4j schema](../database/neo4j/001_schema.cypher), [FDW cũ](../database/distributed/04_fdw.sql), [readiness](../backend/app/main.py).

## 5. Kế hoạch thực hiện theo cổng nghiệm thu

Thứ tự phụ thuộc chính: **G0 → G1 → G2 → G3 → G4 → G5 → G6 → G7**. Ở G0 lập workload/index baseline để G5 có số đo trước thay đổi. Mỗi cổng phải có evidence đạt trước khi bước phụ thuộc tiếp tục.

### G0 — Chốt baseline, topology và hợp đồng dữ liệu

Công việc:

- [ ] Kiểm kê cấu hình thực của core/A/B, Mongo, MinIO, Neo4j, worker, frontend; xác minh kết nối B mà không suy từ tài liệu cũ.
- [ ] Chọn target tích hợp riêng, namespace/credential/volume không lẫn legacy; ghi ma trận endpoint và identity.
- [ ] Chốt quyền sở hữu field, schema/version, timezone UTC và presentation timezone, tiền VND, dimensions/condition, null/deleted state.
- [ ] Chốt collection Mongo nào cần cập nhật: sáu read model là yêu cầu nếu tiếp tục dùng chúng; collection bị loại phải có lý do và xử lý caller phụ thuộc.
- [ ] Chốt workload cần đo: product theo ID/seller/category, filter/sort/page, metadata, graph image search, report FDW, stock/checkout.
- [ ] Chốt FDW chỉ đọc và nơi đặt reporting hub. Nếu dùng core làm hub cần đo tác động; báo cáo liên site không được giữ tải dài trên luồng checkout.
- [ ] Chốt scope baseline: tích hợp và phục hồi trước; HA/auto-rebalance không mặc nhiên thuộc lần này.

Nghiệm thu: có topology, data contract, collection matrix, query matrix và danh sách trạng thái chưa kiểm chứng. Không có hai nơi cùng được coi là nguồn ghi tồn kho.

### G1 — Hoàn thiện hợp đồng seeding và dataset mới

Công việc:

- [ ] Giữ `backend/seeding` là code, `database/seeding` là cấu hình/schema/asset manifest. Ghi rõ trách nhiệm từng lớp trong README của seeding.
- [ ] Thêm schema/model profile: version, dataset ID, recipe version, random seed, reference time có timezone, counts, scale policy và scenario được hỗ trợ; từ chối field lạ/cấu hình không hợp lệ trước khi ghi.
- [ ] Dùng một registry profile chung cho CLI, generator và verifier; kiểm soát tên/đường dẫn profile, không nhận đường dẫn tùy ý từ input.
- [ ] Đưa tham số scenario vào profile khi cần: trạng thái product/order, seller skew, metadata coverage, số ảnh/video, payment/voucher/report scenario. Giữ thuật toán nghiệp vụ và invariants trong code dùng chung.
- [ ] Tạo dataset version mới, ví dụ `demo-v3-polyglot`; tên cuối cùng ghi trong contract. Giữ generator compatibility cho v2 để baseline đã đóng băng sinh lại cùng hash.
- [ ] Tạo asset manifest có version: logical asset ID, nguồn/license hoặc provenance, MIME, kích thước, checksum; video có duration/đặc tính cần kiểm tra. Không phụ thuộc danh sách glob thay đổi ngầm.
- [ ] Ghi recipe/generator provenance, schema/contract digest, asset-manifest digest, seed/scale/reference time vào plan và manifest; không đưa secret vào artifact.
- [ ] Dùng cùng allocator/owner resolver sau bind ID. Manifest ghi phân bố thực theo seller/bucket/site; không ép A/B bằng số product khi chưa có mục tiêu tải.
- [ ] Tách seed reference khỏi seed nghiệp vụ. Startup ứng dụng không tự nạp demo; chạy seed qua CLI tường minh. Legacy SQL seed chỉ dùng trong chế độ legacy/test phù hợp.

Nghiệm thu:

- Cùng profile/recipe/assets/scale cho cùng logical dataset và hash; ID runtime được giữ bằng ledger khi replay.
- Cấu hình không hợp lệ, asset thiếu/sai checksum và dataset namespace khác nội dung bị từ chối rõ ràng.
- Thêm profile mới không phải sửa nhiều allowlist; dataset v2 vẫn giữ hash cũ.
- Có scenario ảnh/video, seller ở nhiều bucket/site, đơn nhiều seller, thiếu metadata, trạng thái công khai/ẩn/xóa và dữ liệu truy vấn có đáp án đã biết.
- Không mặc định cho phép scale thay đổi nội dung trong một namespace đã nạp; profile benchmark lớn dùng target/namespace phù hợp.

### G2 — Tích hợp MinIO xuyên suốt và seed media

Công việc:

- [ ] Bổ sung MinIO/init vào topology bucket, network/health/credential ứng dụng; bucket private, quyền tách khỏi tài khoản quản trị.
- [ ] Dùng storage interface cho loader, verifier, upload, migration và backup; bỏ giả định object phải tồn tại dưới `MEDIA_DIR`.
- [ ] Chốt object key và chính sách chia sẻ object giữa nhiều image ID. Không xóa binary dùng chung khi chỉ bỏ một quan hệ ảnh.
- [ ] Seed ảnh/video từ asset manifest: kiểm tồn tại/hash, upload khi thiếu, báo xung đột nội dung thay vì ghi đè; lưu MIME/size/reference tương ứng.
- [ ] Giữ đường `/media/...`; kiểm GET/HEAD/Range MP4, quyền truy cập và lỗi storage. Không lưu signed URL hết hạn làm khóa bền vững.
- [ ] Thiết kế deletion queue theo owner site, retry/idempotency và kiểm reference trên toàn phạm vi có thể chia sẻ object; worker bucket phải thực sự consume cleanup.
- [ ] Chuyển object local sang MinIO trên target thử, kiểm checksum trước khi đổi storage flag. Backup/restore bao gồm byte object và metadata cần thiết.

Nghiệm thu: seed và upload qua cùng ứng dụng trả được ảnh/video từ MinIO; object thiếu/sai hash được phát hiện; retry không nhân đôi hoặc ghi đè; mất MinIO trả trạng thái lỗi đúng; bỏ reference không làm hỏng object còn được dùng.

### G3 — Thống nhất JSON và pipeline Mongo/Neo4j

Công việc:

- [ ] Chuẩn hóa mapping product: dimensions, condition/warranty, video, object reference và timestamp/provenance; giải quyết việc bucket hiện để `dimensions`/`condition` mặc định null.
- [ ] Dẫn xuất BSON validator từ model nguồn; cập nhật schema bằng migration/provisioning có kiểm tra dữ liệu cũ, không chỉ đổi file tài liệu.
- [ ] Với read model giữ lại ở G0, bổ sung nguồn core/site, mapping và delivery tương ứng. Không ACK thành công cho target/entity chưa thực hiện projection cần thiết.
- [ ] Giữ partial upsert cho trường SQL sở hữu, revision/pending cho Mongo sở hữu và ACK độc lập cho từng đích.
- [ ] Đồng bộ create/update/delete/visibility; kiểm metadata bị clear, ảnh bị gỡ, seller/category bị vô hiệu hóa và event đến lặp/khác thứ tự.
- [ ] Bổ sung reconciliation nội dung và revision, retry/dead letter có thông tin nguyên nhân; giữ generation rebuild graph và kiểm namespace/installation.
- [ ] Chốt điều kiện degraded: graph lỗi ảnh hưởng tính năng graph; dữ liệu projection không được quyết định tồn kho/giá hiện hành.

Nghiệm thu: SQL/Mongo/object/graph khớp theo các invariant đã chốt; replay không mất annotation; metadata mới/clear/delete được phản ánh; projection có thể rebuild từ nguồn; backlog không có lỗi chưa được phân loại trước gate tiếp theo.

### G4 — Nghiệm thu giao dịch nhiều bucket và vòng đời seed

Công việc:

- [ ] Kiểm reservation, TTL, idempotency key/body, stock ledger, saga/compensation và recovery sau crash/lost ACK.
- [ ] Kiểm đơn nhiều seller/site, hủy một phần theo fulfillment và retry; không trừ/trả tồn hai lần.
- [ ] Kiểm pause/resume seed tại từng phase, đặc biệt sau SQL và trước upload/projection; manifest chỉ đánh dấu đạt sau verify.
- [ ] Kiểm replay sau user sửa metadata; sau giao dịch mới seed phải báo drift phù hợp thay vì khôi phục tồn ban đầu.
- [ ] Nâng verifier: membership/ID, ownership/epoch, stock/order invariants, object byte/hash/MIME/size, field Mongo và node/edge/revision graph.
- [ ] Phân biệt verify baseline seed bất biến với verify sức khỏe dữ liệu đang giao dịch. Không yêu cầu tồn kho hiện tại bằng tồn seed sau khi đã mua hàng.
- [ ] Dùng logical key/manifest để chọn sản phẩm và expected query, không cố định global ID như `100008` trong kịch bản cho mọi target.
- [ ] Chứng minh move A → C → A giữ ID, object reference và dữ liệu mới phát sinh; retained shadow không tham gia reconstruction owner hiện hành.

Nghiệm thu: có evidence liên kết một run ID với manifest và kết quả SQL/Mongo/MinIO/Neo4j; mất kết nối/retry không nhân đôi entity hoặc stock operation; không bán vượt tồn.

### G5 — Rà soát indexing theo workload

Công việc:

- [ ] Kiểm kê index thực tại core và từng site active, Mongo và Neo4j; phân biệt application index, constraint index và index vận hành.
- [ ] Mở rộng phạm vi verify: không giả định chỉ commerce/A/B; phát hiện site mới từ registry và xác minh identity/contract.
- [ ] Giữ source khai báo phù hợp từng engine: PostgreSQL/Mongo catalog và migration; Neo4j Cypher; bổ sung inventory tổng hợp thay vì bắt mọi engine cùng một cú pháp JSON.
- [ ] Đưa index bucket/worker và `graph_metadata_pending` vào phạm vi quản lý/verify có version; không âm thầm drop index ngoài catalog cũ.
- [ ] Chọn key order, partial predicate, covering khi có lợi và phương thức B-tree/GIN/trigram/full-text theo filter/JOIN/sort/page thực tế; xem xét hỗ trợ bucket routing khi query plan cho thấy cần.
- [ ] Với Mongo, đánh giá compound/multikey/wildcard/text và write cost; với Neo4j kiểm constraint, full-text index, analyzer và Cypher plan.
- [ ] Đo baseline/sau thay đổi cùng dataset, quy mô, cache condition và workload: latency/phân vị, rows scanned, plan, write cost và dung lượng. Ghi rõ tuần tự hay đồng thời.
- [ ] Tạo migration additive có kiểm tra drift; gỡ index chỉ sau khi chứng minh dư thừa và có rollback. Chọn ngưỡng nghiệm thu hiệu năng từ baseline, trước khi tối ưu.

Nghiệm thu: mỗi index mới có truy vấn cần phục vụ và số đo; query plan dùng được khi phù hợp. Không yêu cầu planner bắt buộc dùng index với bảng nhỏ; không tạo index trên mọi field chỉ vì field tồn tại.

### G6 — FDW đọc hợp nhất và vận hành/khôi phục

Công việc FDW:

- [ ] Xác định báo cáo/đối soát cần đọc core/site và contract đầu ra; không tái dùng nguyên xi các view parity v1.
- [ ] Dùng tài khoản chỉ đọc, timeout và projection field tối thiểu; giữ secret ngoài SQL artifact/log.
- [ ] View toàn cục chọn đúng owner bằng mapping và lease/epoch active; loại staging/frozen shadow để không nhân đôi sau move.
- [ ] Quy định hành vi khi site mất kết nối hoặc mapping đang chuyển: báo lỗi hoặc trả partial có nhãn rõ; không trả complete âm thầm.
- [ ] Đo filter/aggregation pushdown, network và cross-site join; không route ghi tồn kho/checkout qua lớp reporting.
- [ ] Báo cáo cần số liệu nhất quán nhiều site phải dùng cửa sổ bảo trì/snapshot nghiệp vụ hoặc read model có watermark được thiết kế riêng. FDW đơn lẻ không cam kết global snapshot.

Công việc vận hành:

- [ ] Có liveness, readiness theo capability, graph generation/status, worker heartbeat, pending/dead count, oldest event và metadata lag.
- [ ] Định nghĩa ngưỡng cảnh báo/freshness; readiness không che việc tính năng graph mất khả dụng và không bắt mọi chức năng SQL dừng chỉ vì graph lỗi.
- [ ] Phân quyền migration, application, reporting và backup; credential mới không ghi vào manifest/report.
- [ ] Backup core, mọi owner site, Mongo và MinIO trong cửa sổ nhất quán nghiệp vụ; restore vào đích khác, kiểm hash/count/object rồi rebuild graph.
- [ ] Diễn tập mất site B, worker, Mongo, MinIO, Neo4j và core; ghi rõ phần nào còn phục vụ, cách retry và mục tiêu RPO/RTO thực đo.

Nghiệm thu: FDW trả đúng reconstruction trước/sau move; mất site được biểu diễn đúng; restore toàn bộ target đạt invariant và object checksum; không suy HA từ việc có nhiều container/site.

### G7 — CI, migration legacy và cutover

Công việc:

- [ ] CI có job bucket integration với MinIO/Neo4j/Mongo/core/A/B; dùng dataset nhỏ và báo rõ số test pass/skip. Test bắt buộc không được bị skip do `BUCKET_MODE=false`.
- [ ] Giữ regression legacy trong môi trường riêng để bảo đảm chế độ cũ còn hoạt động khi cần rollback trước cutover.
- [ ] Kiểm kê lại nguồn legacy. Báo cáo 17/11/2026 ghi 30 contact–buyer mismatch và 5 transaction status ngoài miền; đây chỉ là đầu vào điều tra, không coi là số hiện tại.
- [ ] Lập phương án sửa/loại/quarantine từng vi phạm có căn cứ nghiệp vụ. Không gán ngẫu nhiên buyer/contact hoặc ép status để importer chạy qua.
- [ ] Diễn tập import vào target trống, giữ global ID, metadata người dùng và object key; stock lịch sử thiếu reservation phải reconciliation trước khi cho hủy.
- [ ] Đóng writer nguồn trong cửa sổ cutover, lập plan cuối, import/reconcile, backup, chạy smoke test và kiểm mọi gate trước chuyển endpoint/traffic.
- [ ] Kế hoạch rollback phân biệt trước/sau ghi mới tại đích. Sau ghi mới cần đối soát/hợp nhất; không restore snapshot cũ đè mất giao dịch mới.
- [ ] Cập nhật một runbook chính: khởi động hai máy, seed mới/resume, import, verify, failure, backup/restore và demo. Tài liệu cũ gắn nhãn legacy/lịch sử.

Nghiệm thu: một giao diện bucket phục vụ toàn bộ scenario yêu cầu; pipeline CI đạt; cutover rehearsal có evidence; nguồn được giữ theo chính sách retention đã chốt.

## 6. Ma trận nghiệm thu xuyên suốt

| Scenario | Điều phải chứng minh | Evidence tối thiểu |
|---|---|---|
| Seed target trống | Đúng identity, ID/reference, owner, stock và projection | Plan/run ID, manifest, verify report |
| Resume/replay | Không nhân đôi, không ghi đè user metadata; drift có thông báo | Count/hash/ID trước–sau và lỗi được tiêm |
| Ảnh/video MinIO | Byte/hash/MIME/size đúng; GET/HEAD/Range hoạt động | Object manifest và HTTP assertions |
| JSON update | Mapping chuẩn, schema hợp lệ, field ownership/revision đúng | So sánh SQL–Mongo và validator results |
| Graph search/related | Kết quả theo caption/description/quan hệ đúng; kiểm lại visibility | Expected queries từ manifest và API assertions |
| Checkout nhiều site | Không oversell, không stock operation lặp; recover được | Reservation/operation ledger và invariant stock |
| Delete/cleanup | Không trả ảnh đã gỡ; object dùng chung còn nguyên; retry được | Membership, projection và object assertions |
| Bucket move | ID/object key giữ nguyên; epoch cũ bị chặn; view không nhân đôi | Move report và reconstruction trước–sau |
| FDW outage | Không báo complete khi site thiếu; query timeout có giới hạn | Report/API response và duration |
| Indexing | Khai báo/DB khớp; hiệu quả đo được theo workload | Inventory, explain và benchmark trước–sau |
| Restore | Nguồn nghiệp vụ/object khôi phục đúng; graph dựng lại được | SQL/Mongo hash, MinIO checksum, graph/API checks |
| Hai máy A/B | Kết nối/định tuyến thật và hành vi khi mất B | Endpoint inventory, logs và failure/recovery report |

## 7. Sản phẩm bàn giao và điều kiện hoàn thành

Các tài liệu/artifact dưới đây là **đầu ra cần tạo trong quá trình triển khai**, chưa có nghĩa chúng đã tồn tại:

1. Topology/env mẫu cho bucket tích hợp MinIO và hướng dẫn hai máy; secret dùng env/local secret store.
2. Data contract và collection/ownership matrix; schema/migration có version.
3. Seed profile schema, registry, recipe/asset manifest và dataset mới; CLI plan/apply/resume/manifest/verify nhất quán.
4. Projection/cleanup/reconcile hỗ trợ mọi nguồn/đích đã chọn, cùng báo cáo revision/backlog.
5. Index inventory/verify và kết quả đo workload; FDW read contract và view mới.
6. Integration/failure/recovery tests trong CI; backup/restore và migration rehearsal reports.
7. Runbook chính và hồ sơ cutover/rollback; ghi rõ giới hạn HA và tải chưa được nghiệm thu.

Hoàn thành khi các gate G0–G7 và scenario bắt buộc đều có evidence đạt; mọi sai lệch dữ liệu được xử lý hoặc chấp nhận có lý do/phạm vi rõ. Việc chỉ mở được frontend, có collection/index hoặc chạy xong seed chưa đủ để kết luận toàn hệ thống nhất quán.

## 8. Tài liệu và mã nguồn liên quan

- [Báo cáo triển khai bucket/site/Neo4j ngày 17/11](BAO_CAO_TRIEN_KHAI_BUCKET_SITE_NEO4J.md).
- [Kế hoạch bucket/site/Neo4j trước đây](KE_HOACH_TAI_CAU_TRUC_SEEDING_BUCKET_SITE_NEO4J.md): giữ làm lịch sử thiết kế và bằng chứng phần đã có.
- [Runbook bucket hiện tại](runbooks/bucket_site_neo4j.md).
- [Hướng dẫn hai máy và giới hạn tích hợp hiện tại](HUONG_DAN_KHOI_DONG_TRIEN_KHAI_2_MAY_VA_DEMO_TOAN_BO.md).
- [Seed generator](../backend/seeding/generate.py), [validator](../backend/seeding/validate.py), [loader](../backend/seeding/load.py), [manifest](../backend/seeding/manifest.py), [verifier](../backend/scripts/verify_seed.py).
- [Legacy bootstrap](../backend/scripts/init_db.py), [SQL init/seed](../database/init.sql), [bucket bootstrap](../backend/scripts/bucket_setup.py).
- [Allocation contract](../database/distributed/contracts/bucket-v2.json), [allocator](../backend/app/services/allocation.py), [bucket SQL](../database/distributed/bucket/).

Kế hoạch này bổ sung phần hợp nhất còn thiếu, không coi toàn bộ chức năng bucket đã triển khai là phải viết lại.
