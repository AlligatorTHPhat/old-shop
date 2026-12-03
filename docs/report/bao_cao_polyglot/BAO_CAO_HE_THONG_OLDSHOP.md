# BÁO CÁO HỆ THỐNG OLDSHOP

**XÂY DỰNG HỆ THỐNG THƯƠNG MẠI ĐIỆN TỬ ĐỒ CŨ VỚI CƠ SỞ DỮ LIỆU PHÂN TÁN VÀ LƯU TRỮ ĐA MÔ HÌNH**

Ngày biên soạn: 01/12/2026.

Đối tượng khảo sát: mã nguồn Epic-Ecommerce-FastAPI-main, trọng tâm kiến trúc Bucket V2 Polyglot và bộ dữ liệu `demo-v3-polyglot`.

**Ghi chú về phạm vi số liệu.** Nội dung thiết kế được đối chiếu với mã nguồn SQL, Python, cấu hình triển khai và sơ đồ trong `docs/diagram/polyglot`. Kết quả chương 4 được trích từ bằng chứng đã lưu trong repository; báo cáo này không khẳng định đã chạy lại hệ thống ở thời điểm biên soạn. Các phép đo thuộc phiên bản trước được ghi rõ phạm vi, không gộp thành một lần thực nghiệm của phiên bản tích hợp. Hình minh chứng chương 4 do người thực hiện bổ sung tại các vị trí được đánh dấu.

## MỤC LỤC

<!-- TOC:START -->
- [CHƯƠNG 1. TỔNG QUAN HỆ THỐNG](#chương-1-tổng-quan-hệ-thống)
  - [1.1. Bối cảnh và lý do chọn đề tài](#11-bối-cảnh-và-lý-do-chọn-đề-tài)
  - [1.2. Mục tiêu đề tài](#12-mục-tiêu-đề-tài)
  - [1.3. Đối tượng và phạm vi nghiên cứu](#13-đối-tượng-và-phạm-vi-nghiên-cứu)
  - [1.4. Phương pháp thực hiện](#14-phương-pháp-thực-hiện)
- [CHƯƠNG 2. PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG](#chương-2-phân-tích-và-thiết-kế-hệ-thống)
  - [2.1. Phân tích yêu cầu hệ thống](#21-phân-tích-yêu-cầu-hệ-thống)
    - [2.1.1. Yêu cầu chức năng](#211-yêu-cầu-chức-năng)
    - [2.1.2. Yêu cầu phi chức năng](#212-yêu-cầu-phi-chức-năng)
    - [2.1.3. Yêu cầu về quản lý và lưu trữ dữ liệu](#213-yêu-cầu-về-quản-lý-và-lưu-trữ-dữ-liệu)
  - [2.2. Sơ đồ Use Case](#22-sơ-đồ-use-case)
  - [2.3. Mô hình thực thể – liên kết khái niệm (Conceptual ERD)](#23-mô-hình-thực-thể--liên-kết-khái-niệm-conceptual-erd)
  - [2.4. Lựa chọn công nghệ và mô hình lưu trữ dữ liệu](#24-lựa-chọn-công-nghệ-và-mô-hình-lưu-trữ-dữ-liệu)
    - [2.4.1. Cơ sở dữ liệu quan hệ – PostgreSQL](#241-cơ-sở-dữ-liệu-quan-hệ--postgresql)
    - [2.4.2. Cơ sở dữ liệu tài liệu – MongoDB](#242-cơ-sở-dữ-liệu-tài-liệu--mongodb)
    - [2.4.3. Lưu trữ đối tượng – MinIO](#243-lưu-trữ-đối-tượng--minio)
    - [2.4.4. Cơ sở dữ liệu đồ thị – Neo4j](#244-cơ-sở-dữ-liệu-đồ-thị--neo4j)
  - [2.5. Kiến trúc tổng thể hệ thống](#25-kiến-trúc-tổng-thể-hệ-thống)
    - [2.5.1. Kiến trúc lưu trữ đa mô hình (Polyglot Persistence)](#251-kiến-trúc-lưu-trữ-đa-mô-hình-polyglot-persistence)
    - [2.5.2. Phân định quyền sở hữu dữ liệu giữa các hệ lưu trữ](#252-phân-định-quyền-sở-hữu-dữ-liệu-giữa-các-hệ-lưu-trữ)
    - [2.5.3. Chiến lược phân tán và đồng bộ dữ liệu](#253-chiến-lược-phân-tán-và-đồng-bộ-dữ-liệu)
- [CHƯƠNG 3. THIẾT KẾ VÀ TRIỂN KHAI HỆ THỐNG](#chương-3-thiết-kế-và-triển-khai-hệ-thống)
  - [3.1. Thiết kế cơ sở dữ liệu quan hệ PostgreSQL](#31-thiết-kế-cơ-sở-dữ-liệu-quan-hệ-postgresql)
    - [3.1.1. Mô hình dữ liệu quan hệ](#311-mô-hình-dữ-liệu-quan-hệ)
    - [3.1.2. Cấu trúc bảng, khóa và ràng buộc toàn vẹn](#312-cấu-trúc-bảng-khóa-và-ràng-buộc-toàn-vẹn)
    - [3.1.3. Tổ chức cơ sở dữ liệu Core và các Site](#313-tổ-chức-cơ-sở-dữ-liệu-core-và-các-site)
  - [3.2. Thiết kế cơ sở dữ liệu tài liệu MongoDB](#32-thiết-kế-cơ-sở-dữ-liệu-tài-liệu-mongodb)
    - [3.2.1. Cấu trúc các Collection](#321-cấu-trúc-các-collection)
    - [3.2.2. Thiết kế cấu trúc JSON/BSON](#322-thiết-kế-cấu-trúc-jsonbson)
    - [3.2.3. Mô hình nhúng và tham chiếu (Embedding và Referencing)](#323-mô-hình-nhúng-và-tham-chiếu-embedding-và-referencing)
    - [3.2.4. Kiểm soát cấu trúc và tính hợp lệ của Document](#324-kiểm-soát-cấu-trúc-và-tính-hợp-lệ-của-document)
  - [3.3. Thiết kế hệ thống lưu trữ đối tượng MinIO](#33-thiết-kế-hệ-thống-lưu-trữ-đối-tượng-minio)
    - [3.3.1. Tổ chức Bucket và Object](#331-tổ-chức-bucket-và-object)
    - [3.3.2. Quản lý hình ảnh, video và metadata](#332-quản-lý-hình-ảnh-video-và-metadata)
    - [3.3.3. Liên kết dữ liệu giữa MinIO và các cơ sở dữ liệu](#333-liên-kết-dữ-liệu-giữa-minio-và-các-cơ-sở-dữ-liệu)
  - [3.4. Thiết kế cơ sở dữ liệu đồ thị Neo4j](#34-thiết-kế-cơ-sở-dữ-liệu-đồ-thị-neo4j)
    - [3.4.1. Mô hình Node và Relationship](#341-mô-hình-node-và-relationship)
    - [3.4.2. Định danh và tổ chức dữ liệu đồ thị](#342-định-danh-và-tổ-chức-dữ-liệu-đồ-thị)
    - [3.4.3. Tìm kiếm hình ảnh dựa trên metadata](#343-tìm-kiếm-hình-ảnh-dựa-trên-metadata)
    - [3.4.4. Truy vấn và gợi ý sản phẩm liên quan](#344-truy-vấn-và-gợi-ý-sản-phẩm-liên-quan)
  - [3.5. Thiết kế kiến trúc cơ sở dữ liệu phân tán](#35-thiết-kế-kiến-trúc-cơ-sở-dữ-liệu-phân-tán)
    - [3.5.1. Phân mảnh ngang và tái dựng dữ liệu](#351-phân-mảnh-ngang-và-tái-dựng-dữ-liệu)
    - [3.5.2. Phân mảnh dọc người dùng và tính không mất mát](#352-phân-mảnh-dọc-người-dùng-và-tính-không-mất-mát)
    - [3.5.3. Phân vùng bảng (Table Partitioning)](#353-phân-vùng-bảng-table-partitioning)
    - [3.5.4. Chiến lược phân phối dữ liệu theo Bucket](#354-chiến-lược-phân-phối-dữ-liệu-theo-bucket)
    - [3.5.5. Thuật toán băm và định tuyến dữ liệu](#355-thuật-toán-băm-và-định-tuyến-dữ-liệu)
    - [3.5.6. Cơ chế chuyển Bucket giữa các Site](#356-cơ-chế-chuyển-bucket-giữa-các-site)
    - [3.5.7. Hợp nhất dữ liệu phân tán bằng PostgreSQL FDW](#357-hợp-nhất-dữ-liệu-phân-tán-bằng-postgresql-fdw)
    - [3.5.8. Quản lý giao dịch và tính nhất quán dữ liệu](#358-quản-lý-giao-dịch-và-tính-nhất-quán-dữ-liệu)
  - [3.6. Thiết kế quy trình ETL và đồng bộ dữ liệu](#36-thiết-kế-quy-trình-etl-và-đồng-bộ-dữ-liệu)
    - [3.6.1. Kiến trúc và các luồng ETL](#361-kiến-trúc-và-các-luồng-etl)
    - [3.6.2. Trích xuất, chuyển đổi và nạp dữ liệu](#362-trích-xuất-chuyển-đổi-và-nạp-dữ-liệu)
    - [3.6.3. Đồng bộ dữ liệu giữa PostgreSQL, MongoDB và Neo4j](#363-đồng-bộ-dữ-liệu-giữa-postgresql-mongodb-và-neo4j)
    - [3.6.4. Cơ chế Outbox, Worker và xử lý lỗi](#364-cơ-chế-outbox-worker-và-xử-lý-lỗi)
    - [3.6.5. Kiểm soát phiên bản và tính nhất quán liên kho](#365-kiểm-soát-phiên-bản-và-tính-nhất-quán-liên-kho)
  - [3.7. Thiết kế và triển khai Indexing](#37-thiết-kế-và-triển-khai-indexing)
    - [3.7.1. Chiến lược lựa chọn khóa và thuật toán Indexing](#371-chiến-lược-lựa-chọn-khóa-và-thuật-toán-indexing)
    - [3.7.2. Indexing trong PostgreSQL](#372-indexing-trong-postgresql)
    - [3.7.3. Indexing trong MongoDB](#373-indexing-trong-mongodb)
    - [3.7.4. Indexing trong Neo4j](#374-indexing-trong-neo4j)
    - [3.7.5. Quản lý cấu hình và phiên bản Index](#375-quản-lý-cấu-hình-và-phiên-bản-index)
  - [3.8. Thiết kế cơ chế sao lưu và phục hồi dữ liệu](#38-thiết-kế-cơ-chế-sao-lưu-và-phục-hồi-dữ-liệu)
    - [3.8.1. Sao lưu và phục hồi PostgreSQL giữa các Site](#381-sao-lưu-và-phục-hồi-postgresql-giữa-các-site)
    - [3.8.2. Sao lưu MongoDB và MinIO](#382-sao-lưu-mongodb-và-minio)
    - [3.8.3. Tái dựng dữ liệu đồ thị Neo4j](#383-tái-dựng-dữ-liệu-đồ-thị-neo4j)
    - [3.8.4. Kiểm tra tính toàn vẹn sau phục hồi](#384-kiểm-tra-tính-toàn-vẹn-sau-phục-hồi)
  - [3.9. Triển khai hệ thống trên môi trường phân tán](#39-triển-khai-hệ-thống-trên-môi-trường-phân-tán)
    - [3.9.1. Kiến trúc triển khai bằng Docker Compose](#391-kiến-trúc-triển-khai-bằng-docker-compose)
    - [3.9.2. Phân bố dịch vụ trên máy A và máy B](#392-phân-bố-dịch-vụ-trên-máy-a-và-máy-b)
    - [3.9.3. Cấu hình kết nối và giao tiếp giữa các Site](#393-cấu-hình-kết-nối-và-giao-tiếp-giữa-các-site)
    - [3.9.4. Khởi tạo và nạp dữ liệu thực nghiệm](#394-khởi-tạo-và-nạp-dữ-liệu-thực-nghiệm)
- [CHƯƠNG 4. KẾT QUẢ TRIỂN KHAI HỆ THỐNG](#chương-4-kết-quả-triển-khai-hệ-thống)
  - [4.1. Môi trường và phương pháp thực nghiệm](#41-môi-trường-và-phương-pháp-thực-nghiệm)
    - [4.1.1. Cấu hình môi trường thực nghiệm](#411-cấu-hình-môi-trường-thực-nghiệm)
    - [4.1.2. Bộ dữ liệu thực nghiệm](#412-bộ-dữ-liệu-thực-nghiệm)
    - [4.1.3. Phương pháp và tiêu chí đánh giá](#413-phương-pháp-và-tiêu-chí-đánh-giá)
  - [4.2. Kết quả triển khai các hệ lưu trữ dữ liệu](#42-kết-quả-triển-khai-các-hệ-lưu-trữ-dữ-liệu)
    - [4.2.1. Kết quả triển khai PostgreSQL](#421-kết-quả-triển-khai-postgresql)
    - [4.2.2. Kết quả lưu trữ JSON/BSON trong MongoDB](#422-kết-quả-lưu-trữ-jsonbson-trong-mongodb)
    - [4.2.3. Kết quả lưu trữ đối tượng trong MinIO](#423-kết-quả-lưu-trữ-đối-tượng-trong-minio)
    - [4.2.4. Kết quả xây dựng đồ thị trong Neo4j](#424-kết-quả-xây-dựng-đồ-thị-trong-neo4j)
  - [4.3. Kết quả triển khai cơ sở dữ liệu phân tán](#43-kết-quả-triển-khai-cơ-sở-dữ-liệu-phân-tán)
    - [4.3.1. Kiểm chứng phân mảnh ngang](#431-kiểm-chứng-phân-mảnh-ngang)
    - [4.3.2. Kiểm chứng phân mảnh dọc và tính không mất mát](#432-kiểm-chứng-phân-mảnh-dọc-và-tính-không-mất-mát)
    - [4.3.3. Kiểm chứng phân phối và định tuyến theo Bucket](#433-kiểm-chứng-phân-phối-và-định-tuyến-theo-bucket)
    - [4.3.4. Kiểm chứng hợp nhất dữ liệu giữa các Site](#434-kiểm-chứng-hợp-nhất-dữ-liệu-giữa-các-site)
    - [4.3.5. Kết quả thực nghiệm chuyển Bucket](#435-kết-quả-thực-nghiệm-chuyển-bucket)
  - [4.4. Kết quả ETL và đồng bộ dữ liệu](#44-kết-quả-etl-và-đồng-bộ-dữ-liệu)
    - [4.4.1. Kiểm chứng quá trình chuyển đổi dữ liệu](#441-kiểm-chứng-quá-trình-chuyển-đổi-dữ-liệu)
    - [4.4.2. Kiểm chứng tính nhất quán liên kho](#442-kiểm-chứng-tính-nhất-quán-liên-kho)
    - [4.4.3. Kiểm chứng cơ chế xử lý lỗi và đồng bộ lại](#443-kiểm-chứng-cơ-chế-xử-lý-lỗi-và-đồng-bộ-lại)
  - [4.5. Kết quả thực nghiệm Indexing](#45-kết-quả-thực-nghiệm-indexing)
    - [4.5.1. Phương pháp đo lường hiệu năng truy vấn](#451-phương-pháp-đo-lường-hiệu-năng-truy-vấn)
    - [4.5.2. Kết quả thực nghiệm PostgreSQL](#452-kết-quả-thực-nghiệm-postgresql)
    - [4.5.3. Kết quả thực nghiệm MongoDB](#453-kết-quả-thực-nghiệm-mongodb)
    - [4.5.4. Kết quả kiểm chứng Index Neo4j](#454-kết-quả-kiểm-chứng-index-neo4j)
    - [4.5.5. So sánh và đánh giá hiệu quả Indexing](#455-so-sánh-và-đánh-giá-hiệu-quả-indexing)
  - [4.6. Kết quả khai thác cơ sở dữ liệu đồ thị](#46-kết-quả-khai-thác-cơ-sở-dữ-liệu-đồ-thị)
    - [4.6.1. Kết quả tìm kiếm hình ảnh theo metadata](#461-kết-quả-tìm-kiếm-hình-ảnh-theo-metadata)
    - [4.6.2. Kết quả truy vấn sản phẩm liên quan](#462-kết-quả-truy-vấn-sản-phẩm-liên-quan)
    - [4.6.3. Trực quan hóa dữ liệu đồ thị](#463-trực-quan-hóa-dữ-liệu-đồ-thị)
  - [4.7. Kết quả sao lưu, phục hồi và xử lý sự cố](#47-kết-quả-sao-lưu-phục-hồi-và-xử-lý-sự-cố)
    - [4.7.1. Kết quả sao lưu và phục hồi dữ liệu](#471-kết-quả-sao-lưu-và-phục-hồi-dữ-liệu)
    - [4.7.2. Kiểm tra tính toàn vẹn dữ liệu sau phục hồi](#472-kiểm-tra-tính-toàn-vẹn-dữ-liệu-sau-phục-hồi)
    - [4.7.3. Kết quả kiểm thử các tình huống lỗi](#473-kết-quả-kiểm-thử-các-tình-huống-lỗi)
  - [4.8. Tổng hợp và đánh giá kết quả triển khai](#48-tổng-hợp-và-đánh-giá-kết-quả-triển-khai)
- [CHƯƠNG 5. KẾT LUẬN](#chương-5-kết-luận)
  - [5.1. Tổng kết đề tài](#51-tổng-kết-đề-tài)
  - [5.2. Những kết quả đạt được](#52-những-kết-quả-đạt-được)
  - [5.3. Những hạn chế và nội dung chưa hoàn thiện](#53-những-hạn-chế-và-nội-dung-chưa-hoàn-thiện)
  - [5.4. Định hướng phát triển](#54-định-hướng-phát-triển)
- [TÀI LIỆU THAM KHẢO](#tài-liệu-tham-khảo)
- [PHỤ LỤC](#phụ-lục)
  - [Phụ lục A. Danh mục bảng và cấu trúc cơ sở dữ liệu](#phụ-lục-a-danh-mục-bảng-và-cấu-trúc-cơ-sở-dữ-liệu)
  - [Phụ lục B. Cấu trúc JSON/BSON chi tiết](#phụ-lục-b-cấu-trúc-jsonbson-chi-tiết)
  - [Phụ lục C. Danh mục Index của hệ thống](#phụ-lục-c-danh-mục-index-của-hệ-thống)
  - [Phụ lục D. Cấu hình và lệnh triển khai hệ thống](#phụ-lục-d-cấu-hình-và-lệnh-triển-khai-hệ-thống)
  - [Phụ lục E. Truy vấn và kết quả kiểm thử thực nghiệm](#phụ-lục-e-truy-vấn-và-kết-quả-kiểm-thử-thực-nghiệm)
<!-- TOC:END -->

## DANH MỤC TỪ VIẾT TẮT

| Từ viết tắt | Diễn giải và ý nghĩa trong báo cáo |
| --- | --- |
| API | Application Programming Interface; giao diện gọi nghiệp vụ của backend |
| BSON | Binary JSON; cách biểu diễn document tại MongoDB |
| CRUD | Create, Read, Update, Delete; các thao tác dữ liệu cơ bản |
| DFD | Data Flow Diagram; sơ đồ luồng dữ liệu |
| ERD | Entity–Relationship Diagram; sơ đồ thực thể và liên kết |
| ETL | Extract, Transform, Load; trích xuất, chuyển đổi và nạp dữ liệu |
| FDW | Foreign Data Wrapper; cơ chế truy cập PostgreSQL từ xa |
| FK / PK | Foreign Key / Primary Key; khóa ngoại / khóa chính |
| JSON | JavaScript Object Notation; định dạng dữ liệu có cấu trúc |
| RBAC | Role-Based Access Control; phân quyền theo vai trò |
| RPO / RTO | Mức mất dữ liệu cho phép / thời gian khôi phục mục tiêu |
| SLA | Service Level Agreement; cam kết mức dịch vụ |
| UUID | Định danh duy nhất dùng cho operation, reservation và installation |

# CHƯƠNG 1. TỔNG QUAN HỆ THỐNG

## 1.1. Bối cảnh và lý do chọn đề tài

Hoạt động mua bán đồ đã qua sử dụng có đặc trưng là chủng loại hàng hóa đa dạng, thông tin mô tả thiếu đồng nhất và mỗi mặt hàng thường gắn với tình trạng sử dụng riêng. Một sản phẩm điện tử có thể cần thương hiệu, bộ nhớ và tình trạng pin, trong khi đồ gia dụng cần kích thước, trọng lượng và khuyết điểm. Bên cạnh đó, hệ thống vẫn phải xử lý chính xác những dữ liệu có cấu trúc chặt chẽ như tài khoản, giá bán, số lượng, giỏ hàng, đơn mua và giao dịch thanh toán.

Nếu toàn bộ nội dung được tổ chức theo một mô hình duy nhất, việc cân bằng tính toàn vẹn giao dịch, khả năng mở rộng thuộc tính và khai thác quan hệ sẽ gặp nhiều đánh đổi. Tệp ảnh, video cũng có cách truy cập và vòng đời khác với bản ghi đơn hàng. Khi dữ liệu sản phẩm được phân bố trên nhiều nơi lưu trữ, hệ thống còn cần giải quyết định danh toàn cục, xác định nơi sở hữu dữ liệu và tái dựng tập dữ liệu để phục vụ báo cáo.

OldShop cung cấp bối cảnh thực tế để nghiên cứu các vấn đề trên. Repository đã có ứng dụng mua bán đồ cũ với frontend Angular, backend FastAPI và nền tảng PostgreSQL; các giai đoạn phát triển tiếp theo bổ sung MongoDB, MinIO, Neo4j cùng cơ chế phân phối sản phẩm theo Bucket. Đề tài vì vậy tập trung phân tích và trình bày hệ thống hiện có, làm rõ cách nhiều kho dữ liệu phối hợp để phục vụ cùng một nghiệp vụ. [TL01], [TL02]

## 1.2. Mục tiêu đề tài

Mục tiêu tổng quát là xây dựng và đánh giá mô hình lưu trữ đa mô hình cho sàn thương mại điện tử đồ cũ, trong đó dữ liệu giao dịch có nguồn xác thực rõ ràng và dữ liệu sản phẩm được phân phối theo các Site PostgreSQL.

Các mục tiêu cụ thể gồm:

- Phân tích chức năng cho khách, người mua, người bán, kiểm duyệt viên, quản trị viên và người vận hành.
- Thiết kế dữ liệu quan hệ cho giao dịch; document cho thuộc tính mở rộng; object storage cho media; đồ thị cho quan hệ và tìm kiếm metadata.
- Tổ chức phân mảnh ngang sản phẩm theo Bucket, phân mảnh dọc người dùng và phân vùng bảng theo đặc điểm truy cập.
- Cài đặt định tuyến có kiểm tra quyền sở hữu, chuyển Bucket có kiểm chứng và hợp nhất dữ liệu chỉ đọc bằng FDW.
- Đồng bộ các bản đọc qua Outbox và Worker; bảo vệ trường do từng kho sở hữu; hỗ trợ thử lại, đối soát và tái dựng.
- Quản lý Index theo cấu hình, đánh giá kế hoạch truy vấn và sử dụng số liệu thực nghiệm có giới hạn rõ ràng.
- Thực hiện diễn tập sao lưu, phục hồi và kiểm tra tính toàn vẹn trên đích phục hồi riêng.

Mức hoàn thành được đánh giá bằng mã nguồn triển khai, tính tái lập của bộ dữ liệu, invariant dữ liệu và các bằng chứng đã lưu. Việc tồn tại nhiều container hoặc nhiều database không tự chứng minh khả năng chịu mất máy chủ hay mức dịch vụ sản xuất.

## 1.3. Đối tượng và phạm vi nghiên cứu

Đối tượng nghiên cứu là kiến trúc dữ liệu và các luồng nghiệp vụ của OldShop: quản lý người dùng, tin bán, ảnh và video, giỏ hàng, giữ tồn kho, đặt hàng, thanh toán, đánh giá, kiểm duyệt và vận hành dữ liệu.

Phạm vi chính là target tích hợp `oldshop-polyglot`, được mô tả bởi `deploy/docker-compose.bucket.yml` kết hợp `deploy/docker-compose.polyglot.yml`. Trong target này, Core lưu dữ liệu trung tâm, các Site A/B/C lưu mảnh sản phẩm, MongoDB và MinIO được dùng chung, Neo4j lưu bản chiếu đồ thị. Site C phục vụ mở rộng hoặc nhận Bucket được chuyển; nó không mặc định là replica của A/B. [TL02]

Repository còn giữ các cấu hình đơn máy, catalogue phân tán theo người bán và Bucket trước hợp nhất. Những cấu hình này được sử dụng để giải thích lịch sử thiết kế hoặc trích số liệu có ghi nguồn. Báo cáo không coi mọi cấu hình là một topology đang hoạt động đồng thời.

Tài liệu vận hành ngày 28/11/2026 mô tả máy A là host Linux Mint và máy B là Ubuntu VM kết nối Site B qua mạng. Host và VM cùng một laptop nên chưa tạo hai miền lỗi phần cứng độc lập. Bộ bằng chứng tích hợp ngày 27/11/2026 ghi môi trường Docker một host; kết quả đó không được nâng thành nghiệm thu hai máy vật lý. Các tích hợp PayPal, SMTP và hỗ trợ phụ thuộc cấu hình, không phải trọng tâm đánh giá hiệu năng dữ liệu. [TL03], [TL11]

## 1.4. Phương pháp thực hiện

Đề tài kết hợp phân tích yêu cầu, khảo sát mã nguồn, mô hình hóa và thực nghiệm. Trước hết, các chức năng được truy vết từ API, mô hình nghiệp vụ và tài liệu để xác định tác nhân, dữ liệu đầu vào, điều kiện xử lý và kết quả. Tiếp theo, các quan hệ dữ liệu được mô hình hóa ở mức khái niệm trước khi đối chiếu với schema triển khai.

Đối với phần thiết kế, nguồn tham chiếu ưu tiên là DDL/migration trong `database/`, hợp đồng document tại `backend/app/schemas/documents.py`, bộ định tuyến và nghiệp vụ trong `backend/app/buckets/`, cùng cấu hình triển khai. Những sơ đồ nhiều chi tiết trong `docs/diagram/polyglot` được rút gọn thành các hình thể hiện vai trò thành phần, quan hệ dữ liệu và hướng đồng bộ.

Đối với thực nghiệm, báo cáo đọc kết quả JSON, log kiểm thử và benchmark hiện có; đối chiếu số lượng, checksum, kế hoạch thực thi và trạng thái phục hồi. Mỗi kết quả đi kèm thông tin bộ dữ liệu và môi trường đủ để tránh so sánh sai phạm vi. Phép đo không có bằng chứng được trình bày như tiêu chí hoặc công việc cần bổ sung, không được thay bằng số liệu giả định.

# CHƯƠNG 2. PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG

## 2.1. Phân tích yêu cầu hệ thống

### 2.1.1. Yêu cầu chức năng

OldShop phục vụ quá trình đăng bán, tìm kiếm và mua hàng giữa các thành viên. Một người dùng có thể tham gia cả hoạt động mua và bán; người bán là vai trò nghiệp vụ gắn với quyền sở hữu sản phẩm, không nhất thiết tương ứng một role SQL riêng.

| Nhóm chức năng | Nội dung cần đáp ứng | Dữ liệu chính |
| --- | --- | --- |
| Tài khoản và hồ sơ | Đăng ký, đăng nhập, khôi phục mật khẩu, quản lý hồ sơ và địa chỉ | Các bảng user, role, contact_info |
| Danh mục và tin bán | Duyệt danh mục, tìm sản phẩm, đăng/sửa tin và kiểm tra trạng thái hiển thị | category, product, catalogue_directory |
| Media và thuộc tính | Tải ảnh/video; quản lý tags, thuộc tính và annotation ảnh | product_image, product_details, MinIO |
| Giỏ và tồn kho | Thêm, sửa, xóa mục giỏ; tạo và giải phóng reservation | shopping_cart_item, stock_reservation |
| Đơn và thanh toán | Đặt hàng, áp voucher, COD/PayPal, xem/hủy đơn theo trạng thái | order, order_detail, transaction, payment_intent |
| Xử lý bán hàng | Người bán xử lý phần đơn của mình, xem thống kê | order_fulfillment và dữ liệu đơn |
| Kiểm duyệt | Duyệt tin, xử lý báo cáo vi phạm và khóa/mở tài khoản | product, review, violation_log |
| Quản trị | Quản lý nhân sự, danh mục, voucher, phản hồi và nhật ký | role, voucher, system_feedback, system_log |
| Khai thác đồ thị | Tìm ảnh theo metadata, tìm sản phẩm liên quan | Neo4j và dữ liệu nguồn được kiểm tra lại |
| Vận hành | Seed, verify, chuyển Bucket, đối soát, kiểm Index, sao lưu/phục hồi | Các bảng điều phối và CLI |

Hai luồng cần kiểm soát đặc biệt là mua hàng và sửa tin. Mua hàng phải kiểm tra trạng thái sản phẩm, giá, tồn kho và người mua không đồng thời là người bán của chính sản phẩm đó. Sửa tin phải xác nhận quyền sở hữu hoặc quyền quản trị, đồng thời phân biệt trường giao dịch tại SQL với trường mở rộng do MongoDB quản lý. [TL01], [TL04]

### 2.1.2. Yêu cầu phi chức năng

Hệ thống cần duy trì tính đúng đắn khi nhiều yêu cầu cùng tác động vào tồn kho. Khóa hàng tại owner Site và các operation có định danh giúp kiểm soát xung đột, xử lý retry và tránh ghi lặp. Khi dữ liệu phân tán chưa đủ điều kiện an toàn, thao tác cần trả lỗi rõ ràng thay vì chọn owner tùy ý.

Về bảo mật, API xác thực và kiểm tra vai trò/quyền sở hữu, runtime SQL dùng role hạn chế và thông tin kết nối được cung cấp qua môi trường. Tệp media đi qua gateway của ứng dụng, không đòi hỏi mở bucket công khai. Trường mật khẩu, token và dữ liệu tài chính không được đưa sang kho tìm kiếm chỉ vì thuận tiện truy vấn.

Về hiệu năng và vận hành, hệ thống cần có Index phù hợp truy vấn, phân trang, kiểm tra readiness và trạng thái worker, khả năng theo dõi backlog và mã lỗi. Khi một kho phụ trợ gặp sự cố, phạm vi chức năng bị ảnh hưởng phải được xác định. Ví dụ graph không hoạt động có thể làm tìm kiếm đồ thị tạm ngưng, trong khi các đường SQL đủ điều kiện vẫn có thể phục vụ.

Về khả năng bảo trì, schema, Index và hợp đồng phân phối phải có phiên bản, checksum và công cụ kiểm tra sai lệch. Tính khả dụng cao, tự động failover, tải đồng thời lớn và các ngưỡng SLA là mục tiêu cần nghiệm thu riêng; hiện chưa có đủ bằng chứng để coi đó là đặc tính đã đạt.

### 2.1.3. Yêu cầu về quản lý và lưu trữ dữ liệu

Mỗi nhóm dữ liệu phải có một nguồn quyết định cuối cùng. Giá, tồn kho, trạng thái mua bán và giao dịch thuộc PostgreSQL. `attributes`, `tags`, annotation ảnh và một số trường mở rộng thuộc MongoDB. Nội dung nhị phân ảnh/video/avatar thuộc MinIO. Node, relationship và chỉ mục tìm kiếm trong Neo4j là dữ liệu suy diễn từ nguồn, có thể tạo lại.

Các kho dùng định danh nghiệp vụ ổn định như `product_id`, `image_id`, `order_id`; thay đổi Site không làm đổi định danh sản phẩm. Một tham chiếu media phải chỉ rõ bucket lưu trữ và object key. Bộ dữ liệu seed được nhận diện bằng dataset, run và fingerprint để phát hiện thay đổi ngoài dự kiến.

Tính toàn vẹn được kiểm tra theo từng lớp: ràng buộc SQL tại mỗi database; hợp đồng và logic ứng dụng giữa Core với Site; validator BSON trong MongoDB; constraint khóa trong Neo4j; kiểm tra tham chiếu và checksum đối tượng. Không có FK SQL trực tiếp xuyên PostgreSQL–MongoDB–MinIO–Neo4j.

## 2.2. Sơ đồ Use Case

Hệ thống có sáu nhóm tác nhân chính: khách vãng lai, người mua, người bán, kiểm duyệt viên, quản trị viên và người vận hành. PayPal cùng dịch vụ thư/hỗ trợ là tác nhân ngoài hệ thống. Hình 2.1 nhóm các ca sử dụng để trình bày phạm vi chức năng; những điều kiện chi tiết được mô tả trong bảng và luồng nghiệp vụ.

![Hình 2.1. Use Case tổng quát của OldShop](assets/hinh_2_1_use_case.png)

| Ca sử dụng tiêu biểu | Tác nhân và điều kiện | Luồng xử lý chính và kết quả |
| --- | --- | --- |
| Đăng tin bán | Người dùng đã xác thực | Nhập nội dung, tải media, cấp ID và xác định Bucket, ghi tại owner; tin đi qua quy trình kiểm duyệt |
| Thêm giỏ hàng | Người mua hợp lệ, sản phẩm có thể mua | Xác định owner, khóa sản phẩm, giữ tồn kho; Core ghi mục giỏ và reservation reference |
| Đặt hàng | Có giỏ hợp lệ và địa chỉ thuộc người mua | Kiểm tra giá/tồn kho/voucher, ghi đơn và snapshot tại Core, chốt reservation; lưu kết quả operation |
| Tìm ảnh | Người xem catalogue | Chuyển truy vấn sang graph full-text, lấy ID ứng viên, kiểm tra lại SQL/Mongo rồi trả thông tin media |
| Chuyển Bucket | Người vận hành có quyền CLI | Lập kế hoạch, đóng ghi nguồn, sao chép/kiểm chứng và đổi mapping; đích trở thành owner |

Sơ đồ được giản lược từ `02_use_case.mmd`. Quyền quản trị nghiệp vụ qua giao diện và quyền vận hành dữ liệu qua CLI được phân biệt vì chúng có phạm vi tác động khác nhau. [TL05]

## 2.3. Mô hình thực thể – liên kết khái niệm (Conceptual ERD)

Người dùng liên kết với vai trò, địa chỉ và giỏ hàng. Người bán tạo nhiều sản phẩm; mỗi sản phẩm thuộc một danh mục và có nhiều ảnh. Một đơn hàng gồm các chi tiết ghi lại số lượng và giá tại thời điểm mua. Giao dịch thanh toán gắn với đơn, còn đánh giá/báo cáo gắn với người gửi và sản phẩm.

![Hình 2.2. ERD khái niệm giản lược](assets/hinh_2_2_erd.png)

ERD này thể hiện quan hệ nghiệp vụ, không khẳng định tất cả thực thể cùng nằm trong một database. `product` ở owner Site, trong khi đơn và thông tin người dùng có nguồn chính tại Core. Liên kết giữa dữ liệu giao dịch và sản phẩm được hỗ trợ bằng `catalogue_directory` cùng logic ứng dụng. Hồ sơ JSON và object media là phần mở rộng của mô hình, được liên kết bằng định danh.

Các lực lượng liên kết quan trọng gồm: người dùng–vai trò là nhiều–nhiều thông qua `user_role`; người bán–sản phẩm, danh mục–sản phẩm, sản phẩm–ảnh, đơn–chi tiết và đơn–giao dịch là một–nhiều. Một người dùng có tối đa một giỏ theo ràng buộc unique; một sản phẩm có thể xuất hiện trong nhiều chi tiết đơn ở các thời điểm khác nhau. Cấu trúc `order_fulfillment` cho phép quản lý phần thực hiện đơn theo từng người bán. [TL05], [TL06]

## 2.4. Lựa chọn công nghệ và mô hình lưu trữ dữ liệu

### 2.4.1. Cơ sở dữ liệu quan hệ – PostgreSQL

PostgreSQL đáp ứng nhu cầu giao dịch và dữ liệu có cấu trúc bằng PK, FK, CHECK, UNIQUE, transaction, khóa hàng và trigger. Dự án theo hướng SQL-first: file SQL và migration là nguồn định nghĩa schema, ORM ánh xạ lên schema đã được quản lý.

Core sử dụng PostgreSQL cho tài khoản, ví, giỏ, đơn, thanh toán và danh mục điều phối. Owner Site dùng PostgreSQL cho sản phẩm, ảnh tham chiếu, reservation và stock operation. Cùng công nghệ ở Core/Site giúp tái sử dụng cơ chế ràng buộc và triển khai FDW cho báo cáo, nhưng vẫn cần giao thức ứng dụng để phối hợp các database độc lập. [TL04], [TL06]

### 2.4.2. Cơ sở dữ liệu tài liệu – MongoDB

MongoDB phù hợp các trường mở rộng theo loại hàng, danh sách tags, annotation và các bản đọc dạng document. Mô hình nhúng cho phép đọc một hồ sơ sản phẩm hoặc snapshot đơn mà giảm số lần ghép dữ liệu tại thời điểm truy vấn.

Dự án duy trì sáu hợp đồng document nghiệp vụ và tạo validator BSON từ model Pydantic. Cách tiếp cận này cho phép dữ liệu linh hoạt trong `attributes` nhưng vẫn ràng buộc phần khung. Schema validation kiểm tra kiểu và miền giá trị document; quan hệ với sản phẩm tại SQL vẫn cần ứng dụng và đối soát xử lý. [TL07], [TLC3](https://www.mongodb.com/docs/manual/core/schema-validation/)

### 2.4.3. Lưu trữ đối tượng – MinIO

MinIO tách dữ liệu nhị phân khỏi bảng và document. SQL/MongoDB chỉ giữ URL hoặc bucket/key cùng metadata cần thiết, trong khi ứng dụng đọc và ghi byte qua lớp `StorageBackend`. Hệ thống duy trì hợp đồng `/media/...` để frontend không phụ thuộc trực tiếp cách cài đặt lưu trữ.

Các nhóm ảnh sản phẩm, video sản phẩm và avatar được tách bucket. Sự tách biệt này hỗ trợ chính sách truy cập và vòng đời theo loại nội dung, nhưng không đồng nghĩa mỗi Bucket phân phối sản phẩm có một bucket MinIO tương ứng. Hai khái niệm này được sử dụng ở hai lớp khác nhau. [TL08]

### 2.4.4. Cơ sở dữ liệu đồ thị – Neo4j

Neo4j tổ chức các quan hệ như người bán–sản phẩm, sản phẩm–danh mục, sản phẩm–ảnh, người mua–đơn và đơn–sản phẩm. Đồ thị hỗ trợ truy vấn liên quan và full-text trên metadata ảnh.

Dự án tạo khóa duy nhất cho từng loại node và full-text index `image_metadata_text`. Truy vấn full-text phải gọi thủ tục tương ứng; nó không tự thay thế mọi truy vấn `MATCH`. Kết quả graph là tập ứng viên cần kiểm tra lại theo nguồn hiện hành. [TL09], [TLC4](https://neo4j.com/docs/cypher-manual/current/indexes/search-indexes/full-text-indexes/)

## 2.5. Kiến trúc tổng thể hệ thống

### 2.5.1. Kiến trúc lưu trữ đa mô hình (Polyglot Persistence)

Frontend Angular gửi yêu cầu đến FastAPI qua Nginx. Backend xử lý xác thực và nghiệp vụ, truy cập Core, xác định owner Site khi làm việc với sản phẩm, sử dụng MongoDB cho phần document và MinIO cho media. Worker đọc các sự kiện đã ghi cùng transaction nguồn để cập nhật MongoDB và Neo4j.

![Hình 2.3. Kiến trúc Polyglot tổng quát](assets/hinh_2_3_kien_truc.png)

Ranh giới đồng bộ chính gồm ba phần: transaction cục bộ tại SQL; thao tác liên Core–Site có nhật ký để phục hồi; bản chiếu sang MongoDB/Neo4j có độ trễ. Hệ thống không dùng một transaction ACID chung cho bốn loại kho dữ liệu. Phân định này giúp lựa chọn đúng nguồn khi đọc dữ liệu nhạy cảm như giá và trạng thái đơn. [TL02], [TL04]

### 2.5.2. Phân định quyền sở hữu dữ liệu giữa các hệ lưu trữ

| Nhóm dữ liệu | Nguồn sở hữu | Bản sao hoặc tham chiếu | Quy tắc ghi |
| --- | --- | --- | --- |
| Danh tính, quyền, ví, địa chỉ, giỏ, đơn, thanh toán | PostgreSQL Core | Snapshot MongoDB; node/edge Neo4j khi cần | Nghiệp vụ trung tâm và transaction Core |
| Giá, số lượng, trạng thái sản phẩm, ảnh tham chiếu | PostgreSQL owner Site | Directory Core; document và graph | Chỉ owner có lease/epoch hợp lệ |
| Thuộc tính, tags, annotation và revision metadata | MongoDB | Thuộc tính phục vụ tìm kiếm Neo4j | API metadata; ETL không ghi đè trường Mongo sở hữu |
| Byte ảnh, video, avatar | MinIO | URL SQL; bucket/key MongoDB; khóa ảnh trong graph | Storage abstraction và quy trình cleanup |
| Quan hệ và văn bản tìm kiếm suy diễn | Neo4j | ID nguồn để kiểm tra lại | Worker/projection, có thể rebuild |
| Mapping, operation, seed ledger, graph generation | PostgreSQL Core | Dấu nhận diện ở các kho | CLI có kiểm soát và giao thức điều phối |

MongoDB còn sở hữu một số trường phụ trợ như `reviews.status/moderation/evidence` và `contact_messages.attachments` theo mapping hiện tại. Trạng thái kiểm duyệt ở bản đọc không được suy diễn thành quyền thay đổi tùy ý dữ liệu nguồn PostgreSQL. Nội dung liên hệ nhạy cảm vẫn được giữ tại PostgreSQL; document hiện hành sử dụng chuỗi thay thế cho phần nội dung. [TL07], [TL10]

### 2.5.3. Chiến lược phân tán và đồng bộ dữ liệu

Sản phẩm được gán một trong 256 Bucket theo `seller_id`. Core quản lý ánh xạ Bucket–owner, directory sản phẩm và phiên bản quyền sở hữu; Site lưu hàng dữ liệu thực cùng các mảnh dẫn xuất. Cùng người bán luôn ánh xạ về cùng Bucket theo hợp đồng băm, giúp gom dữ liệu liên quan và giảm số nơi cần truy cập cho một catalogue người bán.

Khi owner thay đổi, hệ thống đóng ghi Bucket nguồn, sao chép và kiểm chứng rồi đổi mapping. Bản giữ lại tại nguồn là shadow phục hồi, không được tính là owner trong báo cáo. Các bản đọc MongoDB và Neo4j dùng định danh sản phẩm nên không cần đổi ID khi di chuyển Site.

Đồng bộ sang kho chuyên biệt sử dụng Outbox và delivery riêng theo đích. Worker có thể thử lại một thao tác vì vậy upsert/MERGE và kiểm revision phải có tính lặp an toàn. FDW phục vụ hợp nhất SQL chỉ đọc; nó không thay thế tuyến ghi nghiệp vụ hoặc tạo snapshot nhất quán trên toàn bộ các kho. [TL02], [TL04], [TL10]

# CHƯƠNG 3. THIẾT KẾ VÀ TRIỂN KHAI HỆ THỐNG

## 3.1. Thiết kế cơ sở dữ liệu quan hệ PostgreSQL

### 3.1.1. Mô hình dữ liệu quan hệ

Mô hình quan hệ được chia thành các miền dữ liệu có quan hệ chặt chẽ. Miền định danh gồm `user_core`, `user_profile`, `user_secret`, `user_wallet`, `role`, `user_role`. Miền thương mại gồm danh mục, sản phẩm, ảnh, giỏ, đơn, chi tiết đơn, thanh toán, voucher và đánh giá. Miền vận hành gồm nhật ký, Outbox, registry Site, directory và các bảng điều phối Bucket.

Core và Site không đơn thuần là hai bản sao có cùng trách nhiệm. Core quyết định dữ liệu trung tâm và vị trí logic của sản phẩm. Site quyết định giá trị hiện hành của những sản phẩm thuộc lease đang có hiệu lực. Những bảng tham chiếu cần cho FK cục bộ có thể được provision tại Site; điều đó không làm Site trở thành nguồn chính của mọi trường người dùng hoặc danh mục.

Ở mức ứng dụng, `backend/app/buckets/catalogue.py` thực hiện truy cập sản phẩm theo owner, còn `commerce.py` phối hợp giỏ và đơn với reservation. Các model SQLAlchemy của ứng dụng và SQL migration phải được xem cùng nhau vì schema Bucket bổ sung trường/bảng ngoài schema ban đầu. [TL04], [TL06]

### 3.1.2. Cấu trúc bảng, khóa và ràng buộc toàn vẹn

| Bảng hoặc nhóm bảng | Khóa và liên kết chính | Ràng buộc đáng chú ý |
| --- | --- | --- |
| user_core và các bảng con | user_id; PK/FK ở profile, secret, wallet | Email/username unique; bí mật và số dư được tách riêng |
| role, user_role | role_id; PK ghép user_id–role_id | Không lặp cùng một phép gán vai trò |
| category | category_id; parent_id tham chiếu category | Tổ chức cây danh mục |
| product | product_id; seller_id, category_id, bucket_id | Kiểm giá/số lượng và trạng thái; owner guard bằng lease/epoch |
| product_image | image_id; product_id tại cùng Site | Tham chiếu sản phẩm, thứ tự và cờ ảnh chính |
| shopping_cart, shopping_cart_item | cart_id; cart_item_id | Một giỏ/người dùng; unique cart_id–product_id trong Bucket mode |
| order, order_detail | order_id; order_detail_id | Số lượng dương, snapshot giá và sản phẩm; FK product qua directory |
| transaction, payment_intent | transaction_id; payment intent theo DDL | Theo dõi giao dịch và tiến trình tương tác nhà cung cấp |
| stock_reservation, stock_operation | reservation_id; operation_id | Reservation held/committed/released; request hash và kết quả thao tác |
| bucket_assignment, bucket_lease | bucket_id | Bucket thuộc 0..255; epoch và trạng thái hợp lệ |

DDL không chỉ khai báo khóa mà còn cài đặt trigger bảo vệ nghiệp vụ. Trigger owner chặn ghi khi lease không `active` hoặc epoch không khớp; cấm đổi trực tiếp định danh sản phẩm, người bán và Bucket. Trigger ảnh tác động revision của sản phẩm để bản chiếu nhận biết thay đổi. Trigger kiểm tra việc tự mua được điều chỉnh để lấy người bán từ directory tại Core.

Do PostgreSQL không cung cấp FK trực tiếp tới bảng của một database khác theo cách FK cục bộ, `order_detail`, `shopping_cart_item` và `review` trong Core tham chiếu `catalogue_directory`. Quan hệ giữa directory và sản phẩm thật được kiểm bằng định tuyến, lifecycle và các lệnh verify. Đây là ranh giới toàn vẹn cần theo dõi khi phân tán dữ liệu. [TL06]

### 3.1.3. Tổ chức cơ sở dữ liệu Core và các Site

Core `oldshop_core` lưu `site_registry`, `bucket_assignment`, `catalogue_directory`, bộ cấp ID, seed ledger, nhật ký chuyển Bucket và `commerce_operation` cùng dữ liệu thương mại trung tâm. Tại Site A/B/C, `product`, `product_image`, `stock_reservation`, `stock_operation` và lease là các dữ liệu phục vụ owner.

`bucket_installation` ghi danh tính installation, Site và digest hợp đồng. Các migration mới ràng buộc Site với UUID của Core để giảm nguy cơ kết nối nhầm database có schema giống nhau. Backend chỉ lấy DSN từ cấu hình, không nhận địa chỉ database tùy ý từ request.

Với phân công khởi tạo, Bucket 0–127 thuộc A và 128–255 thuộc B; C có thể chưa sở hữu Bucket nào. Phân công này có thể thay đổi sau thao tác move. Vì vậy kiểm tra tính đúng đắn phải dựa mapping hiện hành và epoch, không dựa cố định vào dải ban đầu. [TL02], [TL04], [TL06]

## 3.2. Thiết kế cơ sở dữ liệu tài liệu MongoDB

### 3.2.1. Cấu trúc các Collection

MongoDB chứa sáu collection nghiệp vụ được định nghĩa thống nhất trong `DOCUMENT_MODELS`. Ngoài ra có collection phục vụ lỗi ETL, trạng thái Index hoặc nhận diện installation; chúng không được tính thành hợp đồng nghiệp vụ thứ bảy.

| Collection | Mục đích | Khóa nghiệp vụ và thành phần chính |
| --- | --- | --- |
| product_details | Hồ sơ mở rộng và bản đọc sản phẩm | product_id, category_id, attributes, tags, images, image_metadata |
| reviews | Bản đọc đánh giá/báo cáo | review_id, product_id, buyer_id, type, rating, moderation |
| order_snapshots | Bản đọc đơn hàng | order_id, buyer, items, payments, các tổng tiền và trạng thái |
| system_logs | Bản đọc nhật ký hệ thống | log_id, created_at, actor_id, action, payload |
| violation_logs | Bản đọc nhật ký vi phạm | log_id, target_user_id, reason, action_taken |
| contact_messages | Bản đọc phản hồi/liên hệ | feedback_id, subject, status, attachments; nội dung được thay thế |

`product_details` không phải bảng giá hoặc bảng tồn kho độc lập. Document có thể phản ánh mô tả, danh mục và media, nhưng ứng dụng vẫn phải lấy các giá trị giao dịch quyết định từ SQL. Snapshot đơn cũng cần phân biệt dữ liệu lịch sử như `price_at_purchase_vnd` với các trường hậu tố `_current` được lấy từ trạng thái sản phẩm hiện hành. [TL07], [TL10]

### 3.2.2. Thiết kế cấu trúc JSON/BSON

Mọi document nghiệp vụ có `_id`, `schema_version` và cờ `deleted`. Các định danh được giữ kiểu số nguyên, timestamp được chuẩn hóa khi chuyển sang BSON Date, còn tiền trong snapshot được biểu diễn bằng số nguyên VND. Ví dụ dưới đây minh họa hình dạng JSON của một document sản phẩm; ID và nội dung chỉ phục vụ giải thích cấu trúc.

```json
{
  "_id": "product:100000",
  "schema_version": 1,
  "deleted": false,
  "product_id": 100000,
  "category_id": 1,
  "description": "Sản phẩm đã qua sử dụng, mô tả đúng tình trạng",
  "attributes": {"brand": "Nhãn minh họa", "color": "đen"},
  "tags": ["đồ cũ", "điện tử"],
  "images": [],
  "image_metadata": [],
  "metadata_revision": 0,
  "graph_pending_revision": null,
  "updated_at": "2026-11-27T00:00:00Z"
}
```

JSON trên dùng chuỗi ISO 8601 để người đọc xem được; khi lưu thực tế, trường thời gian phải là BSON Date theo validator. Các thuộc tính `dimensions`, `condition`, `video_url` và `etl` là phần tùy chọn trong hợp đồng. Phụ lục B trình bày thêm cấu trúc nhúng và quy tắc giá trị.

`metadata_revision` thể hiện phiên bản nội dung Mongo sở hữu. `graph_pending_revision` đánh dấu phiên bản đang cần chuyển sang graph. Việc tách revision metadata với revision catalogue giúp tránh coi thay đổi annotation và thay đổi tồn kho là cùng một chuỗi phiên bản. [TL07], [TL10]

### 3.2.3. Mô hình nhúng và tham chiếu (Embedding và Referencing)

Embedding được dùng khi các thành phần thường đọc cùng nhau và có phạm vi gắn với một thực thể. Ví dụ `images`, `image_metadata`, `dimensions` và `condition` được đặt trong document sản phẩm; `buyer`, `items`, `payments` được đặt trong snapshot đơn. Nhờ đó một truy vấn có thể lấy đủ ngữ cảnh hiển thị mà không nối nhiều collection.

Referencing được dùng để nối sang nguồn khác hoặc thực thể có vòng đời riêng. `product_id`, `review_id`, `order_id` liên kết với SQL; `bucket` và `key` liên kết byte ở MinIO; `image_id` nối metadata ảnh với ảnh nguồn. Các tham chiếu này không tự tạo ràng buộc FK MongoDB–PostgreSQL nên phải được kiểm tại API, ETL và verify.

Mô hình nhúng có chi phí cập nhật và tăng kích thước document. Hợp đồng hiện tại giới hạn `image_metadata` tối đa 1.000 phần tử; các mảng khác không vì thế mà được giả định có giới hạn ứng dụng tương tự. Cần giám sát kích thước và thiết kế lại nếu dữ liệu thật tăng vượt đặc điểm sử dụng của đồ án. [TL07]

### 3.2.4. Kiểm soát cấu trúc và tính hợp lệ của Document

Lớp kiểm tra đầu tiên là Pydantic với cấu hình strict, cấm trường ngoài hợp đồng, cấm NaN/Infinity và đặt miền giá trị cho ID, tiền, kích thước, rating. Lớp thứ hai là `$jsonSchema` của MongoDB được sinh từ cùng model qua `mongo_schema.py`, giảm nguy cơ định nghĩa Python và BSON lệch nhau.

Một số quy tắc liên trường được bổ sung riêng. Ví dụ `type=report` đi với `rating=0`, còn đánh giá thông thường có rating 1–5. Dữ liệu ETL cũng được kiểm subtotal, tổng tiền và nguồn thời gian trước khi nạp. Một document có hình dạng đúng vẫn có thể sai nghiệp vụ, nên validator không thay thế toàn bộ kiểm tra chuyển đổi.

Khi provisioning, công cụ tạo hoặc cập nhật collection, validator và Index theo cấu hình. Dữ liệu lỗi không được bỏ qua âm thầm; quy trình đồng bộ lưu mã lỗi và để lại khả năng đối soát/thử lại. [TL07], [TL10]

## 3.3. Thiết kế hệ thống lưu trữ đối tượng MinIO

### 3.3.1. Tổ chức Bucket và Object

Theo giá trị mặc định trong cấu hình ứng dụng, MinIO có ba bucket: `product-images`, `product-videos`, `user-avatars`. Object key sử dụng các không gian đường dẫn `products/...`, `videos/products/...` và `users/...`; hàm `bucket_for()` chọn bucket tương ứng.

| Bucket mặc định | Nhóm key | Dữ liệu |
| --- | --- | --- |
| product-images | products/... | Ảnh tin bán và ảnh seed |
| product-videos | videos/products/... | Video sản phẩm, hợp đồng hiện tại dùng MP4 |
| user-avatars | users/... | Ảnh đại diện người dùng |

Định danh object là cặp bucket–key, không phải chỉ tên tệp. Key trong môi trường Bucket có thể được tạo để hạn chế va chạm; người đọc không nên suy ngược quyền sở hữu sản phẩm từ tên tệp. Bucket phân phối SQL được đánh số 0..255 là đơn vị định tuyến dữ liệu; bucket MinIO là container object và có số lượng, ý nghĩa khác. [TL08]

### 3.3.2. Quản lý hình ảnh, video và metadata

Lớp lưu trữ chung hỗ trợ backend LocalStorage hoặc MinioStorage, kiểm đường dẫn và loại nội dung trước khi thao tác. Ảnh được xử lý qua hợp đồng upload của ứng dụng. Video có khả năng đọc HEAD và Range để trình duyệt kiểm tra dung lượng và tua nội dung mà không phải tải lại toàn bộ.

Metadata được phân chia theo mục đích. SQL lưu thông tin ảnh phục vụ nghiệp vụ như sản phẩm cha, URL, thứ tự, ảnh chính và metadata kỹ thuật sau migration. MongoDB lưu annotation có thể chỉnh sửa như caption, description; Neo4j nhận phần văn bản đã chuẩn hóa để tìm kiếm. MinIO giữ byte và thông tin object, không thay thế các quy tắc nghiệp vụ trên.

Cleanup phải kiểm tham chiếu trước khi xóa. Một object có thể được nhiều sản phẩm hoặc Site trong cùng installation dùng chung, đặc biệt với asset seed. Việc một Site không còn bản ghi ảnh không đủ để kết luận object không còn được sử dụng. Các shadow còn giữ sau move cũng được tính đến theo hướng ưu tiên tránh mất byte. [TL08], [TL10]

### 3.3.3. Liên kết dữ liệu giữa MinIO và các cơ sở dữ liệu

Khi upload thành công, ứng dụng nhận đường dẫn `/media/...`, lưu tham chiếu SQL và phát sự kiện cập nhật sản phẩm. ETL chuyển đường dẫn này thành `ObjectReference` gồm bucket/key cho MongoDB. Graph liên kết node ảnh với node sản phẩm bằng `image_id`; dữ liệu hiển thị cuối cùng vẫn được xác minh qua nguồn.

Di chuyển Bucket SQL không tự chuyển byte sang máy chứa Site mới, bởi các Site dùng chung MinIO trong topology hiện tại. Đây là ưu điểm về tính ổn định của tham chiếu nhưng cũng là phụ thuộc tập trung: nếu MinIO trên A lỗi, Site B có thể còn dữ liệu quan hệ mà media vẫn không đọc được.

Sao lưu cần bảo toàn bucket, key và checksum byte. Chỉ phục hồi SQL/MongoDB với URL đúng chưa đủ để coi media đã được phục hồi. [TL02], [TL08]

## 3.4. Thiết kế cơ sở dữ liệu đồ thị Neo4j

### 3.4.1. Mô hình Node và Relationship

Graph có bảy nhóm node nghiệp vụ: `User`, `Product`, `Image`, `Category`, `Order`, `OrderItem`, `Review`. Các node điều khiển installation/schema không phải thực thể kinh doanh. Relationship được tạo bằng MERGE theo định danh nguồn để hỗ trợ projection lặp lại.

![Hình 3.1. Mô hình đồ thị nghiệp vụ giản lược](assets/hinh_3_1_graph.png)

| Relationship | Chiều liên kết | Ý nghĩa |
| --- | --- | --- |
| SELLS | User → Product | Người dùng đăng bán sản phẩm |
| IN_CATEGORY | Product → Category | Sản phẩm thuộc danh mục |
| HAS_IMAGE | Product → Image | Ảnh gắn với sản phẩm |
| PLACED | User → Order | Người mua tạo đơn |
| HAS_ITEM | Order → OrderItem | Chi tiết thuộc đơn |
| OF_PRODUCT | OrderItem → Product | Chi tiết nhắc đến sản phẩm |
| WROTE, REVIEWS | User → Review → Product | Người dùng viết đánh giá/báo cáo về sản phẩm |

Graph không được dùng để trừ tồn kho hay chốt thanh toán. Nó cung cấp quan hệ và ID ứng viên phục vụ khai thác, trong khi quyết định giao dịch vẫn thuộc SQL. [TL09]

### 3.4.2. Định danh và tổ chức dữ liệu đồ thị

Mỗi node nghiệp vụ có `key` gồm namespace, loại thực thể và ID. Namespace gắn với dataset và generation, ví dụ `demo-v3-polyglot:g1`; nhờ đó cùng ID nguồn ở các bộ dữ liệu hoặc lần rebuild không vô tình hợp nhất thành một node.

Các constraint unique trên `key` được định nghĩa cho bảy label. `graph_projection_state` tại Core ghi generation đang hoạt động hoặc đang rebuild; consumer phải dùng đúng generation. Dấu nhận diện installation trong graph còn giúp phát hiện namespace đã thuộc Core khác.

Khi rebuild, hệ thống chuyển trạng thái, nạp lại projection và chỉ công bố active khi tiến trình phù hợp. Generation cũ có thể được giữ phục vụ đối chiếu. Chuyển generation là thao tác điều phối, không chỉ đổi biến cấu hình của một tiến trình đơn lẻ. [TL06], [TL09], [TL10]

### 3.4.3. Tìm kiếm hình ảnh dựa trên metadata

Tìm kiếm ảnh trong dự án là tìm văn bản mô tả ảnh, không phải nhận dạng nội dung pixel. Caption, description và văn bản liên quan được chuẩn hóa thành `search_text` cùng bản xử lý dấu `search_text_folded`. Full-text index `image_metadata_text` áp dụng cho các trường này trên label `Image`, dùng analyzer `standard-no-stop-words` theo DDL.

API chuyển truy vấn sang `db.index.fulltext.queryNodes`, lọc namespace và trạng thái graph rồi lấy ảnh/sản phẩm ứng viên. Sau đó ứng dụng kiểm tra lại quyền hiển thị, dữ liệu sản phẩm và revision metadata qua SQL/MongoDB để hạn chế kết quả cũ hoặc sai quyền.

Độ trễ đồng bộ có thể khiến ảnh vừa cập nhật chưa xuất hiện ngay trong graph. Revalidation giúp loại bỏ kết quả không còn hợp lệ, nhưng không tự bổ sung mọi kết quả chưa được index. Vì vậy tính đầy đủ tức thời của tìm kiếm không được đảm bảo như một truy vấn transaction nguồn. [TL09]

### 3.4.4. Truy vấn và gợi ý sản phẩm liên quan

Hàm related hiện hành lấy sản phẩm khác cùng danh mục, có khả năng hiển thị và khác người bán với sản phẩm gốc. Sau đó truy vấn đếm số đơn hoàn tất chứa cả hai sản phẩm; trong mã nguồn điều kiện dùng `o.status=3` và đơn chưa bị xóa. Kết quả được sắp theo số đơn chung giảm dần rồi ID tăng dần.

Cách làm này kết hợp độ gần về danh mục với tín hiệu đồng xuất hiện trong đơn. Khi chưa có lịch sử mua chung, các sản phẩm cùng danh mục vẫn có thể là ứng viên với số đếm bằng không. Đây là gợi ý dựa trên quy tắc và quan hệ hiện có, chưa phải mô hình học máy cá nhân hóa.

Backend tiếp tục kiểm tra ứng viên từ graph trước khi trả về. Đánh giá chất lượng gợi ý cần dữ liệu hành vi, chỉ số phù hợp và phản hồi người dùng; số node hoặc việc API trả HTTP 200 chưa chứng minh gợi ý hữu ích. [TL09]

## 3.5. Thiết kế kiến trúc cơ sở dữ liệu phân tán

### 3.5.1. Phân mảnh ngang và tái dựng dữ liệu

Phân mảnh ngang chia tập hàng sản phẩm theo owner Bucket, giữ các thuộc tính của quan hệ tương ứng. Gọi D là directory sản phẩm hợp lệ, B(p) là Bucket của sản phẩm p và Owner(b) là owner hiện hành. Mảnh của Site s được xác định như sau:

```text
P_s = { p | p thuộc D và Owner(B(p)) = s }
P_active = P_A ∪ P_B ∪ P_C
P_s ∩ P_t = ∅ với hai owner khác nhau s và t
```

![Hình 3.2. Phân mảnh ngang theo Bucket và tái dựng owner](assets/hinh_3_2_phan_manh_ngang.png)

Tính đầy đủ yêu cầu mọi sản phẩm trong phạm vi kiểm chứng có đúng hàng nguồn tại owner, không thiếu so với directory/manifest. Tính tách biệt được hiểu trên các owner có hiệu lực. Sau move, nguồn có thể còn shadow nên hợp toàn bộ hàng vật lý của mọi database sẽ đếm trùng; phép tái dựng phải lọc lease, epoch và mapping.

`product_image` và `stock_reservation` là mảnh dẫn xuất theo sản phẩm. Các operation tồn kho liên quan cũng được chuyển để việc retry sau cutover không làm mất lịch sử lặp an toàn. [TL04], [TL06]

### 3.5.2. Phân mảnh dọc người dùng và tính không mất mát

Migration `003_vertical_split.sql` tách bảng người dùng ban đầu thành bốn nhóm cột có chung `user_id`: identity/trạng thái tại `user_core`, hồ sơ tại `user_profile`, bí mật tại `user_secret`, số dư tại `user_wallet`. Quá trình này diễn ra trong cùng một PostgreSQL database; không phải bằng chứng phân phối từng nhóm cột sang bốn máy.

![Hình 3.3. Phân mảnh dọc và tái dựng người dùng](assets/hinh_3_3_phan_manh_doc.png)

View chỉ đọc `users_full` tái dựng 20 cột ban đầu bằng INNER JOIN trên `user_id`. Vì `user_id` là PK ở mỗi bảng, phép nối không nhân bản hàng khi dữ liệu thỏa khóa. Để tái dựng không mất hàng, mỗi user_core còn phải có đủ ba bảng con; FK chỉ ngăn bảng con mồ côi, không bắt buộc mọi core có bảng con.

Migration lưu ảnh chụp bảng trước khi tách và kiểm `EXCEPT ALL` theo cả hai chiều với view sau tách. Hàm tạo người dùng ghi đủ các mảnh trong một transaction. Khi kiểm tra vận hành, cần phát hiện thiếu bảng con và quyền đọc view, đặc biệt vì view gồm cả trường nhạy cảm. [TL06]

### 3.5.3. Phân vùng bảng (Table Partitioning)

Migration `002_partitioning.sql` chuyển bảng `order` thành bốn HASH partition theo `order_id`, tên `order_h0` đến `order_h3`. Một truy vấn có điều kiện phù hợp trên khóa phân vùng có thể loại bỏ các partition không liên quan. Đây là phân vùng trong một database, tách biệt với phân mảnh sản phẩm giữa các Site.

`system_log` được RANGE partition theo `created_at` với các khoảng tháng và một default partition. Khóa chính chuyển thành `(log_id, created_at)` để phù hợp cấu trúc phân vùng. Truy vấn thời gian nên dùng khoảng nửa mở, ví dụ từ đầu tháng này đến trước đầu tháng sau, để khớp biên partition rõ ràng.

Migration kiểm tra dữ liệu trước/sau bằng `EXCEPT ALL`, bảo toàn FK và sequence. Công cụ `maintain_log_partitions.py` hỗ trợ duy trì partition. Lợi ích phụ thuộc kích thước và điều kiện truy vấn; không mặc định mọi truy vấn đều nhanh hơn chỉ vì bảng đã được partition. [TL06], [TLC1](https://www.postgresql.org/docs/16/ddl-partitioning.html)

### 3.5.4. Chiến lược phân phối dữ liệu theo Bucket

Bucket là đơn vị phân phối trung gian giữa người bán và Site. Hợp đồng `bucket-v2.json` cố định 256 Bucket, khóa phân phối `seller_id`, thực thể chính `product`, mảnh dẫn xuất `product_image` và `stock_reservation`. Việc đổi owner được quy định là thao tác migration.

Tách Bucket khỏi địa chỉ Site giúp thay đổi phân công mà không cần đổi hàm băm hoặc ID sản phẩm. Nhiều người bán có thể rơi vào cùng một Bucket; toàn bộ Bucket là đơn vị di chuyển nên kích thước thực của từng Bucket có thể khác nhau. Số Bucket đều giữa A/B không chứng minh số hàng hoặc tải đều.

Core giữ `seller_bucket`, `bucket_assignment`, `site_registry` và `catalogue_directory`. Các bảng này giúp kiểm tra cùng một hợp đồng giữa writer, seeder, importer, verifier và mover. Nếu từng công cụ tự dùng cách chia riêng, hệ thống có thể có dữ liệu đúng schema nhưng nằm sai owner. [TL04]

### 3.5.5. Thuật toán băm và định tuyến dữ liệu

Thuật toán thực tế lấy SHA-256 của chuỗi ASCII có tiền tố phiên bản, đọc 8 byte đầu theo unsigned big-endian rồi chia dư 256:

```python
digest = sha256(f"oldshop:seller:v1:{seller_id}".encode("ascii")).digest()
bucket_id = int.from_bytes(digest[:8], "big") % 256
```

Đây là hàm chọn Bucket, không phải chỉ mục HASH của PostgreSQL và cũng không trực tiếp chọn máy chủ. Tuyến đọc theo sản phẩm là `product_id → catalogue_directory.bucket_id → bucket_assignment → site_registry/DSN cấu hình`. Tuyến tạo sản phẩm sử dụng người bán để xác định Bucket trước khi ghi.

Các test vector đã lưu gồm seller 3 → Bucket 197, seller 8 → 94, seller 12 → 2, seller 101 → 37 và seller 202 → 75. Site transaction kiểm danh tính installation, digest, lease và `ownership_epoch`; route cũ bị từ chối khi epoch thay đổi. Khóa lease dạng FOR SHARE giữ điều kiện owner ổn định trong thao tác được bảo vệ. [TL04], [TL12]

### 3.5.6. Cơ chế chuyển Bucket giữa các Site

Công cụ `scripts.move_bucket` triển khai giao thức có thể tiếp tục sau gián đoạn. Trước khi áp dụng, plan ghi Bucket, nguồn, đích, epoch, revision mapping và instance đích. Khi apply, hệ thống xác nhận plan còn khớp thực tế để tránh ghi vào một database đích đã bị thay thế.

![Hình 3.4. Quy trình chuyển Bucket giản lược](assets/hinh_3_4_move_bucket.png)

Trình tự chính gồm: đặt mapping sang `moving`; đóng lease nguồn thành `frozen`; đọc snapshot sản phẩm, ảnh, reservation, stock operation; chuẩn bị lease `staging` tại đích; sao chép và so sánh dữ liệu chuẩn hóa; ghi checksum; đổi owner và tăng epoch/revision; mở lease đích và kết thúc operation. Nguồn giữ shadow frozen để hỗ trợ phục hồi.

Việc đóng lease chờ các thao tác giữ khóa trước đó hoàn tất, sau đó chặn giao dịch ghi mới cho Bucket. Nếu kiểm chứng khác nhau, nguồn tiếp tục frozen và mapping chưa mở phục vụ bình thường. Lệnh `resume` dùng operation đã lưu để hoàn tất tiến trình; không nên tự đổi tay mapping nhằm bỏ qua bước xác minh. Đây là chuyển có khoảng tạm ngưng ghi, chưa phải thuật toán di chuyển hoàn toàn trực tuyến. [TL04]

### 3.5.7. Hợp nhất dữ liệu phân tán bằng PostgreSQL FDW

`scripts.bucket_fdw` tạo kết nối reporting tới Site và view `bucket_reporting.product` tại Core. Mỗi nhánh đọc chỉ cung cấp hàng của owner đang có hiệu lực; phép UNION ALL hợp nhất các nhánh khi điều kiện đầy đủ được xác nhận. Role báo cáo chỉ có quyền đọc.

View phải kiểm identity, lease, epoch và trạng thái mapping. Khi Site mất kết nối hoặc một Bucket đang moving, việc báo lỗi giúp tránh trả tổng số sản phẩm thiếu nhưng có vẻ hợp lệ. FDW chỉ liên kết dữ liệu, không tạo bản sao tự phục hồi khi Site nguồn không còn truy cập được.

Kế hoạch truy vấn có thể đẩy filter/projection sang remote tùy điều kiện; cần đọc `Remote SQL` thay vì giả định mọi sort/join đều được đẩy xuống. Các transaction trên nhiều nguồn không phải snapshot nguyên tử toàn hệ. Đối soát yêu cầu nhất quán tại một mốc nên được thực hiện trong cửa sổ kiểm soát ghi. [TL02], [TL13], [TLC2](https://www.postgresql.org/docs/16/postgres-fdw.html)

### 3.5.8. Quản lý giao dịch và tính nhất quán dữ liệu

Tại owner Site, thao tác tồn kho khóa hàng `product` trước khi kiểm reservation và operation. Trạng thái reservation gồm `held`, `committed`, `released`; operation lưu request hash và kết quả, giúp nhận biết retry cùng yêu cầu hoặc xung đột nội dung.

Core ghi `commerce_operation` với định danh ổn định trước hoặc trong tiến trình phối hợp. Luồng đặt đơn có các giai đoạn giữ hàng, ghi đơn và chi tiết, chốt reservation, đánh dấu hoàn thành. Khi thất bại, hệ thống lưu trạng thái cần recovery hoặc compensation để Worker tiếp tục/giải phóng dữ liệu theo tiến trình đã biết. Chi tiết đơn giữ `product_snapshot` và giá lúc mua nhằm giảm phụ thuộc vào nội dung tin bán thay đổi về sau.

Thiết kế này bảo đảm transaction cục bộ và khả năng phục hồi cho quy trình liên database; không phải một distributed transaction hai pha bao trùm Core và các Site. Các lệnh đọc giữa nhiều bước có thể thấy trạng thái trung gian, nên API kiểm tra operation đang chờ và từ chối một số thao tác chồng lấn. MongoDB/Neo4j tiếp tục nhất quán sau cùng theo Outbox. [TL04], [TL10]

## 3.6. Thiết kế quy trình ETL và đồng bộ dữ liệu

### 3.6.1. Kiến trúc và các luồng ETL

ETL gồm nạp ban đầu, cập nhật tăng dần và đối soát/tái dựng. Phần dùng chung trong `backend/etl` định nghĩa nguồn, chuyển đổi và quyền sở hữu trường. Lớp `BucketSource` điều chỉnh cách lấy sản phẩm để đọc đúng owner, nhờ đó tái sử dụng sáu hợp đồng document cho target mới.

![Hình 3.5. Luồng ETL và đồng bộ tổng quát](assets/hinh_3_5_etl.png)

Có ba hướng chính: Core/Site SQL → MongoDB để tạo các read model; SQL và metadata MongoDB → Neo4j để dựng quan hệ và tìm kiếm; tham chiếu media → MinIO để kiểm tra, phục vụ hoặc cleanup object. Worker còn thực hiện heartbeat, recovery nghiệp vụ và hết hạn reservation. Các tác vụ này liên quan vận hành dữ liệu nhưng không phải mọi vòng Worker đều là một lần full ETL. [TL10]

### 3.6.2. Trích xuất, chuyển đổi và nạp dữ liệu

Ở bước trích xuất, nguồn lấy dữ liệu cùng các quan hệ cần thiết như ảnh của sản phẩm, chi tiết và thanh toán của đơn. Với sản phẩm Bucket, dữ liệu được định tuyến qua catalogue thay vì đọc một bảng local mặc định. Khi sản phẩm không còn, bản chiếu xử lý tombstone hoặc đánh dấu xóa tùy loại thực thể.

Ở bước chuyển đổi, hệ thống chuẩn hóa thời gian có kiểm thông tin nguồn, tiền VND, kích thước, văn bản hiển thị và URL media. `etl_time_origin` hỗ trợ phân biệt timestamp nguồn khi schema ban đầu dùng thời gian không kèm timezone. Dữ liệu không rõ nguồn thời gian hoặc không khớp invariant tiền được xử lý như vấn đề chất lượng; không tự giả định để có một document hợp lệ.

Ở bước nạp, MongoDB dùng upsert theo khóa nghiệp vụ; graph dùng MERGE và cập nhật quan hệ. Các trường do Mongo sở hữu được đặt mặc định khi insert, không bị full replay SQL ghi đè. Tính lặp an toàn đến từ selector ổn định, ownership field và kiểm phiên bản, không chỉ từ từ khóa upsert. [TL07], [TL10]

### 3.6.3. Đồng bộ dữ liệu giữa PostgreSQL, MongoDB và Neo4j

Thay đổi catalogue phát sinh sự kiện tại owner Site; thay đổi đơn, đánh giá và một số thực thể trung tâm phát sinh tại Core. `app_event` biểu diễn sự kiện nguồn, `app_delivery` biểu diễn trạng thái chuyển đến từng đích `mongo` hoặc `graph`. Outbox cũ tại Core tiếp tục phục vụ các read model dùng chung và được adapter tích hợp xử lý.

Khi cập nhật sản phẩm, Worker đọc trạng thái nguồn hiện hành rồi nạp projection. Khi metadata MongoDB thay đổi, document tăng `metadata_revision` và đặt `graph_pending_revision`. Worker đọc revision chờ, cập nhật graph và chỉ xóa dấu chờ khi đúng phiên bản đã xử lý; cập nhật mới phát sinh giữa chừng phải tiếp tục được giữ lại.

Hai đích được ACK độc lập. Neo4j gián đoạn không đồng nghĩa mọi delivery MongoDB phải dừng. Tuy nhiên một tác vụ graph cần metadata vẫn có phụ thuộc đọc MongoDB; khả năng tiếp tục của từng luồng phải được xem theo dependency thật của tác vụ. [TL10]

### 3.6.4. Cơ chế Outbox, Worker và xử lý lỗi

Outbox giải quyết khoảng hở giữa commit dữ liệu nguồn và phát yêu cầu đồng bộ: sự kiện được ghi trong cùng transaction SQL với thay đổi cần quan sát. Worker đọc các nhóm sự kiện đến hạn, lấy boundary là event lớn nhất của nhóm, xử lý và ACK các sự kiện nằm trong boundary đã bao phủ.

Cơ chế vận hành mang ngữ nghĩa xử lý có thể lặp. Nếu Worker ghi đích xong nhưng chưa ACK rồi dừng, lần sau có thể xử lý lại cùng dữ liệu. Mục tiêu vì vậy là kết quả lặp an toàn, không phải tuyên bố exactly-once trên mọi kho.

Trong incremental Bucket hiện tại, lỗi delivery làm tăng số lần thử, đặt lại `available_at` sau 15 giây và chuyển sang `dead` khi đạt điều kiện số lần thử trong mã nguồn. Lệnh `graph retry-dead` cho phép đưa tác vụ vào thử lại sau khi sửa nguyên nhân. Lỗi core Outbox có cơ chế theo dõi riêng; không nên suy rộng cùng một chính sách retry cho tất cả pipeline.

Worker dùng advisory lock điều phối vòng incremental, đồng thời ghi heartbeat vào Core. Trạng thái heartbeat quá 120 giây mặc định được coi là down trong mô tả vận hành. Khi reconcile hoặc backfill thủ công, cần dừng consumer để tránh ACK đan xen. [TL02], [TL10]

### 3.6.5. Kiểm soát phiên bản và tính nhất quán liên kho

| Trường hoặc định danh | Phạm vi kiểm soát | Vai trò |
| --- | --- | --- |
| contract digest | Core/Site/công cụ | Xác nhận cùng thuật toán và hợp đồng phân phối |
| core_instance_id, instance_id | Installation và Site | Phát hiện kết nối nhầm hệ hoặc database đích bị thay |
| ownership_epoch | Quyền sở hữu Bucket | Chặn route cũ sau chuyển owner |
| mapping_revision | Bản đồ định tuyến | Phát hiện plan/mapping đã thay đổi |
| catalogue_revision | Sản phẩm tại owner | Thứ tự thay đổi nguồn catalogue |
| metadata_revision | Metadata MongoDB | Thứ tự chỉnh sửa thuộc tính/annotation |
| schema_version | Document | Phiên bản cấu trúc JSON/BSON |
| dataset, run, fingerprint | Seeding | Nhận diện dữ liệu và replay |
| graph generation | Projection Neo4j | Tách bản dựng và chọn graph đang hoạt động |
| Index release/digest | Cấu hình Index | Phát hiện drift với cấu hình đã triển khai |

Không có một cột phiên bản duy nhất thay thế toàn bộ cơ chế trên. Epoch bảo vệ ownership nhưng không chứng minh metadata đã đồng bộ. Số lượng sản phẩm bằng nhau giữa SQL và graph cũng không chứng minh mọi thuộc tính hoặc quan hệ bằng nhau. Đối soát cần kiểm khóa, nội dung chuẩn hóa, trạng thái pending/dead và các invariant đặc thù từng loại dữ liệu. [TL04], [TL10]

## 3.7. Thiết kế và triển khai Indexing

### 3.7.1. Chiến lược lựa chọn khóa và thuật toán Indexing

Index được lựa chọn từ truy vấn thực tế: điều kiện lọc, khóa liên kết, thứ tự sắp xếp và phân trang. Với truy vấn danh sách theo người bán/Bucket và thời gian, khóa ghép cần đặt các trường lọc phù hợp trước các trường sắp xếp, thêm ID để thứ tự kết quả ổn định.

Trong PostgreSQL, dự án chủ yếu quản lý B-tree cho PK/FK, lookup và danh sách; partial index giới hạn vào hàng phù hợp như sản phẩm chưa xóa hoặc delivery pending. MongoDB có unique, compound, wildcard, text và TTL theo collection. Neo4j có constraint key và full-text cho metadata.

Hàm SHA-256 dùng định tuyến Bucket là phép băm phân phối ở lớp ứng dụng; nó không quyết định loại Index của một truy vấn PostgreSQL. Index làm tăng dung lượng và công việc ghi, nên quyết định phát hành cần so cả chi phí đọc, ghi, build và đặc điểm dữ liệu. [TL13], [TL14]

### 3.7.2. Indexing trong PostgreSQL

Catalog nền có Index cho tài khoản, danh mục, sản phẩm, đơn, chi tiết, thanh toán, nhật ký và hàng đợi ETL. Index theo người bán `idx_product_visible_seller_date_id` phục vụ truy vấn catalogue với `seller_id`, `created_at DESC`, `product_id`, kèm điều kiện `status=1` và chưa xóa.

Phần bổ sung Bucket khai báo bốn định nghĩa: `app_delivery_pending(target,available_at,event_id)` với predicate pending; `app_event_entity_boundary(entity,entity_id,event_id)`; `catalogue_directory_seller(seller_id,product_id)`; `product_bucket_date(bucket_id,created_at DESC,product_id)` trên sản phẩm chưa xóa.

Các định nghĩa được áp dụng theo scope Core hoặc Site, không phải mọi bảng tồn tại ở mọi scope. Với bảng partition, một định nghĩa logic có thể sinh các Index vật lý ở partition con. Vì vậy số mục catalog không bằng số Index vật lý của toàn deployment. Kiểm chứng cần dùng catalog verifier và kế hoạch `EXPLAIN (ANALYZE, BUFFERS)` tại đúng owner. [TL14]

Ngoài B-tree, catalog còn có GIN trên biểu thức tsvector của title và GIN trigram trên title/description để phục vụ các dạng tìm văn bản. Việc truy vấn tận dụng được Index nào phụ thuộc biểu thức, toán tử và cấu hình tìm kiếm thực tế; không chỉ phụ thuộc tên cột được index.

### 3.7.3. Indexing trong MongoDB

`product_details` có unique `product_id`, compound `category_id–attributes.brand`, wildcard `attributes.$**`, text trên description/tags và partial index `images.key` của document còn sống. Bản Bucket bổ sung `graph_metadata_pending` trên `graph_pending_revision` để phục vụ xử lý metadata cần đồng bộ.

Các read model khác được index theo nhu cầu: review theo sản phẩm/thời gian; snapshot đơn theo người mua hoặc trạng thái/thời gian; vi phạm theo người dùng; phản hồi theo trạng thái. `system_logs.created_at` có TTL 7.776.000 giây, tương đương 90 ngày. TTL là chính sách vòng đời bản đọc và được xử lý nền, không phải cam kết xóa đúng đến từng giây hoặc thay cho lưu trữ audit nguồn.

Đánh giá hiệu quả dựa `winningPlan`, keys/docs examined và số kết quả trả về. Wildcard linh hoạt cho nhiều thuộc tính nhưng không bảo đảm tối ưu cho mọi kết hợp filter/sort; index ứng viên cần đối chiếu dữ liệu thật trước khi bổ sung. [TL07], [TL14]

### 3.7.4. Indexing trong Neo4j

Bảy constraint unique trên thuộc tính `key` bảo đảm định danh node nghiệp vụ. Chúng hỗ trợ MERGE theo khóa và ngăn nhiều node cùng khóa trong một label. Full-text index `image_metadata_text` cung cấp cách tra văn bản đã chuẩn hóa trên node ảnh.

CLI kiểm tra trạng thái constraint/Index, bao gồm khả năng sử dụng của full-text trước khi khai thác. Khi báo cáo hiệu năng, cần tách việc “Index tồn tại và ở trạng thái hoạt động” với “truy vấn nhanh hơn baseline”. Bộ bằng chứng tích hợp hiện có hỗ trợ kiểm chứng triển khai Index và chức năng, chưa cung cấp benchmark trước/sau độc lập cho Neo4j. [TL09], [TL11]

### 3.7.5. Quản lý cấu hình và phiên bản Index

`database/indexing/catalog.json` là catalog nền; `bucket.json` khai báo phần bổ sung. Các file snapshot, release và scope giữ lịch sử cấu hình cùng phạm vi triển khai. Migration SQL có checksum; `bucket_index_release` lưu binding bản Index cho installation.

Tại snapshot mã nguồn được khảo sát, catalog nền có 99 định nghĩa PostgreSQL và 19 định nghĩa MongoDB; phần Bucket có 4 và 1 định nghĩa tương ứng. Đây là số mục cấu hình, không phải số Index duy nhất đang cài ở một database. Index ngầm định như MongoDB `_id_`, Index partition và Index phát sinh từ constraint phải được hiểu theo inventory thực tế.

Verifier phát hiện Site active, so cấu hình với trạng thái Core/Site/MongoDB/Neo4j và ghi nhận Index ngoài tập quản lý. Công cụ không tự drop Index ngoài catalog. Cách quản lý này hỗ trợ phát hiện drift và review thay đổi có chủ đích, thay vì tối ưu thủ công mà không lưu lại định nghĩa. [TL14]

## 3.8. Thiết kế cơ chế sao lưu và phục hồi dữ liệu

### 3.8.1. Sao lưu và phục hồi PostgreSQL giữa các Site

Một bản phục hồi nhất quán phải bao gồm Core và tất cả owner Site cần thiết. Chỉ dump một Site sẽ thiếu directory, operation, dữ liệu đơn hoặc mảnh sản phẩm ở nơi khác. Do các database không có snapshot nguyên tử chung, quy trình diễn tập đóng writer trong cửa sổ bảo trì trước khi thu bản sao.

`scripts.bucket_backup_check` tạo dump, phục hồi vào các database mới và kiểm count/hash theo scope. Bản clone phải có cấu hình DSN đúng và FDW trỏ tới Site clone; nếu còn trỏ Site gốc, một truy vấn đọc thành công chưa chứng minh dữ liệu đã phục hồi độc lập.

Nhật ký operation, lease và mapping cần được giữ đồng bộ với dữ liệu sản phẩm. Khi chọn bản phục hồi làm hệ hoạt động, cần xác nhận chỉ còn một tập writer có hiệu lực. Diễn tập clone hiện hành kiểm khả năng phục hồi, chưa tự thực hiện cutover hệ sản xuất. [TL02], [TL15]

### 3.8.2. Sao lưu MongoDB và MinIO

MongoDB được sao lưu và phục hồi sang database mới, đồng thời kiểm số lượng, nội dung, validator và Index. Không chỉ phục hồi `product_details`: các read model và trạng thái liên quan cần được xử lý đúng phạm vi của bộ sao lưu.

Với MinIO, phương án kiểm chứng đầy đủ sử dụng endpoint `restore-minio` riêng. Object được phục hồi giữ bucket/key và so checksum byte; subprocess kiểm tra phải trỏ hoàn toàn vào đích này. Nếu chỉ dùng prefix riêng trong cùng store nguồn, kết quả mới chứng minh copy object trong phạm vi diễn tập hẹp hơn.

Bản dump và mapping có thể chứa dữ liệu riêng tư hoặc thông tin kết nối. Tài liệu báo cáo chỉ đưa kết quả đã lọc; credential thực không cần xuất hiện để giải thích kiến trúc hoặc chứng minh tính toàn vẹn. [TL15]

### 3.8.3. Tái dựng dữ liệu đồ thị Neo4j

Do graph là dữ liệu suy diễn, phục hồi được thực hiện bằng rebuild từ SQL và metadata MongoDB đã khôi phục. Tiến trình dùng generation riêng để tránh tác động namespace nguồn hoặc trộn dữ liệu giữa hai bộ đích.

Sau khi rebuild, cần đối chiếu node sản phẩm, ảnh, quan hệ và truy vấn theo định danh nguồn. Chỉ kiểm số node bằng nhau chưa đủ; có thể còn thiếu cạnh hoặc metadata cũ. Graph generation phải chuyển sang active theo quy trình trước khi API sử dụng.

Phương án rebuild giảm phụ thuộc vào backup graph độc lập nhưng thời gian hoàn tất phụ thuộc quy mô dữ liệu. Nếu dữ liệu lớn, cần đo thời gian rebuild và cân nhắc sao lưu Neo4j bổ sung theo mục tiêu vận hành. Hiện chưa có kết quả RTO sản xuất cho tiến trình này. [TL09], [TL15]

### 3.8.4. Kiểm tra tính toàn vẹn sau phục hồi

| Lớp kiểm tra | Nội dung cần đối chiếu | Dấu hiệu chưa đạt |
| --- | --- | --- |
| PostgreSQL | Count/hash bảng, khóa, mapping, lease, identity, operation | Thiếu hàng, sai owner, route tới nguồn |
| MongoDB | Count/hash, validator, Index, khóa document và trường sở hữu | Mất annotation, lỗi kiểu, bản đọc không tương ứng nguồn |
| MinIO | Tồn tại object, bucket/key, dung lượng và checksum | URL đúng nhưng byte mất hoặc khác |
| Neo4j | Generation, key, node/relationship và truy vấn | Sai namespace, thiếu cạnh, generation chưa active |
| Ứng dụng | Đọc catalogue, ảnh/video và readiness trên đích mới | Vẫn phụ thuộc database hoặc object nguồn |

Quy trình kiểm chứng dùng count để phát hiện sai lệch số lượng, checksum chuẩn hóa để kiểm nội dung và HTTP để kiểm khả năng khai thác thực tế. Ba mức bổ sung cho nhau: checksum đúng không chứng minh proxy/media gateway đã cấu hình đúng, còn HTTP 200 không chứng minh toàn bộ dữ liệu đủ. [TL15]

## 3.9. Triển khai hệ thống trên môi trường phân tán

### 3.9.1. Kiến trúc triển khai bằng Docker Compose

Compose nền định nghĩa Core, các Site, MongoDB, Neo4j, backend, worker, frontend và tools. Overlay Polyglot cung cấp MinIO, credential runtime hạn chế, volume và cổng riêng cho target tích hợp. Các profile `app`, `tools`, `expansion`, `recovery` cho phép chọn nhóm dịch vụ cần chạy.

Backend và Worker dùng cùng image ứng dụng với entrypoint khác nhau; Tools phục vụ migration, seed, verify và backup. Healthcheck phân biệt database sẵn sàng, API readiness và khả năng xử lý của Worker/graph. Volume giữ dữ liệu qua lần tạo lại container nên thao tác nâng cấp không đồng nghĩa khởi tạo lại schema.

Các cổng target tích hợp được bố trí riêng ở dải 577xx để tránh lẫn stack cũ. `config --quiet` kiểm cấu hình Compose trước khi tạo dịch vụ. Các thao tác schema thực hiện qua setup/migration có checksum thay vì chạy lại `init.sql` trên dữ liệu hiện có. [TL02], [TL16]

### 3.9.2. Phân bố dịch vụ trên máy A và máy B

![Hình 3.6. Phân bố dịch vụ trên host A và VM B](assets/hinh_3_6_trien_khai_ab.png)

Theo cấu hình và tài liệu vận hành A/B, máy A chạy frontend, backend, worker, Tools, Core, Site A, Site C, MongoDB, MinIO và Neo4j. Máy B là Ubuntu VM chạy PostgreSQL Site B, kết nối qua `192.168.56.101:57732` trong overlay được lưu.

Đây là phân tán ở mức tiến trình/database và đường mạng host–VM. A và B vẫn cùng laptop trong sơ đồ hiện hành; mất máy vật lý có thể làm cả hai dừng. Site B giữ mảnh sản phẩm khác với A, không phải standby tự động. Các kho dùng chung trên A vẫn là phụ thuộc tập trung. [TL03], [TL05], [TL16]

### 3.9.3. Cấu hình kết nối và giao tiếp giữa các Site

Runtime đọc `DATABASE_URL` cho Core và `BUCKET_SITE_URLS` cho Site. Cấu hình tích hợp local dùng tên service Docker; overlay remote B thay DSN của B bằng endpoint VM và đưa Site B local ra profile không khởi động mặc định. Tools có kết nối phục vụ migration/backup, runtime dùng role `bucket_app`.

Khi cấu hình remote, cần xác minh khả năng truy cập mạng, quyền PostgreSQL, identity installation và binding với Core. FDW dùng role reporting riêng; thay endpoint cần qua thao tác cấu hình có kiểm soát để tránh âm thầm đọc một nguồn khác.

Lần khởi động A/B nên mở Site B trước, tiếp theo các kho trên A, sau đó Tools kiểm kết nối và cuối cùng mở Worker/backend/frontend. Khi tắt, thứ tự ngược ưu tiên dừng thành phần có thể ghi trước database. Quy trình này giảm lỗi kết nối hoặc thao tác dang dở khi người thực hiện tạm dừng phòng lab. [TL03]

### 3.9.4. Khởi tạo và nạp dữ liệu thực nghiệm

Hệ thống seeding dùng profile có phiên bản và nguồn ngẫu nhiên xác định. Profile `demo-v3-polyglot` có random seed 27112026, reference time cố định, 40 người dùng, 24 người bán, 1.000 sản phẩm, 120 đơn, 2 ảnh/sản phẩm và 12 tham chiếu video theo recipe.

CLI tách `seed plan` và `seed apply`. Plan mô tả dữ liệu và fingerprint; apply cấp ID theo ledger, nạp theo giai đoạn và ghi manifest. Apply lại cùng dataset/fingerprint dùng lại run, hỗ trợ lặp an toàn và xác minh. Các sản phẩm có thể dùng chung asset nên 2.000 bản ghi ảnh không nhất thiết tương ứng 2.000 tệp ảnh khác nhau.

`contract-polyglot` là bộ nhỏ cho kiểm thử tích hợp với 12 người dùng, 6 người bán, 24 sản phẩm và 12 đơn; không dùng số lượng của bộ này thay cho demo. Dữ liệu sau giao dịch có thể khác manifest seed; việc reset tồn kho bằng seed lại sẽ phá ngữ nghĩa thử nghiệm, vì vậy cần phân biệt xác minh nguồn seed với trạng thái runtime hiện tại. [TL11], [TL17]

# CHƯƠNG 4. KẾT QUẢ TRIỂN KHAI HỆ THỐNG

## 4.1. Môi trường và phương pháp thực nghiệm

### 4.1.1. Cấu hình môi trường thực nghiệm

Các kết quả trong chương này được tổng hợp từ bằng chứng đã có; không phải log của một lượt chạy mới khi viết báo cáo. Bảng 4.1 phân biệt môi trường để các nhận xét giữ đúng phạm vi chứng minh.

| Mã môi trường | Cấu hình và nguồn | Phạm vi sử dụng trong báo cáo |
| --- | --- | --- |
| E1 | `docs/evidence/polyglot/validation.json`, kiểm ngày 27/11/2026; Docker một host, target tích hợp | Seed demo-v3, 26 integration tests, probe lỗi dịch vụ, smoke đóng gói, Index và restore |
| E2 | `docs/evidence/bucket_site_neo4j/`; phiên bản Bucket trước hợp nhất, demo-v2 và fixture | Test vector băm, lịch sử move A↔C, ví dụ graph/search |
| E3 | `docs/benchmark/fragmentation_indexing/results.json`; Linux x86_64, PostgreSQL 16.15, MongoDB 8.0.32 | So sánh Index trên bộ tổng hợp cô lập, 30 mẫu, 3 warm-up, concurrency 1 |
| E4 | `docs/benchmark/manifest.json` và summary PG/Mongo; ngày 05/11/2026 | Minh họa hiện trạng Index của database ứng dụng cũ, không có baseline trước/sau |
| E5 | Hướng dẫn A/B ngày 28/11/2026 và overlay remote B | Mô tả phân bố host Linux Mint–Ubuntu VM; chưa có nghiệm thu hai host vật lý |

Theo Compose, PostgreSQL dùng nhánh image `16-alpine`, MongoDB `8.0.32`, Neo4j `2026.10.2`, MinIO dùng image pin digest; phiên bản patch thực tế cần xác nhận từ container của mỗi lần chạy. Frontend sử dụng Angular 21, backend FastAPI và Worker Python. Nguồn bằng chứng được trích không ghi đầy đủ CPU, RAM, dung lượng đĩa hoặc tài nguyên VM, nên báo cáo không tự đặt các thông số này. Nếu thực nghiệm lại, cần bổ sung các thông tin đó vào biên bản môi trường. [TL11], [TL12], [TL13], [TL16]

*Vị trí chèn Hình 4.1: ảnh Docker Compose/container và cấu hình host–VM do người thực hiện cung cấp; cần hiển thị tên target, thời điểm và các dịch vụ liên quan.*

### 4.1.2. Bộ dữ liệu thực nghiệm

Bộ demo-v3 trong E1 có manifest như bảng sau. Fingerprint ghi trong evidence là `4eaeefb855972708d0eb9116cc7ede1ef3f906187e2dab33d29552ee3d1392b8`; đây là dấu nhận diện của lượt seed được lưu, không phải hash cam kết cho mọi database sau khi người dùng đã thao tác.

| Thực thể | Số lượng seed demo-v3 đã ghi nhận |
| --- | --- |
| Người dùng | 40 |
| Sản phẩm | 1.000 |
| Bản ghi ảnh | 2.000 |
| Đơn hàng | 120 |
| Chi tiết đơn | 240 |
| Đánh giá/báo cáo theo recipe | 56 |

Profile có 24 người bán và 12 video. Những con số này được lấy từ định nghĩa profile, không được nhầm với số object khác nhau trong MinIO. Bộ contract-polyglot của runner kiểm thử nhỏ hơn demo; kết quả phục hồi 34 object trong E1 thuộc diễn tập của runner, không chứng minh đã sao lưu 2.000 tệp ảnh độc lập.

Benchmark E3 sinh 20.000 sản phẩm ở A, 10.000 ở B và 20.000 document MongoDB để thử lựa chọn Index. Dữ liệu E3 có độ lệch Site 2:1 và phân bố thương hiệu chủ động thiết kế; không phải bản sao của bộ demo-v3. E4 có 1.001 sản phẩm và 31 đơn trong database cũ đã thay đổi sau seed, nên chỉ được xem là một snapshot hiện trạng riêng. [TL11], [TL13], [TL17], [TL18]

### 4.1.3. Phương pháp và tiêu chí đánh giá

Đánh giá chức năng dựa vào kiểm thử tích hợp và HTTP smoke; đánh giá toàn vẹn dựa khóa, count/hash, owner/epoch và các invariant nghiệp vụ. Đánh giá đồng bộ dựa trạng thái Outbox/delivery, sự bảo toàn metadata và kết quả sau retry/reconcile. Đánh giá phục hồi dựa dữ liệu clone, checksum object và truy cập ứng dụng trên các đích đã phục hồi.

Đối với hiệu năng Index, E3 dùng cùng truy vấn và bộ dữ liệu, chạy warm-up rồi thu 30 mẫu với cache ấm, một luồng. Số liệu p50 mô tả trung vị; p95 mô tả phần đuôi độ trễ theo cách tính của runner. Cần đọc cùng kế hoạch thực thi, số hàng trả về và chi phí ghi; không dùng một lần `EXPLAIN` thay cho phép đo tải ứng dụng.

Kết quả PASS trong evidence được trích theo đúng phạm vi của công cụ đã chạy. Các test skipped vẫn được công bố. Việc không có số đo RPO/RTO, throughput đồng thời hoặc chất lượng gợi ý được coi là khoảng trống đánh giá, không thay bằng nhận xét định lượng suy đoán.

## 4.2. Kết quả triển khai các hệ lưu trữ dữ liệu

### 4.2.1. Kết quả triển khai PostgreSQL

E1 ghi nhận 26 kiểm thử tích hợp thành công trong 83,35 giây và `pending_final_run=false`. Kết quả cho thấy bộ kiểm thử tích hợp Bucket Polyglot đã hoàn tất trong môi trường cô lập được ghi. Phần phục hồi của cùng evidence có đủ scope SQL `A`, `B`, `C`, `core`, xác nhận quy trình không chỉ thao tác một database trung tâm.

Mã nguồn triển khai có phân chia Core/Site, directory, lease, reservation và operation. Cùng với kiểm thử, đây là cơ sở đánh giá kiến trúc quan hệ đã được cài đặt. Tuy nhiên evidence tổng hợp không cung cấp count hiện hành của mọi bảng tại thời điểm 01/12/2026, nên không thể dùng manifest seed làm khẳng định trạng thái runtime hôm nay. [TL06], [TL11]

*Vị trí chèn Hình 4.2: ảnh danh sách bảng Core/Site và truy vấn count, owner/epoch trên bộ dữ liệu người thực hiện đang dùng.*

### 4.2.2. Kết quả lưu trữ JSON/BSON trong MongoDB

Target tích hợp sử dụng cùng sáu hợp đồng document với adapter đọc sản phẩm theo owner. E1 ghi nhận smoke metadata và kiểm tra phục hồi MongoDB thành công; phép replay dùng lại run/hash cũng được đánh dấu true. Những kết quả này hỗ trợ kết luận luồng document đã được tích hợp với dữ liệu Bucket và có kiểm chứng phục hồi.

Hồ sơ sản phẩm lưu được phần khung có ràng buộc và phần thuộc tính linh hoạt. Annotation, tags, revision không thuộc quyền ghi đè của ETL SQL. Nội dung liên hệ nhạy cảm được giữ tại PostgreSQL theo mapping, nên một document contact có nội dung thay thế là hành vi thiết kế chứ không mặc định là mất dữ liệu. [TL07], [TL10], [TL11]

*Vị trí chèn Hình 4.3: ảnh MongoDB Compass/mongosh thể hiện product_details, cấu trúc BSON Date, attributes, image_metadata, validator và revision.*

### 4.2.3. Kết quả lưu trữ đối tượng trong MinIO

E1 đánh dấu `minio_uploads=true` và `image_video_cleanup=true` trong smoke runtime đóng gói; probe khi MinIO lỗi cũng ghi PASS. Phần restore có `separate_minio=true` và 34 media object được kiểm trong bộ diễn tập. Điều này cho thấy hệ thống đã kiểm cả thao tác thường ngày và phục hồi byte sang endpoint riêng trong phạm vi test đó.

Số bản ghi ảnh và số object vật lý không bằng nhau khi nhiều sản phẩm dùng chung asset. Do đó kết quả triển khai media cần đọc cùng reference và checksum, không chỉ ảnh màn hình danh sách bucket. Đọc video còn cần kiểm HEAD/Range trên gateway để chứng minh trải nghiệm tua nội dung. [TL08], [TL11], [TL15]

*Vị trí chèn Hình 4.4: ảnh ba bucket MinIO, object/key đại diện và một ví dụ ảnh/video đọc qua ứng dụng.*

### 4.2.4. Kết quả xây dựng đồ thị trong Neo4j

E1 ghi `graph_search=true`, Index Neo4j PASS và rebuild graph tại đích phục hồi với generation riêng. Các bằng chứng hỗ trợ việc graph đã tham gia target tích hợp, có khai thác tìm kiếm và không chỉ là dịch vụ được khai báo trong Compose.

Không có bảng count node/edge demo-v3 đầy đủ trong evidence tổng hợp E1. E2 có count graph của demo-v2 sau fixture, nhưng không dùng các số đó thay cho demo-v3. Cấu trúc label/relationship trong báo cáo được xác định từ Cypher và service projection. [TL09], [TL11], [TL12]

*Vị trí chèn Hình 4.5: ảnh Neo4j Browser có namespace hiện hành, các label chính và một cụm Product–Image–Category–User.*

## 4.3. Kết quả triển khai cơ sở dữ liệu phân tán

### 4.3.1. Kiểm chứng phân mảnh ngang

Kiểm chứng đúng cần xác nhận đồng thời: hàng nằm tại owner theo mapping, các mảnh owner không trùng, hợp mảnh đủ so với directory hoặc nguồn tham chiếu, và ảnh/reservation đi đúng sản phẩm. Chỉ so tổng số hàng trước/sau không phát hiện được trường hợp vừa thiếu vừa trùng.

Trong E3, phần kiểm toàn vẹn trước benchmark ghi PASS với mảnh reference 10 sản phẩm: A có 5, B có 5, hợp có 10; ảnh A/B mỗi nơi 8, hợp 16. Các kiểm `product_disjoint`, `product_reconstruction`, `product_independent_completeness` và các kiểm tương ứng cho ảnh đều true. Đây là fixture kiểm toàn vẹn của thí nghiệm phân mảnh cũ, trước khi nạp 30.000 hàng benchmark; nó không phải phân bố demo-v3. [TL13]

Đối với target mới, việc verify cần dựa directory và lease/epoch hiện hành vì shadow sau move có thể giữ bản vật lý. `verify_seed --include-graph` là công cụ tái kiểm theo contract của hệ tích hợp.

*Vị trí chèn Hình 4.6: ảnh truy vấn owner product ở từng Site và kết quả kiểm trùng/thiếu so với directory.*

### 4.3.2. Kiểm chứng phân mảnh dọc và tính không mất mát

Migration phân mảnh dọc đã cài phép so hai chiều `EXCEPT ALL` giữa 20 cột user trước tách và `users_full` sau tách. E3 ghi các kiểm vertical rows và vertical columns tại A/B đều true trong fixture phân mảnh được sử dụng. Kết quả này chứng minh dữ liệu đối chiếu trong lượt kiểm đã tái dựng đúng.

Với vận hành tiếp theo, cần kiểm thêm mỗi `user_core` có đủ profile, secret, wallet. PK/FK của bảng con không buộc tồn tại đủ các hàng con; một user thiếu wallet sẽ biến mất khỏi view INNER JOIN. Đánh giá tính không mất mát vì vậy gắn với dữ liệu và cách ghi trong transaction, không chỉ hình thức phép JOIN. [TL06], [TL13]

*Vị trí chèn Hình 4.7: ảnh count bốn bảng user, count users_full và kết quả so tập không có sai lệch; che thông tin bí mật.*

### 4.3.3. Kiểm chứng phân phối và định tuyến theo Bucket

E2 lưu digest hợp đồng và các test vector seller→Bucket. Bảng dưới có thể dùng để kiểm một implementation hoặc công cụ mới vẫn tuân thủ cùng phép băm.

| seller_id | Bucket kỳ vọng |
| --- | --- |
| 3 | 197 |
| 8 | 94 |
| 12 | 2 |
| 101 | 37 |
| 202 | 75 |

Các giá trị được đối chiếu với thuật toán SHA-256 prefix/u64 big-endian trong mã nguồn hiện hành. Bucket kỳ vọng không quyết định Site cố định: Site phụ thuộc mapping đang active. Kiểm định tuyến phải bổ sung trường hợp stale epoch, Site identity sai, Bucket moving và directory chưa active; hệ thống có guard để từ chối những điều kiện này. [TL04], [TL12]

*Vị trí chèn Hình 4.8: ảnh kết quả băm, mapping owner và một truy vấn sản phẩm được route đến Site tương ứng.*

### 4.3.4. Kiểm chứng hợp nhất dữ liệu giữa các Site

E1 ghi probe Site B PASS với mô tả “FDW rejected incomplete data”. Như vậy khi thiếu Site, đường reporting đã được thử theo nguyên tắc báo lỗi thay vì trả kết quả thiếu im lặng. Đây là đặc tính về tính đầy đủ của báo cáo, không phải cơ chế tiếp tục phục vụ mọi truy vấn khi mất B.

Trong E3, kế hoạch FDW xác nhận filter seller/status/deleted và projection được đẩy xuống B; `Remote SQL` của lượt đó không có ORDER BY nên không kết luận sort đã được đẩy xuống. Kết quả E3 thuộc mô hình phân mảnh cũ; view Bucket hiện hành cần được kiểm bằng `bucket_indexes --explain` hoặc SQL tại Core. [TL11], [TL13]

*Vị trí chèn Hình 4.9: ảnh bucket_reporting.product theo Site, đối chiếu owner count và lỗi reporting khi Site B bị ngắt trong môi trường thử.*

### 4.3.5. Kết quả thực nghiệm chuyển Bucket

Lịch sử E2 lưu 10 move hoàn thành của Bucket 51 giữa A và C, tương ứng năm vòng đi–về. Lần đầu A→C có `old_epoch=1`, lần quay lại C→A có `old_epoch=2`; các lần kế tiếp tiếp tục tăng epoch đến operation có `old_epoch=10`. Mỗi operation được lưu checksum và trạng thái `complete`.

| Dữ kiện quan sát E2 | Kết quả | Ý nghĩa |
| --- | --- | --- |
| Bucket được dùng | 51 | Một đơn vị phân phối cụ thể |
| Hướng di chuyển | A→C và C→A | Có kiểm chuyển ngược về nguồn từng giữ shadow |
| Operation hoàn thành | 10 | Giao thức đã có lịch sử chạy lặp nhiều lần |
| Epoch nguồn ghi trong lịch sử | 1 đến 10 | Có tăng phiên bản ownership qua cutover |
| Checksum | Có trên từng operation | Ghi nhận kiểm dữ liệu trong tiến trình |

Mã kiểm thử `test_move_to_c_and_reverse_preserves_new_writes` kiểm tình huống ghi mới sau chuyển và giữ dữ liệu đó khi chuyển ngược. Tuy nhiên E2 không có thời gian downtime, lưu lượng đồng thời hoặc benchmark move cho demo-v3. Vì thế kết luận phù hợp là giao thức freeze/copy/verify/cutover đã được triển khai và có evidence trên lab trước hợp nhất, còn định lượng chi phí chuyển ở target hiện tại cần đo thêm. [TL04], [TL12]

*Vị trí chèn Hình 4.10: ảnh mapping/lease trước–sau move, journal complete, checksum và đọc lại cùng product_id ở owner mới.*

## 4.4. Kết quả ETL và đồng bộ dữ liệu

### 4.4.1. Kiểm chứng quá trình chuyển đổi dữ liệu

Các pipeline đã hiện thực chuẩn hóa tiền, timestamp, reference media, cấu trúc product/order/review/log và kiểm tổng tiền. E1 ghi kết quả seed demo-v3 cùng replay giữ nguyên run/hash; điều này hỗ trợ tính tái lập của quá trình nạp theo profile và ledger.

Để đánh giá một document cụ thể, cần đối chiếu khóa nguồn, các trường thuộc SQL, trường thuộc Mongo và metadata ETL. Ví dụ subtotal snapshot phải bằng số lượng nhân giá lúc mua; tổng chi tiết phải phù hợp tổng tiền đơn. Việc MongoDB chấp nhận document qua validator chỉ xác nhận cấu trúc trong phạm vi validator, chưa đủ xác nhận phép tính đúng.

Evidence tổng hợp không có bảng lỗi chuyển đổi chi tiết của mọi thực thể trong E1. Báo cáo vì vậy mô tả quy tắc triển khai và kết quả kiểm thử đã lưu, không tự đưa tỷ lệ lỗi bằng 0% trên toàn dữ liệu. [TL07], [TL10], [TL11]

*Vị trí chèn Hình 4.11: ảnh một bản ghi nguồn và document đích tương ứng, thể hiện ID, tiền, thời gian và tham chiếu ảnh.*

### 4.4.2. Kiểm chứng tính nhất quán liên kho

Tính nhất quán được đánh giá theo quyền sở hữu và trạng thái hội tụ. SQL quyết định catalogue/giao dịch; Mongo giữ metadata sở hữu; Neo4j nhận cả hai nguồn để dựng graph. Sau khi queue đã xử lý và worker không còn lỗi, các trường projection phải khớp phiên bản nguồn đã bao phủ.

E1 ghi `packaged_runtime_smoke` PASS, có kiểm idempotency, graph search, metadata/media và kiểm Index chỉ đọc. Những dữ kiện này hỗ trợ luồng tích hợp đã hoạt động trong target đóng gói. Chúng không cung cấp một độ trễ đồng bộ tối đa hoặc snapshot xuyên kho cho mọi request.

Đối soát cần đọc `graph status`, pending/dead delivery, metadata pending và heartbeat. Nếu chỉ so count sản phẩm SQL–Mongo–Neo4j, một projection sai nội dung hoặc sai revision vẫn có thể lọt. Cần so theo ID cùng nội dung quan trọng và kiểm các tham chiếu media. [TL10], [TL11]

### 4.4.3. Kiểm chứng cơ chế xử lý lỗi và đồng bộ lại

Probe E1 với Neo4j ghi PASS và nêu rõ Mongo delivery tiếp tục khi graph lỗi. Các probe MongoDB, MinIO và Site B cũng PASS trong runner cô lập. Đây là bằng chứng của những tình huống gián đoạn cụ thể, không phải kết luận mọi tổ hợp lỗi đều được khắc phục tự động.

Quy trình xử lý lại gồm sửa dependency, kiểm queue, dùng retry-dead khi cần và reconcile có kiểm soát. Reconcile ghi event boundary trước khi đọc nguồn, chỉ ACK phần đã bao phủ; sự kiện mới hơn phải còn trong queue. Khi metadata được sửa trong lúc đồng bộ graph, revision mới phải giữ dấu pending để Worker xử lý tiếp.

Cần bổ sung hình/log của lượt chạy người thực hiện cho thời điểm xảy ra lỗi, backlog tăng, dịch vụ phục hồi và backlog hội tụ. E1 chưa ghi số giây hội tụ tối đa hoặc mất bao nhiêu request dưới tải đồng thời. [TL02], [TL10], [TL11]

*Vị trí chèn Hình 4.12: ảnh graph status hoặc queue trước lỗi, trong lỗi và sau retry/reconcile.*

## 4.5. Kết quả thực nghiệm Indexing

### 4.5.1. Phương pháp đo lường hiệu năng truy vấn

Phép so sánh trước/sau dưới đây dùng E3, không phải target demo-v3. Runner tạo dữ liệu tổng hợp xác định trên database cô lập, warm-up 3 lần và lấy 30 mẫu với concurrency 1, cache ấm. Mỗi Index ứng viên được thử riêng để đánh giá tác động của chính ứng viên đó.

PostgreSQL đo truy vấn danh sách theo danh mục, người bán, giá và ảnh sản phẩm; đồng thời ghi thời gian build, dung lượng và phép đo ghi rollback. MongoDB đo truy vấn thương hiệu có độ chọn lọc trên 20.000 document, giữ cùng filter/projection/limit giữa hai trạng thái. Kế hoạch và keys/docs examined giải thích thay đổi công việc thực hiện.

Với phép đo ghi PostgreSQL, transaction được rollback và không gồm commit/fsync; số đo không đại diện chi phí ghi bền vững đầu cuối. E4 là đo hiện trạng chỉ đọc với 5 mẫu và 1 warm-up, không có baseline trước/sau, nên không gộp với E3 để tính mức tăng tốc. [TL13], [TL18]

### 4.5.2. Kết quả thực nghiệm PostgreSQL

| Truy vấn E3 | p95 trước (ms) | p95 sau (ms) | Giảm p95 đọc | Nhận xét trong phạm vi thí nghiệm |
| --- | --- | --- | --- | --- |
| Danh mục | 1,079 | 0,944 | 12,52% | Cải thiện nhỏ; không đạt ngưỡng lựa chọn của runner |
| Người bán | 2,453 | 0,838 | 65,82% | Đạt ngưỡng thử nghiệm cho ứng viên seller |
| Sắp theo giá | 1,590 | 0,718 | 54,88% | Đọc nhanh hơn, nhưng p95 ghi tăng khoảng 51,35% |
| Ảnh theo sản phẩm | 4,707 | 12,829 | −172,56% | Chậm hơn trong lượt đo; không có cơ sở thêm Index chỉ từ giả định |

Nguồn trực tiếp là `postgresql.candidates` trong results JSON. Ứng viên seller có kích thước Index 827.392 byte và thời gian build khoảng 44,73 ms trong lab. Migration 008 ở repository triển khai Index catalogue theo người bán; điều đó không làm mọi Index ứng viên còn lại trở thành quyết định đã phát hành.

Sự giảm thời gian ghi đo được ở một số ứng viên không chứng minh thêm Index làm ghi nhanh hơn về bản chất. Các mẫu chịu ảnh hưởng cache, nhiễu môi trường và rollback. Kết quả đáng chú ý là không phải Index nào cũng có lợi: ứng viên giá có chi phí ghi lớn, ứng viên ảnh còn làm độ trễ đọc xấu hơn trong workload đã đo. [TL13], [TL14]

*Vị trí chèn Hình 4.13: ảnh EXPLAIN ANALYZE trước/sau của cùng truy vấn người bán và bảng thống kê mẫu.*

### 4.5.3. Kết quả thực nghiệm MongoDB

E3 dùng filter `{deleted:false, "attributes.brand":"minor"}`, projection `{product_id:1,_id:0}` và limit 5.001. Với dữ liệu tổng hợp này, truy vấn trả 200 document.

| Chỉ tiêu E3 | Trước ứng viên | Sau ứng viên |
| --- | --- | --- |
| p50 độ trễ | 34,145 ms | 3,720 ms |
| p95 độ trễ | 52,117 ms | 5,129 ms |
| Document được xét trong explain | 20.000 | 0 |
| Khóa Index được xét | 0 | 200 |
| Số document trả về | 200 | 200 |
| Hình thức kế hoạch chính | COLLSCAN | IXSCAN, projection được bao phủ |

Ứng viên `candidate_brand_product` là compound partial index dành cho thí nghiệm. Kết quả khoảng 10,16 lần theo tỷ số p95 cho thấy giảm công việc quét ở filter chọn lọc đã chọn. Nhưng phân bố brand thực tế và chi phí ghi chưa được đo, nên README benchmark ghi rõ ứng viên chưa được phát hành chỉ dựa trên số đo đọc này.

E4 trên database cũ ghi lookup product xét 1 key và 1 document, thời gian explain trung vị 0 ms. Giá trị 0 ms phản ánh độ phân giải đo, không có nghĩa truy vấn không tốn thời gian. Hai tập kết quả có truy vấn và dataset khác nhau nên không dùng để suy luận mức tăng tốc nối tiếp. [TL13], [TL18]

*Vị trí chèn Hình 4.14: ảnh mongosh executionStats cho cùng filter/projection ở baseline và Index; không cần drop Index ở database đang dùng để chụp minh chứng.*

### 4.5.4. Kết quả kiểm chứng Index Neo4j

E1 ghi `index_verification.result=PASS`, phần Neo4j PASS, chế độ chỉ đọc và có explain. Kết hợp Cypher schema cho thấy constraint key và full-text đã có đường kiểm chứng trong hệ tích hợp.

Chưa có số đo p50/p95 trước–sau của cùng truy vấn graph, cùng namespace và cùng dataset trong evidence E1. Vì vậy báo cáo chỉ kết luận triển khai/kiểm chứng Index thành công theo công cụ, không điền mức tăng tốc giả định cho Neo4j. Thực nghiệm bổ sung cần ghi trạng thái Index, PROFILE/EXPLAIN và thời gian nhiều mẫu của tìm metadata hoặc related query. [TL09], [TL11]

### 4.5.5. So sánh và đánh giá hiệu quả Indexing

Index có hiệu quả khi giảm công việc cho một truy vấn cụ thể với độ chọn lọc và thứ tự truy cập phù hợp. Kết quả seller PostgreSQL và brand MongoDB minh họa lợi ích này, trong khi trường hợp ảnh PostgreSQL cho thấy thiết kế nghe có vẻ hợp lý vẫn cần đo thực nghiệm.

Không so trực tiếp độ trễ PostgreSQL với MongoDB để xếp hạng hệ quản trị, vì workload, dữ liệu, phép nối, projection và cách đo khác nhau. Cũng không coi các tỷ lệ E3 là cam kết cho topology host–VM: khi qua mạng, chi phí round trip, FDW và phối hợp nhiều kho có thể chiếm phần lớn thời gian.

Quyết định vận hành nên dựa cả lợi ích đọc, chi phí ghi, dung lượng và tần suất truy vấn thực. Catalog/release giúp lưu quyết định đã áp dụng; những ứng viên chưa đủ bằng chứng cần giữ ở trạng thái thử nghiệm. [TL13], [TL14]

## 4.6. Kết quả khai thác cơ sở dữ liệu đồ thị

### 4.6.1. Kết quả tìm kiếm hình ảnh theo metadata

E1 ghi graph search thành công trong smoke runtime. E2 lưu một truy vấn cụ thể `q=alphaonly`, trả `image_id=100008` và nhãn consistency `best_effort`. Đây là ví dụ có nguồn cho đường tìm ảnh bằng annotation trong lab demo-v2, không phải kết quả nhận dạng ảnh bằng nội dung hình.

Mã nguồn thực hiện full-text rồi revalidate theo SQL/MongoDB, phù hợp yêu cầu ngăn ảnh thuộc sản phẩm không còn hiển thị xuất hiện như kết quả hợp lệ. Tuy nhiên chưa có bộ gán nhãn và thống kê precision/recall trong evidence. Chất lượng tìm kiếm ngôn ngữ tự nhiên hoặc mức đầy đủ ngay sau cập nhật cần đánh giá riêng. [TL09], [TL11], [TL12]

*Vị trí chèn Hình 4.15: ảnh annotation MongoDB, node ảnh tương ứng và kết quả tìm cùng từ khóa trên ứng dụng.*

### 4.6.2. Kết quả truy vấn sản phẩm liên quan

E2 ghi HTTP smoke related-products trả 200 và có 10 item trong lượt kiểm đã lưu. Dữ kiện này xác nhận đường API đã trả được danh sách trong môi trường đó. Phép truy vấn hiện hành ưu tiên sản phẩm cùng danh mục, khác người bán và đếm đơn hoàn tất chứa cặp sản phẩm.

Số lượng item trả về không phản ánh độ phù hợp với từng người mua. Để đánh giá sâu hơn cần xây bộ tình huống có quan hệ mua chung biết trước, kiểm thứ tự khi số đếm bằng nhau và đo phản hồi người dùng. Báo cáo hiện chỉ kết luận cơ chế truy vấn quan hệ đã được cài đặt và có minh chứng chức năng từ E2. [TL09], [TL12]

### 4.6.3. Trực quan hóa dữ liệu đồ thị

Neo4j Browser có thể hiển thị các cụm quan hệ để đối chiếu mô hình và kiểm tra dữ liệu nguồn. Một hình phù hợp nên giới hạn số node, chọn đúng namespace/generation và làm rõ quan hệ `SELLS`, `HAS_IMAGE`, `IN_CATEGORY`, hoặc đường `Order–OrderItem–Product`.

Ảnh minh họa đồ thị có ý nghĩa giải thích tổ chức dữ liệu, không tự thay thế phép kiểm toàn vẹn. Một cụm node hiển thị đẹp vẫn có thể bỏ qua node thiếu, cạnh thiếu hoặc dữ liệu thuộc generation cũ. Phần truy vấn và đối soát bằng ID trong phụ lục E giúp người đọc kiểm lại nội dung được trực quan hóa. [TL09]

*Vị trí chèn Hình 4.16: ảnh Neo4j Browser với một cụm quan hệ giản lược từ dữ liệu thực, kèm namespace và chú thích loại node/cạnh.*

## 4.7. Kết quả sao lưu, phục hồi và xử lý sự cố

### 4.7.1. Kết quả sao lưu và phục hồi dữ liệu

E1 ghi restore PASS cho bốn scope SQL A/B/C/Core, MongoDB được phục hồi, MinIO ở endpoint riêng, 34 object media và graph generation riêng `124129073`. Trường `http_on_restored_targets=true` cho biết đã kiểm HTTP trên các đích clone.

Thời gian được lưu là 138,158 giây cho lượt diễn tập đó. Đây là thời lượng của script trong phòng lab với bộ dữ liệu kiểm thử; không phải RTO đã cam kết và không phải bằng chứng phục hồi dữ liệu quy mô sản xuất trong cùng thời gian. RPO chưa được định lượng bằng các mốc giao dịch nguồn và mốc backup. [TL11], [TL15]

*Vị trí chèn Hình 4.17: ảnh báo cáo restore PASS, database clone, MinIO phục hồi riêng và HTTP đọc catalogue/video từ đích phục hồi.*

### 4.7.2. Kiểm tra tính toàn vẹn dữ liệu sau phục hồi

Script phục hồi kiểm count/hash bảng SQL, document MongoDB, validator/Index và checksum byte object. FDW của clone được sửa để truy cập các Site clone; graph được rebuild với generation riêng. Kết hợp các bước này tránh trường hợp phục hồi thành công về hình thức nhưng ứng dụng vẫn đọc ngầm dữ liệu nguồn.

E1 đánh dấu toàn bộ diễn tập PASS. Chi tiết công cụ cho thấy thiết kế kiểm chứng bao phủ cả nội dung và khả năng sử dụng, nhưng evidence tổng hợp không công bố hash của từng bảng trong lượt E1. Nếu cần nghiệm thu đầy đủ, nên lưu artifact báo cáo restore của chính lượt thực nghiệm người thực hiện để đối chiếu từng scope, không chỉ chụp một dòng PASS. [TL11], [TL15]

### 4.7.3. Kết quả kiểm thử các tình huống lỗi

| Tình huống trong E1 | Kết quả được ghi | Phạm vi nhận xét |
| --- | --- | --- |
| Neo4j gián đoạn | PASS; Mongo delivery tiếp tục | Các đích đồng bộ không dùng một ACK chung |
| MinIO gián đoạn | PASS | Probe lỗi và phục hồi trong runner đã hoàn tất |
| MongoDB gián đoạn | PASS | Tình huống gián đoạn được runner kiểm trong lab |
| Site B gián đoạn | PASS; FDW từ chối dữ liệu thiếu | Báo cáo không trả hợp mảnh thiếu như dữ liệu đầy đủ |
| Runtime đóng gói | PASS | Có proxy frontend, idempotency, upload, graph search và cleanup |
| Hồi quy legacy cô lập | 229 passed, 85 skipped | Các prerequisite tùy chọn bị tắt trong lượt legacy |

Không có bằng chứng E1 cho mất toàn bộ laptop, phân hoạch mạng kéo dài dưới tải lớn hoặc tự động promote PostgreSQL standby. Tài liệu vận hành mô tả cơ chế recovery và retry, nhưng không thay thế kiểm thử một tổ hợp lỗi chưa từng chạy. Những giới hạn này cần được giữ trong phần kết luận. [TL11]

*Vị trí chèn Hình 4.18: ảnh trạng thái lỗi và phục hồi của một dependency, log được lọc và backlog trước–sau.*

## 4.8. Tổng hợp và đánh giá kết quả triển khai

| Hạng mục | Đánh giá dựa trên tài liệu hiện có | Nội dung cần bổ sung khi nghiệm thu |
| --- | --- | --- |
| Polyglot tích hợp | Có source, profile, 26 integration tests và smoke PASS E1 | Hình minh chứng và biên bản lượt chạy của người thực hiện |
| Phân phối Bucket | Có hợp đồng, hash, mapping, lease/epoch và verifier | Kiểm invariant trên trạng thái hiện hành của demo-v3 |
| Chuyển Bucket | Có giao thức resumable, test và 10 move hoàn tất E2 | Đo downtime, thời gian copy và kiểm dưới tải ở target mới |
| Phân mảnh dọc/partition | Có migration kiểm dữ liệu; fixture E3 PASS | Đối chiếu schema và plan trên từng scope triển khai hiện tại |
| ETL và metadata | Có quyền sở hữu trường, Outbox, revision, probe lỗi E1 | Đo độ trễ hội tụ và thống kê lỗi theo tải |
| Indexing | Có catalog/release/verifier; benchmark E3 có lợi và có đánh đổi | Workload thực, overhead ghi bền vững và benchmark Neo4j |
| Backup/restore | Diễn tập clone độc lập PASS E1 | RPO/RTO mục tiêu, lưu trữ backup dài hạn và diễn tập cutover |
| Phân tán A/B | Có cấu hình host–VM và hướng dẫn vận hành | Hai host vật lý độc lập, mạng và failure domain riêng |

Kết quả cho thấy đề tài đã hiện thực được cách tổ chức dữ liệu theo đúng vai trò từng kho và có các cơ chế kiểm chứng vượt ra ngoài CRUD cơ bản. Các điểm có giá trị là quyền sở hữu dữ liệu rõ ràng, route được bảo vệ bằng epoch, giao thức chuyển có kiểm dữ liệu, projection có thể phục hồi và diễn tập restore tách nguồn.

Mức độ chứng minh hiện tại phù hợp một hệ thống thực nghiệm có kiểm soát. Chưa có cơ sở để tuyên bố đạt HA, tải sản xuất, tính nhất quán tức thời xuyên kho hoặc chất lượng gợi ý đã tối ưu. Các hình chương 4 sẽ bổ sung khả năng quan sát trực tiếp nhưng cần giữ nguyên bối cảnh dataset và thời điểm đi kèm mỗi hình.

# CHƯƠNG 5. KẾT LUẬN

## 5.1. Tổng kết đề tài

Đề tài phân tích và triển khai kiến trúc dữ liệu cho OldShop dựa trên PostgreSQL, MongoDB, MinIO và Neo4j. Hệ thống sử dụng mô hình quan hệ để bảo vệ nghiệp vụ giao dịch, document để biểu diễn phần mở rộng, object storage cho media và graph để khai thác quan hệ.

Dữ liệu sản phẩm được phân mảnh ngang theo Bucket người bán; Core giữ directory, mapping và dữ liệu thương mại trung tâm. Các kỹ thuật phân mảnh dọc người dùng, phân vùng bảng, Outbox, Index theo cấu hình và phục hồi sang target riêng tạo thành phần hỗ trợ cho kiến trúc đó. Báo cáo đã trình bày mối liên hệ giữa thiết kế, mã nguồn và bằng chứng thực nghiệm theo cùng mục lục.

## 5.2. Những kết quả đạt được

Các kết quả chính gồm:

- Hoàn thiện mô hình chức năng và dữ liệu cho sàn mua bán đồ cũ, có phân quyền và kiểm soát giao dịch.
- Tích hợp bốn loại kho với nguồn sở hữu trường rõ ràng, tránh lấy projection làm nguồn quyết định giá hoặc tồn kho.
- Cài hợp đồng 256 Bucket, định danh ổn định, route có kiểm identity/lease/epoch, chuyển Bucket có verify và khả năng resume.
- Tái sử dụng sáu hợp đồng JSON/BSON, bảo toàn metadata MongoDB và đồng bộ graph bằng revision/generation.
- Tổ chức reporting SQL qua FDW chỉ đọc, phát hiện tình trạng dữ liệu không đầy đủ khi Site gặp lỗi.
- Quản lý Index bằng catalog/scope/release, có benchmark cho thấy lợi ích cụ thể và cả trường hợp chi phí tăng.
- Có bằng chứng tích hợp, smoke, probe dependency và diễn tập phục hồi SQL/MongoDB/MinIO cùng rebuild graph tại các đích clone.

Những kết quả này được giới hạn theo từng bộ kiểm chứng đã nêu ở chương 4. Sự hiện diện của công cụ vận hành và invariant giúp hệ thống có cơ sở tiếp tục phát triển, kiểm thử lại và đối chiếu khi thay đổi topology.

## 5.3. Những hạn chế và nội dung chưa hoàn thiện

Core, MongoDB, MinIO và Neo4j còn tập trung trên A trong sơ đồ A/B; Site B là VM cùng laptop nên chưa có độc lập lỗi phần cứng. Site C nhận mảnh dữ liệu nhưng không tự trở thành standby. Chưa có nghiệm thu HA, failover tự động hay mức phục vụ khi mất toàn host.

Phối hợp Core–Site dựa operation và recovery, còn MongoDB/Neo4j nhất quán sau cùng. Chuyển Bucket đóng ghi tạm thời; FDW không cung cấp snapshot nguyên tử toàn hệ. Đây là các giới hạn mô hình cần được xử lý ở API và quy trình vận hành.

Bộ dữ liệu và benchmark chủ yếu là lab hoặc dữ liệu tổng hợp; chưa có tải đồng thời sản xuất, chi phí ghi commit/fsync đầy đủ, RPO/RTO đã cam kết hoặc đánh giá precision/recall của tìm kiếm/gợi ý. Neo4j trong lab còn dùng credential quản trị theo runbook, vì vậy phân quyền graph chưa phải cấu hình production hoàn chỉnh.

Hệ tích hợp là target độc lập, chưa chuyển traffic/dữ liệu legacy thực. Những vấn đề nguồn như địa chỉ không khớp người mua hoặc trạng thái thanh toán lịch sử cần được audit trước import. Các hình minh chứng chương 4 và thông số CPU/RAM/VM của lượt thực nghiệm người thực hiện vẫn cần bổ sung. [TL02], [TL11], [TL12]

## 5.4. Định hướng phát triển

Ưu tiên đầu tiên là thực nghiệm trên hai hoặc nhiều host vật lý độc lập, đo ảnh hưởng mạng và định nghĩa hành vi khi một Site/kho dùng chung mất kết nối. Tiếp đó cần xác lập mục tiêu RPO/RTO, lưu backup ngoài máy nguồn, đo thời gian rebuild graph và diễn tập cutover với kiểm soát writer.

Ở lớp dữ liệu, có thể bổ sung kiểm invariant định kỳ, quan sát độ trễ projection theo revision và cảnh báo pending/dead tăng. Việc cân bằng Bucket nên dựa số hàng, dung lượng và tải thực thay vì chỉ số lượng Bucket. Chuyển Bucket trực tuyến là hướng nghiên cứu tiếp nếu thời gian đóng ghi hiện tại không đáp ứng yêu cầu.

Ở lớp hiệu năng, cần workload đại diện, tải nhiều luồng, số đo API đầu cuối và chi phí ghi bền vững trước khi phát hành thêm Index. Graph có thể được đánh giá bằng tập truy vấn gán nhãn, phản hồi người dùng và các chỉ số chất lượng gợi ý. Mọi mở rộng nên giữ nguyên nguyên tắc nguồn sở hữu dữ liệu, định danh ổn định và khả năng tái dựng đã xây dựng trong đề tài.

# TÀI LIỆU THAM KHẢO

Các tài liệu nội bộ dưới đây thuộc repository được khảo sát ngày 01/12/2026. Đường dẫn được tính tương đối từ thư mục chứa báo cáo. Mã TL dùng để truy vết nguồn thiết kế và số liệu, không ngụ ý mọi tài liệu cùng mô tả một môi trường thực nghiệm.

| Mã | Tài liệu hoặc mã nguồn |
| --- | --- |
| TL01 | [README của OldShop](../../../README.md) và `backend/app/api/`, `frontend/src/` |
| TL02 | [Runbook Polyglot tích hợp](../../runbooks/polyglot.md) |
| TL03 | [Hướng dẫn vận hành A/B, 28/11/2026](../../HUONG_DAN_VAN_HANH_OLDSHOP_POLYGLOT_AB.md) |
| TL04 | [Hợp đồng Bucket V2](../../../database/distributed/contracts/bucket-v2.json); `backend/app/services/allocation.py`; `backend/app/buckets/`; `backend/scripts/move_bucket.py` |
| TL05 | [Bộ sơ đồ Polyglot hiện có](../../diagram/polyglot/README.md), đặc biệt các sơ đồ 01, 02, 08, 11–14 |
| TL06 | `database/01_schema/`, `database/04_migrations/` và [SQL mở rộng Bucket](../../../database/distributed/bucket) |
| TL07 | `backend/app/schemas/documents.py`, `backend/app/services/mongo_schema.py`, `backend/scripts/init_mongo.py` |
| TL08 | `backend/app/services/storage.py`, `backend/app/core/config.py`, `backend/app/buckets/maintenance.py` |
| TL09 | [Schema Cypher](../../../database/neo4j/001_schema.cypher); `backend/app/services/neo4j.py`; `backend/scripts/graph.py` |
| TL10 | `backend/etl/`; `backend/app/buckets/documents.py`; `backend/app/buckets/projection.py` |
| TL11 | [Bằng chứng Polyglot ngày 27/11/2026](../../evidence/polyglot/validation.json); `deploy/scripts/test-polyglot.py` |
| TL12 | [Bằng chứng Bucket trước hợp nhất](../../evidence/bucket_site_neo4j/validation.json), [runtime](../../evidence/bucket_site_neo4j/runtime.json); `backend/tests/buckets/test_bucket_move.py` |
| TL13 | [README benchmark phân mảnh và Index](../../benchmark/fragmentation_indexing/README.md), [kết quả đầy đủ](../../benchmark/fragmentation_indexing/results.json); `backend/scripts/benchmark_fragmentation.py` |
| TL14 | [Catalog Index nền](../../../database/indexing/catalog.json), [bổ sung Bucket](../../../database/indexing/bucket.json), snapshot/release/scope trong cùng thư mục; `backend/scripts/bucket_indexes.py` |
| TL15 | `backend/scripts/bucket_backup_check.py`, `backend/scripts/bucket_restore_verify.py`, phần Backup/restore trong TL02 |
| TL16 | `deploy/docker-compose.bucket.yml`, `deploy/docker-compose.polyglot.yml`, `deploy/docker-compose.polyglot.remote-b.yml` |
| TL17 | [Hợp đồng seeding](../../../database/seeding/README.md), [profile demo-v3](../../../database/seeding/datasets/demo-v3-polyglot.json), [profile contract](../../../database/seeding/datasets/contract-polyglot.json) |
| TL18 | [Manifest benchmark hiện trạng ngày 05/11/2026](../../benchmark/manifest.json), [PostgreSQL summary](../../benchmark/pg/summary.json), [MongoDB summary](../../benchmark/mongo/summary.json) |
| TLC1 | PostgreSQL Global Development Group. [PostgreSQL 16 — Table Partitioning](https://www.postgresql.org/docs/16/ddl-partitioning.html). Truy cập 01/12/2026 |
| TLC2 | PostgreSQL Global Development Group. [PostgreSQL 16 — postgres_fdw](https://www.postgresql.org/docs/16/postgres-fdw.html). Truy cập 01/12/2026 |
| TLC3 | MongoDB. [Schema Validation](https://www.mongodb.com/docs/manual/core/schema-validation/). Truy cập 01/12/2026 |
| TLC4 | Neo4j. [Cypher Manual — Full-text indexes](https://neo4j.com/docs/cypher-manual/current/indexes/search-indexes/full-text-indexes/). Truy cập 01/12/2026 |

# PHỤ LỤC

## Phụ lục A. Danh mục bảng và cấu trúc cơ sở dữ liệu

Bảng sau tổng hợp các thực thể quan hệ logic phục vụ báo cáo. DDL gốc và migration là nơi tra cứu đầy đủ kiểu dữ liệu, default, FK, trigger và quyền. Một bảng có mặt vật lý ở Site để làm tham chiếu không mặc định có quyền sở hữu ngang với nguồn Core.

| Nhóm | Bảng | Cấu trúc hoặc vai trò chính | Nguồn chính |
| --- | --- | --- | --- |
| Người dùng | user_core | user_id, username, email, trạng thái, trust_score, các mốc thời gian | Core |
| Hồ sơ | user_profile | user_id PK/FK, full_name, phone_number, address, avatar_url | Core |
| Xác thực | user_secret | user_id PK/FK, password_hash, random_key, các token | Core |
| Ví | user_wallet | user_id PK/FK, balance NUMERIC(18,4) | Core |
| Vai trò | role, user_role | role_id; PK ghép user_id–role_id | Core |
| Địa chỉ | contact_info | contact_id, user_id, thông tin nhận hàng | Core |
| Danh mục | category | category_id, parent_id, name, trạng thái | Core; bản tham chiếu Site |
| Sản phẩm | product | product_id, seller_id, category_id, title, price, quantity, status, bucket_id, catalogue_revision | Owner Site |
| Ảnh | product_image | image_id, product_id, image_url, is_primary, display_order, metadata media | Cùng owner sản phẩm |
| Giỏ | shopping_cart | cart_id, user_id unique, last_updated | Core |
| Mục giỏ | shopping_cart_item | cart_item_id, cart_id, product_id, quantity, reservation_id | Core |
| Đơn | order | order_id, buyer_id, contact_id, payment_method_id, tổng tiền, trạng thái, operation_id | Core; HASH 4 partition |
| Chi tiết đơn | order_detail | order_detail_id, order_id, product_id, quantity, price_at_purchase, subtotal, product_snapshot, reservation_id | Core |
| Thực hiện đơn | order_fulfillment | PK ghép order_id–seller_id; bucket_id, status | Core |
| Thanh toán | payment_method, transaction | Loại phương thức; amount, status, reference và liên kết đơn | Core |
| Ý định thanh toán | payment_intent | Theo dõi tiến trình nhà cung cấp, chống lặp và phục hồi | Core |
| Khuyến mại | voucher | code, loại/giá trị giảm, điều kiện và lượt sử dụng | Core |
| Đánh giá/báo cáo | review | review_id, product_id, buyer_id, rating, content và mốc thời gian | Core |
| Phản hồi | system_feedback | feedback_id, user_id/guest_email, subject, content, status | Core |
| Nhật ký | system_log, violation_log | Actor/đối tượng, action/reason, created_at | Core; system_log RANGE tháng |
| Đăng ký Site | site_registry | site_id, dsn_alias, active | Core |
| Phân công | bucket_assignment | bucket_id, owner_site_id, ownership_epoch, mapping_revision, state | Core |
| Người bán–Bucket | seller_bucket | seller_id PK, bucket_id | Core và tham chiếu tại owner |
| Directory | catalogue_directory | product_id, seller_id, bucket_id, lifecycle, operation_id, request_hash | Core |
| Cấp ID | global_id_allocator | entity, next_id | Core |
| Quyền owner | bucket_lease | bucket_id, ownership_epoch, active/frozen/staging | Site |
| Giữ hàng | stock_reservation | reservation_id, operation_id, product_id, buyer_id, quantity, price, state, expires_at | Owner Site |
| Nhật ký tồn kho | stock_operation | operation_id, request_hash, result JSONB, created_at | Owner Site |
| Operation thương mại | commerce_operation | operation_id, user_id, kind, request_hash, state, payload/result JSONB | Core |
| Chuyển Bucket | bucket_moves | operation_id, bucket_id, source/target, old_epoch, state, details/checksum | Core |
| Seed | seed_runs, seed_entities, seed_manifest | Dataset, plan/hash, logical key/global ID, count/hash manifest | Core |
| Import | migration_import | Nhật ký import theo DDL migration 007 | Theo scope setup |
| Sự kiện | app_event, app_delivery | Event nguồn và trạng thái chuyển từng đích | Core và Site |
| ETL chung | etl_outbox, etl_runs, etl_state, etl_time_origin | Sự kiện, tiến độ và nguồn thời gian | Theo schema từng scope |
| Media/aggregate | media_deletions, report_daily_sales | Hàng chờ cleanup và tổng hợp | Theo pipeline và scope |
| Identity/schema | schema_migrations, bucket_installation, bucket_extension | Checksum migration, UUID, contract và core binding | Core và Site |
| Projection/worker | graph_projection_state, bucket_worker_state | Generation/state và heartbeat | Core |
| Index release | bucket_index_release | Binding cấu hình Index của installation | Theo scope setup |

View `users_full` tái dựng user; `bucket_reporting.product` hợp nhất sản phẩm owner cho báo cáo. Các bảng `order_h0..order_h3`, `system_log_YYYYMM` và `system_log_default` là partition vật lý, không cộng như những thực thể nghiệp vụ mới.

## Phụ lục B. Cấu trúc JSON/BSON chi tiết

| Cấu trúc | Trường và kiểu tiêu biểu | Quy tắc chính |
| --- | --- | --- |
| Document chung | _id:string; schema_version:1; deleted:bool | Cấm trường ngoài model; định danh document ổn định |
| ProductDetails | product_id/category_id:int; attributes:object; tags:array[string]; images/image_metadata:array; updated_at:Date | ID dương; metadata_revision≥0; image_metadata tối đa 1.000 |
| Dimensions | length/width/height:number; unit:string | Kích thước dương; unit cm/mm/m |
| Condition | grade:int; warranty_months:int; defects:array[string] | grade 1..10; bảo hành không âm |
| ObjectReference | bucket:string; key:string; content_type:string/null; size:int/null | bucket 3..63 ký tự; key 1..1.024; size không âm |
| ProductImageReference | ObjectReference + image_id, is_primary, display_order | image_id dương khi có; boolean ảnh chính |
| ImageMetadata | image_id:int; caption:string/null; description:string/null | caption≤255; description≤4.000 |
| OrderSnapshotItem | product_id, quantity, price_at_purchase_vnd, subtotal_vnd; các trường _current | quantity>0; tiền nguyên VND không âm |
| OrderSnapshot | order_id; buyer; items; payments; tổng tiền; order_status; order_date; etl | items không rỗng; order_status 0..4 |
| ReviewDocument | review_id, product_id, buyer_id, type, rating, moderation, evidence | report↔rating=0; review có rating 1..5 |
| SystemLogDocument | log_id; actor_id; action; resource; payload; created_at | action 1..100 ký tự; message tối đa 2.000 |
| ViolationLogDocument | log_id; target_user_id; actor_id; reason; action_taken; created_at | reason 1..500; actor có thể null vì nguồn không có |
| ContactMessageDocument | feedback_id; user_id; subject; content; status; attachments | status 0..2; mapping hiện tại giữ nội dung nhạy cảm ở PG |
| ETLMetadata | synced_at, source_updated_at, run_id, source_created_at | synced_at là datetime có timezone |

Ví dụ tham chiếu ảnh nhúng dưới đây minh họa cấu trúc, không phải bản ghi được trích từ lượt chạy:

```json
{
  "bucket": "product-images",
  "key": "products/minh-hoa/anh-1.jpg",
  "content_type": "image/jpeg",
  "size": 120000,
  "image_id": 100000,
  "is_primary": true,
  "display_order": 0
}
```

ID `_id` theo quy tắc `entity:id`; log phân vùng đưa cả thời gian vào định danh để phân biệt khóa ghép. Snapshot lưu tiền bằng số nguyên VND; `discount_value_current` của voucher là chuỗi số theo hợp đồng, không tự chuyển thành float. Khi xuất JSON thuần, thời gian được biểu diễn ISO 8601; trong collection, validator yêu cầu BSON Date.

## Phụ lục C. Danh mục Index của hệ thống

Danh mục bên dưới được sinh từ hai file cấu hình Index tại thời điểm biên soạn. Tập nền có thể chứa định nghĩa thuộc scope legacy; công cụ scope/release quyết định nơi cần triển khai. Dấu `*` đánh dấu unique; predicate, TTL và điều kiện scope đầy đủ cần đọc lại JSON nguồn. Index mặc định `_id_`, Index vật lý của partition và constraint ngầm định không được cộng thành các mục cấu hình mới.

<!-- INDEXES:START -->
### C.1. Catalog nền — PostgreSQL

| Bảng | Tên Index | Phương pháp / khóa | Điều kiện |
| --- | --- | --- | --- |
| category | category_name_key * | btree: name ASC | — |
| category | category_pkey * | btree: category_id ASC | — |
| category | idx_category_created_at | btree: created_at ASC | — |
| category | idx_category_is_active | btree: is_active ASC | is_deleted eq false |
| category | idx_category_name_active * | btree: name ASC | is_deleted eq false |
| category | idx_category_parent | btree: parent_id ASC | is_deleted eq false |
| contact_info | contact_info_pkey * | btree: contact_id ASC | — |
| contact_info | idx_contact_info_default | btree: is_default ASC | is_deleted eq false |
| contact_info | idx_contact_info_user | btree: user_id ASC | — |
| etl_outbox | etl_outbox_pkey * | btree: event_id ASC | — |
| etl_outbox | idx_etl_outbox_entity_pending | btree: entity_type ASC, entity_key ASC, event_id ASC | status ne "done" |
| etl_outbox | idx_etl_outbox_pending | btree: available_at ASC, event_id ASC | status in ["pending", "dead"] |
| etl_outbox | idx_etl_outbox_pending_event | btree: event_id ASC, available_at ASC | status in ["pending", "dead"] |
| etl_runs | etl_runs_pkey * | btree: run_id ASC | — |
| etl_runs | idx_etl_runs_aggregate_success | btree: ended_at DESC | status eq "success" AND details has_key "aggregate" |
| etl_runs | idx_etl_runs_started | btree: started_at DESC | — |
| etl_state | etl_state_pkey * | btree: name ASC | — |
| etl_time_origin | etl_time_origin_pkey * | btree: source_table ASC, source_key ASC, field_name ASC | — |
| media_deletions | idx_media_deletions_due | btree: available_at ASC, deletion_id ASC | status eq "pending" |
| media_deletions | media_deletions_pkey * | btree: deletion_id ASC | — |
| media_deletions | media_deletions_url_path_key * | btree: url_path ASC | — |
| order | idx_order_voucher_lookup | btree: voucher_id ASC | — |
| order | order_day4_new_buyer_id_idx | btree: buyer_id ASC | is_deleted eq false |
| order | order_day4_new_buyer_id_order_date_idx | btree: buyer_id ASC, order_date DESC | is_deleted eq false |
| order | order_day4_new_order_date_idx | btree: order_date ASC | is_deleted eq false |
| order | order_day4_new_order_status_idx | btree: order_status ASC | is_deleted eq false |
| order | order_day4_new_pkey * | btree: order_id ASC | — |
| order_detail | idx_order_detail_order | btree: order_id ASC | — |
| order_detail | idx_order_detail_product_order | btree: product_id ASC, order_id ASC | — |
| order_detail | order_detail_pkey * | btree: order_detail_id ASC | — |
| payment_method | payment_method_method_name_key * | btree: method_name ASC | — |
| payment_method | payment_method_pkey * | btree: payment_method_id ASC | — |
| product | idx_product_catalogue | btree: category_id ASC, created_at DESC | status eq 1 AND is_deleted eq false |
| product | idx_product_category | btree: category_id ASC | is_deleted eq false |
| product | idx_product_created_at | btree: created_at ASC | is_deleted eq false |
| product | idx_product_description_trgm | gin: description gin_trgm_ops | status eq 1 AND is_deleted eq false |
| product | idx_product_price | btree: price ASC | is_deleted eq false |
| product | idx_product_seller | btree: seller_id ASC | is_deleted eq false |
| product | idx_product_status | btree: status ASC | is_deleted eq false |
| product | idx_product_title | gin: tsvector(english, title) | is_deleted eq false |
| product | idx_product_title_trgm | gin: title gin_trgm_ops | status eq 1 AND is_deleted eq false |
| product | idx_product_visible_date_id | btree: created_at DESC, product_id ASC | status eq 1 AND is_deleted eq false |
| product | product_pkey * | btree: product_id ASC | — |
| product_image | idx_product_image_product | btree: product_id ASC | — |
| product_image | idx_product_image_url | btree: image_url ASC | — |
| product_image | product_image_pkey * | btree: image_id ASC | — |
| report_daily_sales | report_daily_sales_pkey * | btree: report_date ASC, seller_id ASC, category_id ASC | — |
| review | idx_review_buyer | btree: buyer_id ASC | — |
| review | idx_review_product | btree: product_id ASC | — |
| review | idx_review_rating | btree: rating ASC | — |
| review | review_pkey * | btree: review_id ASC | — |
| role | idx_role_created_at | btree: created_at ASC | — |
| role | idx_role_name | btree: role_name ASC | is_deleted eq false |
| role | role_pkey * | btree: role_id ASC | — |
| role | role_role_name_key * | btree: role_name ASC | — |
| shopping_cart | shopping_cart_pkey * | btree: cart_id ASC | — |
| shopping_cart | shopping_cart_user_id_key * | btree: user_id ASC | — |
| shopping_cart_item | idx_shopping_cart_item_cart | btree: cart_id ASC | — |
| shopping_cart_item | idx_shopping_cart_item_product | btree: product_id ASC | — |
| shopping_cart_item | shopping_cart_item_pkey * | btree: cart_item_id ASC | — |
| shopping_cart_item | uq_cart_product * | btree: cart_id ASC, product_id ASC | — |
| system_feedback | idx_system_feedback_created_at | btree: created_at ASC | — |
| system_feedback | idx_system_feedback_status | btree: status ASC | — |
| system_feedback | idx_system_feedback_user | btree: user_id ASC | — |
| system_feedback | system_feedback_pkey * | btree: feedback_id ASC | — |
| system_log | idx_system_log_action | btree: action ASC | — |
| system_log | idx_system_log_created_at | btree: created_at ASC | — |
| system_log | idx_system_log_user | btree: user_id ASC | — |
| system_log | system_log_day4_new_pkey * | btree: log_id ASC, created_at ASC | — |
| transaction | idx_transaction_fraud_score | btree: fraud_score ASC | — |
| transaction | idx_transaction_order | btree: order_id ASC | — |
| transaction | idx_transaction_status | btree: transaction_status ASC | — |
| transaction | idx_transaction_user | btree: user_id ASC | — |
| transaction | transaction_pkey * | btree: transaction_id ASC | — |
| transaction | transaction_reference_number_key * | btree: reference_number ASC | — |
| user_core | idx_user_created_at | btree: created_at ASC | — |
| user_core | idx_user_email_active * | btree: email ASC | is_deleted eq false |
| user_core | idx_user_email_verified | btree: email_verified ASC | is_deleted eq false |
| user_core | idx_user_is_active | btree: is_active ASC | is_deleted eq false |
| user_core | idx_user_username_active * | btree: username ASC | is_deleted eq false |
| user_core | user_email_key * | btree: email ASC | — |
| user_core | user_pkey * | btree: user_id ASC | — |
| user_core | user_username_key * | btree: username ASC | — |
| user_profile | idx_user_profile_avatar_url | btree: avatar_url ASC | — |
| user_profile | user_profile_pkey * | btree: user_id ASC | — |
| user_role | idx_user_role_role_user | btree: role_id ASC, user_id ASC | — |
| user_role | user_role_pkey * | btree: user_id ASC, role_id ASC | — |
| user_secret | user_secret_pkey * | btree: user_id ASC | — |
| user_secret | user_secret_random_key_key * | btree: random_key ASC | — |
| user_wallet | user_wallet_pkey * | btree: user_id ASC | — |
| violation_log | idx_violation_log_created_at | btree: created_at ASC | — |
| violation_log | idx_violation_log_user | btree: user_id ASC | — |
| violation_log | violation_log_pkey * | btree: log_id ASC | — |
| voucher | idx_voucher_code_active * | btree: code ASC | is_active eq true |
| voucher | idx_voucher_created_at | btree: created_at ASC | — |
| voucher | idx_voucher_valid_to | btree: valid_to ASC | is_active eq true |
| voucher | voucher_code_key * | btree: code ASC | — |
| voucher | voucher_pkey * | btree: voucher_id ASC | — |
| product | idx_product_visible_seller_date_id | btree: seller_id ASC, created_at DESC, product_id ASC | status eq 1 AND is_deleted eq false |
### C.2. Bổ sung Bucket — PostgreSQL

| Bảng | Tên Index | Phương pháp / khóa | Điều kiện |
| --- | --- | --- | --- |
| app_delivery | app_delivery_pending | btree: target ASC, available_at ASC, event_id ASC | status eq "pending" |
| app_event | app_event_entity_boundary | btree: entity ASC, entity_id ASC, event_id ASC | — |
| catalogue_directory | catalogue_directory_seller | btree: seller_id ASC, product_id ASC | — |
| product | product_bucket_date | btree: bucket_id ASC, created_at DESC, product_id ASC | is_deleted eq false |
### C.3. Catalog nền — MongoDB

| Collection | Tên Index | Khóa | Tùy chọn |
| --- | --- | --- | --- |
| product_details | product_id_1 * | product_id:1 | — |
| product_details | category_id_1_attributes.brand_1 | category_id:1, attributes.brand:1 | — |
| product_details | idx_product_attributes | attributes.$**:1 | — |
| product_details | idx_live_product_image_key | images.key:1 | {"partialFilterExpression":{"deleted":false}} |
| product_details | description_text_tags_text | description:text, tags:text | — |
| reviews | review_id_1 * | review_id:1 | — |
| reviews | product_id_1_created_at_-1 | product_id:1, created_at:-1 | — |
| reviews | type_1_status_1 | type:1, status:1 | {"partialFilterExpression":{"type":"report","status":"pending"}} |
| order_snapshots | order_id_1 * | order_id:1 | — |
| order_snapshots | buyer.id_1_order_date_-1 | buyer.id:1, order_date:-1 | — |
| order_snapshots | order_status_1_order_date_-1 | order_status:1, order_date:-1 | — |
| system_logs | log_id_1_created_at_1 * | log_id:1, created_at:1 | — |
| system_logs | created_at_1 | created_at:1 | {"expireAfterSeconds":7776000} |
| system_logs | action_1_actor_id_1_created_at_-1 | action:1, actor_id:1, created_at:-1 | — |
| violation_logs | log_id_1 * | log_id:1 | — |
| violation_logs | target_user_id_1_created_at_-1 | target_user_id:1, created_at:-1 | — |
| contact_messages | feedback_id_1 * | feedback_id:1 | — |
| contact_messages | status_1_created_at_-1 | status:1, created_at:-1 | — |
| etl_errors | resolved_1_last_at_1 | resolved:1, last_at:1 | — |
### C.4. Bổ sung Bucket — MongoDB

| Collection | Tên Index | Khóa | Tùy chọn |
| --- | --- | --- | --- |
| product_details | graph_metadata_pending | graph_pending_revision:1 | — |
<!-- INDEXES:END -->

Neo4j có bảy unique constraint: `bucket_user_key`, `bucket_product_key`, `bucket_image_key`, `bucket_category_key`, `bucket_order_key`, `bucket_orderitem_key`, `bucket_review_key`; mỗi constraint áp dụng trên `key` của label tương ứng. Full-text `image_metadata_text` áp dụng cho `Image.search_text` và `Image.search_text_folded`. Danh mục này là định nghĩa từ `001_schema.cypher`, không bao gồm Index hệ thống ngoài phạm vi quản lý.

## Phụ lục D. Cấu hình và lệnh triển khai hệ thống

Các lệnh sau dùng target lab tích hợp local mới, chạy từ root repository. Đây là hướng dẫn tái lập, không phải các lệnh đã thực thi trong lúc soạn báo cáo. Với hệ đã có dữ liệu, cần áp dụng migration theo runbook và giữ nguyên volume.

```bash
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
dc exec -T tools python -m scripts.seed plan \
  --dataset demo-v3-polyglot --output /tmp/demo-plan.json
dc exec -T tools python -m scripts.seed apply --plan /tmp/demo-plan.json
dc exec -T tools python -m scripts.bucket_fdw
dc exec -T tools python -m scripts.bucket_indexes --explain
dc up -d --wait --wait-timeout 180 backend worker frontend
```

| Dịch vụ | Endpoint target tích hợp local |
| --- | --- |
| Giao diện | http://localhost:57700 |
| API docs | http://localhost:57780/api/docs |
| Readiness | http://localhost:57780/health/ready |
| Graph/worker capability | http://localhost:57780/health/capabilities |
| Core / Site A / Site B / Site C | localhost:57730 / 57731 / 57732 / 57733 |
| MongoDB | localhost:57717 |
| MinIO API / Console | localhost:57790 / http://localhost:57791 |
| Neo4j Browser / Bolt | http://localhost:57774 / localhost:57787 |

Với topology A/B, thêm `-f deploy/docker-compose.polyglot.remote-b.yml` theo hướng dẫn TL03; Site B local bị loại khỏi khởi động mặc định và DSN chuyển sang VM. Cấu hình lab hiện có dùng `192.168.56.101:57732`; địa chỉ của môi trường khác phải được cấu hình và kiểm identity lại. File env của B được tạo/cấp phát theo hướng dẫn A/B, không ghi credential vào báo cáo.

Các lệnh kiểm tra thường dùng:

```bash
dc exec -T tools python -m scripts.graph status
dc exec -T tools python -m scripts.verify_seed --include-graph
dc exec -T tools python -m scripts.bucket_indexes
dc exec -T tools python -m scripts.polyglot_probe ready
```

Diễn tập phục hồi cần đóng writer và dùng tên thư mục output chưa tồn tại:

```bash
dc stop -t 30 frontend backend worker
dc up -d --wait --wait-timeout 120 restore-minio
dc run --rm restore-minio-init
dc exec -T tools python -m scripts.graph reconcile
dc exec -T tools python -m scripts.bucket_backup_check \
  --output /tmp/restore-check-01 --restore-endpoint restore-minio:9000
dc up -d --wait backend worker frontend
```

Không chạy `down -v` để tạm dừng lab. Lệnh đó xóa volume và không thuộc quy trình kiểm chứng của báo cáo.

## Phụ lục E. Truy vấn và kết quả kiểm thử thực nghiệm

Những truy vấn dưới đây phục vụ chụp minh chứng và đối chiếu. Cần chọn đúng database, namespace, ID và thời điểm dữ liệu của lượt thực nghiệm; chúng không có kết quả đầu ra được bịa sẵn.

**E.1. Core: phân bố owner và sản phẩm hợp nhất**

```sql
SELECT owner_site_id, state, count(*) AS bucket_count
FROM bucket_assignment
GROUP BY owner_site_id, state
ORDER BY owner_site_id, state;

SELECT site_id, count(*) AS product_count
FROM bucket_reporting.product
GROUP BY site_id
ORDER BY site_id;

SELECT count(*) AS total_owner_products
FROM bucket_reporting.product;
```

Điều kiện đạt: đủ Bucket theo contract, không có trạng thái moving ngoài operation có chủ đích; view reporting đọc đủ owner và không tính shadow. Khi Site thiếu, truy vấn hợp nhất phải phản ánh lỗi theo thiết kế.

**E.2. PostgreSQL: phát hiện mảnh user bị thiếu**

```sql
SELECT c.user_id
FROM user_core c
LEFT JOIN user_profile p USING (user_id)
LEFT JOIN user_secret s USING (user_id)
LEFT JOIN user_wallet w USING (user_id)
WHERE p.user_id IS NULL OR s.user_id IS NULL OR w.user_id IS NULL;

SELECT count(*) FROM user_core;
SELECT count(*) FROM users_full;
```

Điều kiện đạt: truy vấn thiếu mảnh không có hàng; số lượng phù hợp cùng phạm vi dữ liệu. Kiểm đủ tính không mất mát ở thời điểm migration dùng phép EXCEPT ALL hai chiều đã có trong migration 003, không chỉ hai count này.

**E.3. Owner Site: Index và kế hoạch danh sách theo Bucket**

```sql
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname='public' AND tablename='product';

EXPLAIN (ANALYZE, BUFFERS)
SELECT product_id FROM product
WHERE NOT is_deleted
  AND bucket_id = (SELECT min(bucket_id) FROM bucket_lease WHERE state='active')
ORDER BY created_at DESC, product_id
LIMIT 20;
```

Cần ghi dataset, owner Site, actual rows, buffers, sort và execution time. Để so baseline với Index, chọn cùng Bucket có dữ liệu và cùng câu truy vấn; không gộp thời gian khởi tạo hoặc thay filter giữa hai lần đo.

**E.4. MongoDB: cấu trúc và kế hoạch lookup chỉ đọc**

```javascript
use oldshop_polyglot
db.product_details.getIndexes()
const sample = db.product_details.findOne({deleted:false});
if (!sample) throw new Error('Chưa có product_details active');
const q = {product_id:sample.product_id};
db.product_details.find(q).hint({$natural:1}).explain('executionStats');
db.product_details.find(q).hint('product_id_1').explain('executionStats');
db.product_details.findOne(q);
```

Điều kiện đánh giá: cùng số kết quả; so totalDocsExamined, totalKeysExamined và stage. Thời gian explain ở độ phân giải ms có thể bằng 0. Đây là kiểm kế hoạch đọc, không phải phép đo tải HTTP hoặc chi phí ghi.

**E.5. Core: tình trạng delivery và operation chuyển Bucket**

```sql
SELECT target, status, count(*)
FROM app_delivery
GROUP BY target, status
ORDER BY target, status;

SELECT bucket_id, source_site, target_site, old_epoch, state,
       details->>'checksum' AS checksum
FROM bucket_moves
ORDER BY updated_at;
```

Cần kiểm thêm delivery ở từng Site và core Outbox; một bảng core sạch không có nghĩa toàn topology đã đồng bộ. Lệnh `graph status` tổng hợp các nguồn và metadata pending thuận tiện hơn cho quan sát thường ngày.

**E.6. Neo4j: trạng thái Index và cụm đồ thị**

```cypher
SHOW INDEXES YIELD name, state, type
RETURN name, state, type ORDER BY name;

MATCH (p:Product)-[r:HAS_IMAGE|IN_CATEGORY]->(n)
WHERE p.namespace = 'demo-v3-polyglot:g1'
RETURN p,r,n LIMIT 40;
```

Thay namespace bằng giá trị thực trong trạng thái Core/graph. Giới hạn hình để đọc rõ quan hệ; không lấy tổng số node của mọi generation làm số node của bộ dữ liệu đang hoạt động.

**E.7. Bảng truy vết kết quả định lượng đã sử dụng**

| Kết quả trong báo cáo | Đường dẫn artifact | Trường dữ liệu |
| --- | --- | --- |
| 40 user, 1.000 product, 2.000 image, 120 order, 240 detail, 56 review | docs/evidence/polyglot/validation.json | dataset.seed_counts |
| 26 integration tests; 83,35 giây | docs/evidence/polyglot/validation.json | integration_tests |
| 229 passed, 85 skipped legacy | docs/evidence/polyglot/validation.json | legacy_regression |
| Neo4j/Mongo/MinIO/B failure probes | docs/evidence/polyglot/validation.json | service_failure_probes |
| Restore 34 media object; 138,158 giây; generation riêng | docs/evidence/polyglot/validation.json | restore |
| 10 operation move Bucket 51 | docs/evidence/bucket_site_neo4j/runtime.json | moves |
| Test vector seller→Bucket | docs/evidence/bucket_site_neo4j/runtime.json | test_vectors |
| Related HTTP 200, 10 items | docs/evidence/bucket_site_neo4j/validation.json | http_smoke_final |
| Tìm alphaonly trả image 100008 | docs/evidence/bucket_site_neo4j/runtime.json | image_query |
| p95 PostgreSQL trước/sau và overhead | docs/benchmark/fragmentation_indexing/results.json | postgresql.candidates |
| p95 MongoDB và keys/docs examined | docs/benchmark/fragmentation_indexing/results.json | mongodb.before/after |

Các vị trí Hình 4.1–4.18 là chỗ chèn ảnh do người thực hiện cung cấp, không phải hình đã được tạo hoặc ảnh chụp được xác nhận trong lượt biên soạn này. Khi thay hình, cần kiểm lại lời dẫn và số liệu trong cùng mục để chúng cùng phản ánh một phiên bản và bộ dữ liệu.
