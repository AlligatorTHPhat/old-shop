# Hợp đồng seeding bucket

`database/seeding` chứa profile, JSON schema và danh mục asset. `backend/seeding` chứa bộ sinh, validator, loader và manifest. Hai thư mục là hai lớp của cùng một pipeline; generator đọc profile trực tiếp qua registry trong `seeding.config`.

## Dataset

| Profile | Recipe | Mục đích |
|---|---|---|
| `contract-small` | `legacy-v2` | Regression hợp đồng v2 |
| `demo-v2` | `legacy-v2` | Baseline đã đóng băng |
| `benchmark-v2` | `legacy-v2` | Tăng quy mô trong target/namespace riêng |
| `contract-polyglot` | `polyglot-v1` | Integration nhỏ: 24 product, 48 image, 4 liên kết video |
| `demo-v3-polyglot` | `polyglot-v1` | Demo tích hợp: 1.000 product, 2.000 image, 12 liên kết video |

Registry lấy tên file trong `datasets/`; CLI và generator dùng cùng registry. Profile được kiểm bằng `SeedProfile` và schema [`profile.schema.json`](profile.schema.json): field lạ, kiểu sai, timezone thiếu, seller vượt số customer hoặc scale ngoài policy đều bị từ chối.

Các quy tắc nghiệp vụ nằm trong recipe/validator: buyer khác seller, tổng tiền khớp, tồn kho đối soát được, review gắn với đơn đã giao. Recipe v2 giữ nguyên để tái tạo hash cũ. Recipe polyglot bổ sung số ảnh cấu hình được, video, dimensions/warranty và asset provenance. Không chuyển toàn bộ business logic thành cấu hình JSON.

Asset polyglot được chọn theo danh sách có phiên bản tại [`assets/polyglot-v1.json`](assets/polyglot-v1.json), được kiểm bằng [`assets.schema.json`](assets.schema.json). Generator kiểm đường dẫn trong `database/`, kiểu asset, size và SHA-256 trước khi tạo plan. Thêm asset vào thư mục legacy không tự thay danh sách asset của recipe polyglot.

## Vòng đời

1. `bucket_setup` tạo schema/reference contract và binding site–core; không nạp demo.
2. `seed plan` kiểm profile/assets, đọc fingerprint SQL/Mongo/graph/storage và tạo plan.
3. `seed apply` bind logical ID sang global ID qua ledger, rồi dùng global seller ID để chọn owner.
4. Loader nạp core/site, media qua storage interface, Mongo/Neo4j projection và verify.
5. `seed resume` tiếp tục từ run đã lưu; `seed manifest` đọc kết quả đã xác minh.

Ví dụ CLI và cấu hình đầy đủ nằm trong [runbook polyglot](../../docs/runbooks/polyglot.md).

Plan ghi nhận endpoint/storage backend và bucket, không chứa mật khẩu. Đổi mapping, installation, schema extension, graph generation hoặc đích storage yêu cầu plan mới. Plan mới có thể dùng lại run cũ nếu dataset content hash không đổi.

## Replay và drift

- Cùng profile/recipe/assets/scale sinh cùng logical dataset và hash.
- Cùng dataset đã nạp dùng lại global ID từ `seed_entities`; không hứa cùng global ID giữa hai installation độc lập.
- Media đã có phải đúng checksum; không ghi đè key có byte khác.
- SQL seed kiểm drift thay vì reset dữ liệu đang giao dịch. Mongo annotation người dùng sửa được giữ bằng revision/provenance.
- Đổi nội dung dataset đã đóng băng hoặc scale trong cùng namespace bị từ chối. Tạo version/target mới cho nội dung mới.
- `verify_seed` kiểm nguồn hiện tại và projection; không yêu cầu tồn kho sau giao dịch phải bằng tồn ban đầu của seed.

Hash baseline `demo-v2`: `317901cdd82e003a99b8e136928f863e5505f67a19166abe1bc2ad91223fecf4`.
