# Quy tắc phát triển dự án mr_bilingual_subtitle

## 1. Giao tiếp & Phản hồi
- Luôn trả lời, giải thích và viết báo cáo bằng tiếng Việt ngắn gọn, đi thẳng vào vấn đề.

## 2. Quản lý Subagents (Bắt buộc)
- **Giới hạn luồng:** Tuyệt đối chỉ tạo và chạy **tối đa 1 đến 2 subagents (Gemini 4 Hydrogen)** cùng một lúc.
- **Gom nhóm tác vụ:** Không chia lẻ từng file vụn vặt; gom các file trong cùng một module (DataSource, Repository, BLoC, Test) để xử lý tuần tự.
- **Kiểm duyệt:** Sau khi Hydrogen viết code xong, Orchestrator (Carbon) phải trực tiếp đọc lại toàn bộ thay đổi, tìm lỗi logic và đối chiếu với QA Gate trước khi báo cáo hoàn thành.

## 3. Kiến trúc & Tiêu chuẩn code Flutter
- Tuân thủ nghiêm ngặt **Clean Architecture** (`data`, `domain`, `presentation`) và quản lý trạng thái bằng **BLoC**.
- Viết code sạch, chia nhỏ component, ưu tiên tái sử dụng và không để lại comment thừa.
- Đảm bảo giao diện tương thích màn hình nhỏ (`320x640`) với hệ số phóng chữ `1.6x` (tuyệt đối không dùng chiều cao cố định gây tràn pixel).
- Luôn viết kèm Unit Test / Widget Test cho mọi tính năng mới.

## 4. Quy trình nghiệm thu (QA Gate)
- Kết thúc mỗi giai đoạn, bắt buộc chạy `flutter analyze` (phải đạt `No issues found`) và `flutter test` (đạt 100% pass) trước khi dừng lại chờ lệnh tiếp theo.
