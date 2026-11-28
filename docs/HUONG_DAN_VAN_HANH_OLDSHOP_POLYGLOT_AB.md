# Hướng dẫn vận hành OldShop Polyglot trên hai máy A/B

> Phiên bản: 28/11/2026 — Bucket V2 Polyglot, dataset `demo-v3-polyglot`.

**Giai đoạn triển khai và khởi động hệ thống phân tán A/B đã hoàn thành**. Bạn có thể tạm dừng dự án để nghỉ ngơi mà không cần thực hiện thêm migration, restore hay seeding.

Khi quay lại, bạn chỉ cần khởi động các container theo đúng thứ tự. Phần công việc còn lại chủ yếu là Manual Testing, kiểm thử kỹ thuật bổ sung và thu thập minh chứng cho báo cáo.

## I. Tạm tắt dự án trước khi nghỉ ngơi

**Thứ tự tắt: Máy A trước → Máy B sau.**

Mục đích là dừng các thành phần sử dụng database trước khi dừng database từ xa.

### 1. Máy A — Host Linux Mint

#### Bước 1: Vào thư mục dự án

```bash
cd ~/Documents/Project/Epic-Ecommerce-FastAPI-main
```

Khai báo hàm quản lý Docker Compose nếu terminal chưa có:

```bash
dca() {
  docker compose \
    --env-file deploy/.env.polyglot \
    -f deploy/docker-compose.bucket.yml \
    -f deploy/docker-compose.polyglot.yml \
    -f deploy/docker-compose.polyglot.remote-b.yml \
    --profile app \
    --profile tools \
    --profile expansion "$@"
}
```

#### Bước 2: Dừng các thành phần ứng dụng

```bash
dca stop -t 60 frontend backend worker
```

Lệnh này dừng các thành phần có khả năng tiếp nhận hoặc xử lý yêu cầu ghi dữ liệu.

#### Bước 3: Dừng Tools

```bash
dca stop -t 30 tools
```

#### Bước 4: Dừng các hệ quản trị cơ sở dữ liệu trên A

```bash
dca stop -t 60 core site-a site-c mongo neo4j minio
```

#### Bước 5: Kiểm tra trạng thái

```bash
dca ps --all
```

Kiểm tra thêm toàn bộ container thuộc project:

```bash
docker ps -a \
  --filter label=com.docker.compose.project=oldshop-polyglot
```

Các container thuộc dự án cần ở trạng thái `Exited` hoặc không còn chạy. Nếu vẫn có container đang chạy, kiểm tra và dừng đúng service trước khi tắt máy B. Không dừng các project Docker khác.

Kiểm tra riêng Site B local:

```bash
docker inspect oldshop-polyglot-site-b-1 \
  --format 'Status={{.State.Status}} RestartPolicy={{.HostConfig.RestartPolicy.Name}}'
```

Kết quả mong đợi:

```text
Status=exited RestartPolicy=no
```

### 2. Máy B — Ubuntu VM

#### Bước 1: Vào thư mục triển khai

```bash
cd ~/oldshop-polyglot/deploy
```

Khai báo lại hàm `dcb` nếu cần:

```bash
dcb() {
  docker compose \
    --env-file "$HOME/oldshop-polyglot/deploy/.env.polyglot-b" \
    -f "$HOME/oldshop-polyglot/deploy/docker-compose.polyglot-b.yml" \
    "$@"
}
```

#### Bước 2: Dừng PostgreSQL Site B

```bash
dcb stop -t 60 site-b
```

#### Bước 3: Kiểm tra

```bash
dcb ps --all
```

Kết quả mong đợi:

```text
oldshop-polyglot-b-site-b-1   Exited (0)
```

#### Bước 4: Tắt máy ảo B

```bash
sudo shutdown -h now
```

Đợi máy ảo B tắt hoàn toàn.

### 3. Quay lại máy A và tắt máy

Nếu bạn muốn tắt hẳn laptop:

```bash
sudo shutdown -h now
```

Nếu chỉ muốn tạm dừng dự án mà vẫn sử dụng máy tính thì không cần chạy lệnh shutdown.

### Sơ đồ thứ tự tắt hệ thống

**Máy A — Application**

Frontend · Backend · Worker

**Máy A — Tools**

**Máy A — Database**

Core · Site A · Site C · MongoDB · Neo4j · MinIO

**Máy B — PostgreSQL Site B**

**Tắt VM B → Tắt Host A**

## II. Khởi động lại dự án khi quay lại

**Thứ tự khởi động dịch vụ: Máy B trước → Máy A sau.**

Tất nhiên, bạn cần bật laptop A để mở máy ảo B trước.

### 1. Máy B — Khởi động PostgreSQL Site B

Sau khi bật máy ảo và đăng nhập:

```bash
cd ~/oldshop-polyglot/deploy
```

```bash
dcb() {
  docker compose \
    --env-file "$HOME/oldshop-polyglot/deploy/.env.polyglot-b" \
    -f "$HOME/oldshop-polyglot/deploy/docker-compose.polyglot-b.yml" \
    "$@"
}
```

#### Bước 1: Kiểm tra Docker

```bash
sudo systemctl start docker
```

#### Bước 2: Khởi động PostgreSQL

```bash
dcb up -d --wait --wait-timeout 180 site-b
```

#### Bước 3: Kiểm tra trạng thái

```bash
dcb ps
```

Site B phải ở trạng thái `healthy`.

#### Bước 4: Kiểm tra dữ liệu vẫn còn

```bash
dcb exec -T site-b psql \
  -U bucket_admin \
  -d oldshop_2 \
  -c "SELECT count(*) FROM product;"
```

Nếu chưa thực hiện thêm nghiệp vụ thay đổi dữ liệu, kết quả vẫn là:

```text
 count
-------
   727
(1 row)
```

Sau đó giữ máy B hoạt động và chuyển sang máy A.

### 2. Máy A — Khởi động hệ thống Polyglot

#### Bước 1: Chuẩn bị môi trường

```bash
cd ~/Documents/Project/Epic-Ecommerce-FastAPI-main
```

```bash
dca() {
  docker compose \
    --env-file deploy/.env.polyglot \
    -f deploy/docker-compose.bucket.yml \
    -f deploy/docker-compose.polyglot.yml \
    -f deploy/docker-compose.polyglot.remote-b.yml \
    --profile app \
    --profile tools \
    --profile expansion "$@"
}
```

```bash
sudo systemctl start docker
```

#### Bước 2: Kiểm tra kết nối tới máy B

```bash
ping -c 4 192.168.56.101
```

Kiểm tra cổng PostgreSQL:

```bash
python3 - <<'PY'
import socket

with socket.create_connection(("192.168.56.101", 57732), timeout=5):
    print("Remote Site B TCP: OK")
PY
```

#### Bước 3: Kiểm tra cấu hình Compose

```bash
dca config --quiet
dca config --services
```

Danh sách service đang được kích hoạt không được chứa `site-b` local.

#### Bước 4: Khởi động các hệ quản trị cơ sở dữ liệu và Tools

```bash
dca up -d --wait --wait-timeout 240 \
  core site-a site-c mongo neo4j minio tools
```

#### Bước 5: Khởi động ứng dụng

```bash
dca up -d --wait --wait-timeout 180 \
  backend worker frontend
```

#### Bước 6: Kiểm tra trạng thái

```bash
dca ps
```

Kiểm tra Backend:

```bash
curl -fsS http://localhost:57780/health/ready \
  | python3 -m json.tool
```

Kết quả mong đợi:

```json
{
    "status": "ok",
    "database": "up",
    "mongo": "up",
    "minio": "up",
    "catalogue_sites": "up"
}
```

Kiểm tra Graph và Worker:

```bash
curl -fsS http://localhost:57780/health/capabilities \
  | python3 -m json.tool
```

Kiểm tra FDW:

```bash
dca exec -T core psql \
  -U bucket_admin \
  -d oldshop_core \
  -c "SELECT bucket_reporting.complete();"
```

Kết quả phải là `t`.

Nếu tất cả đều đúng, bạn có thể truy cập website.

### 3. Các đường dẫn sử dụng dự án

| Dịch vụ       | Địa chỉ                                                                                   |
| ------------- | ----------------------------------------------------------------------------------------- |
| Frontend      | [http://localhost:57700](http://localhost:57700)                   |
| Swagger API   | [http://localhost:57780/api/docs](http://localhost:57780/api/docs) |
| MinIO Console | [http://localhost:57791](http://localhost:57791)                   |
| Neo4j Browser | [http://localhost:57774](http://localhost:57774)                   |

## III. Phiên bản rút gọn để sử dụng hằng ngày

Sau khi đã khai báo các hàm `dca` và `dcb`, bạn chỉ cần sử dụng những lệnh dưới đây.

### Tạm tắt dự án

**Máy A**

```bash
dca stop -t 60 frontend backend worker
dca stop -t 30 tools
dca stop -t 60 core site-a site-c mongo neo4j minio
dca ps --all
```

**Máy B**

```bash
dcb stop -t 60 site-b
dcb ps --all
```

### Khởi động lại dự án

**Máy B**

```bash
dcb up -d --wait --wait-timeout 180 site-b
```

**Máy A**

```bash
dca up -d --wait --wait-timeout 240 \
  core site-a site-c mongo neo4j minio tools

dca up -d --wait --wait-timeout 180 \
  backend worker frontend

dca ps
```

Đây sẽ là nhóm lệnh bạn sử dụng thường xuyên nhất.

## IV. Những lệnh không cần chạy lại

Do hệ thống đã được thiết lập và dữ liệu đã được lưu trong các Docker volume, bạn không cần thực hiện lại:

| Lệnh hoặc tác vụ               | Có cần chạy lại?                         |
| ------------------------------ | ---------------------------------------- |
| `prepare-polyglot-env.py`      | Không                                    |
| `docker compose build`         | Không, trừ khi thay đổi source cần build |
| `scripts.bucket_setup`         | Không                                    |
| `scripts.bucket_permissions`   | Không                                    |
| `scripts.seed plan`            | Không                                    |
| `scripts.seed apply`           | Không                                    |
| `scripts.graph init`           | Không                                    |
| `scripts.bucket_fdw`           | Không, nếu endpoint không thay đổi       |
| `ALTER SERVER bucket_report_b` | Không                                    |
| Backup và restore Site B       | Không                                    |
| `scripts.verify_seed`          | Tùy nhu cầu kiểm tra                     |

**Không sử dụng `down -v` hoặc xóa Docker volume.** Cũng không sử dụng hàm `dc` cũ để khởi động toàn bộ dự án vì nó có thể khởi động lại Site B local.

## V. Có phải giờ chỉ còn Manual Testing không?

Gần đúng. Xét về tiến độ hiện tại, bạn đã hoàn thành phần triển khai kỹ thuật, nhưng kiểm thử còn lại có thể chia thành ba nhóm.

**Giai đoạn 1 — Triển khai hệ thống**

Đã hoàn thành theo các log kiểm tra

**Giai đoạn 2 — Kiểm thử hệ thống**

Manual Testing và kiểm thử kỹ thuật bổ sung

**Giai đoạn 3 — Hoàn thiện báo cáo**

Minh chứng, benchmark và kịch bản thuyết trình

### 1. Manual Testing — Kiểm thử trực tiếp trên website

**Checklist Manual Testing**

- [ ] Đăng ký và đăng nhập tài khoản
- [ ] Xem danh sách và chi tiết sản phẩm
- [ ] Tìm kiếm, lọc sản phẩm
- [ ] Kiểm tra hiển thị hình ảnh từ MinIO
- [ ] Thêm sản phẩm mới
- [ ] Chỉnh sửa sản phẩm
- [ ] Thêm sản phẩm vào giỏ hàng
- [ ] Đặt hàng
- [ ] Đánh giá sản phẩm
- [ ] Kiểm tra chức năng Admin và Moderator
- [ ] Kiểm tra tìm kiếm hình ảnh thông qua Graph

Đây là nhóm kiểm thử bạn có thể thực hiện chủ yếu bằng giao diện website, không cần gõ nhiều lệnh.

### 2. Technical Testing — Kiểm thử kỹ thuật

**Checklist Technical Testing**

- [ ] Chứng minh dữ liệu ghi mới được lưu đúng Site A hoặc B
- [ ] Kiểm tra ETL đồng bộ dữ liệu mới sang MongoDB
- [ ] Kiểm tra ETL đồng bộ dữ liệu mới sang Neo4j
- [ ] Kiểm tra EXPLAIN và hiệu quả indexing
- [ ] Kiểm tra quyền read-only của FDW
- [ ] Kiểm tra mất kết nối máy B và phục hồi kết nối
- [ ] Kiểm tra dữ liệu tồn tại sau khi tắt và khởi động lại

Nhóm này vẫn cần sử dụng một số lệnh SQL, Docker hoặc Python để chứng minh hệ thống hoạt động đúng về mặt kiến trúc cơ sở dữ liệu, thay vì chỉ đúng về giao diện.

### 3. Tổng hợp tiến độ

| Hạng mục                           | Trạng thái             |
| ---------------------------------- | ---------------------- |
| Triển khai PostgreSQL phân tán A/B | Hoàn thành             |
| Bucket partitioning và routing     | Đã kiểm tra            |
| FDW Reporting                      | Đã kiểm tra            |
| MongoDB                            | Hoạt động              |
| MinIO                              | Hoạt động              |
| Neo4j                              | Hoạt động              |
| ETL Worker                         | Hoạt động              |
| Migration Site B                   | Hoàn thành             |
| Kiểm tra tính nhất quán dữ liệu    | PASS                   |
| Manual Testing                     | Cần thực hiện          |
| Benchmark indexing                 | Cần nghiệm thu bổ sung |
| Kiểm thử chịu lỗi                  | Cần thực hiện          |
| Hoàn thiện báo cáo                 | Cần thực hiện          |

## VI. Lưu ý trước khi nghỉ ngơi

Trong lần dừng trước đó, Backend và Worker từng có mã thoát `137`. Thời gian chờ 60 giây trong các lệnh shutdown nhằm tạo điều kiện cho tiến trình kết thúc bình thường, nhưng chưa đảm bảo vấn đề graceful shutdown đã được giải quyết. Nếu gặp lại mã 137, kiểm tra `docker inspect` và trường `OOMKilled` để phân biệt các nguyên nhân có thể xảy ra.

Ngoài ra, quy trình khởi động lại trên hai máy vẫn cần được kiểm chứng thực tế sau lần tắt máy này.

**Có thể kết thúc phiên làm việc sau khi xác nhận các container đã dừng.** Dữ liệu đã được lưu trong các volume, backup vẫn được giữ lại, Site B đã chuyển sang máy B và các kiểm tra tính nhất quán đều đạt.

Khi quay lại, bạn không cần xây dựng lại hệ thống từ đầu. Chỉ cần khởi động B, khởi động A, kiểm tra health rồi bắt đầu kiểm thử.
