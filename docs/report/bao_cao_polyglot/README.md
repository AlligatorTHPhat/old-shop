# Báo cáo OldShop theo mục lục 5 chương

- [Bản Markdown](BAO_CAO_HE_THONG_OLDSHOP.md)
- [Bản Word chỉnh sửa được](BAO_CAO_HE_THONG_OLDSHOP.docx)

Hai bản có cùng nội dung, đủ các mục trong đề cương, tài liệu tham khảo và phụ lục A–E. Bản Word dùng khổ A4, font Times New Roman, heading phân cấp, mục lục có liên kết, bảng lặp dòng tiêu đề và đánh số trang.

Chín sơ đồ tổng quát trong `assets/` có bản PNG nhúng vào báo cáo và SVG để phóng to/in. Sơ đồ được vẽ từ cấu trúc dự án và rút gọn nội dung tương ứng trong `docs/diagram/polyglot`; không sử dụng ảnh minh chứng thực nghiệm thay cho sơ đồ thiết kế.

Chương 4 có 18 vị trí chèn hình do người thực hiện bổ sung. Số liệu có nguồn trong repository, kèm phân biệt môi trường, bộ dữ liệu và giới hạn kiểm chứng. Không có lệnh triển khai, seed, benchmark hoặc thao tác dữ liệu ứng dụng nào được thực thi để viết báo cáo này.

Để sửa nội dung, chỉnh bản `.md` rồi chạy từ root repository:

```bash
python docs/report/bao_cao_polyglot/build_report.py
```

Công cụ cần `python-docx`, `markdown-it-py`, `matplotlib` đã có trong môi trường biên soạn. Nó vẽ lại sơ đồ, cập nhật mục lục/danh mục Index từ JSON trong dự án và tạo lại DOCX tại cùng thư mục; không kết nối database. Nếu có sửa trực tiếp Word hoặc thay ảnh chương 4 trong Word, hãy lưu bản riêng trước khi chạy lại vì DOCX sẽ được tạo lại từ Markdown.

Thông tin trường, sinh viên và giảng viên chưa được cung cấp nên không tự điền trên bìa. Người thực hiện có thể thêm các thông tin này trước khi nộp.
