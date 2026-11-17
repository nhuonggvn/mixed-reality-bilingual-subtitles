# KẾ HOẠCH ĐỒ ÁN TỐT NGHIỆP

## 1. Thông tin chung về đề tài
- **Tên đề tài:** Nghiên cứu và phát triển ứng dụng hiển thị phụ đề dịch thuật song ngữ trong môi trường thực tế hỗn hợp.
- **Phần cứng mục tiêu:**
  - **Thiết bị xử lý và điều khiển trung tâm:** Điện thoại OnePlus Ace 3V (vi xử lý Snapdragon 7+ Gen 3, RAM 12GB/16GB, Android 14).
  - **Thiết bị hiển thị thực tế hỗn hợp (Mixed Reality):** Kính Meta Quest 3 (vi xử lý Snapdragon XR2 Gen 2, camera xuyên thấu màu Full-Color Passthrough, hệ điều hành Meta Horizon OS).
- **Kiến trúc tổng thể đã chốt:**
  - Ứng dụng trung tâm viết bằng **Flutter** theo kiến trúc **Clean Architecture (MVVM / BLoC)**.
  - Nhận dạng giọng nói thời gian thực On-Device (`speech_to_text` với chế độ `partialResults` và nối phiên liên tục).
  - Dịch thuật song ngữ Offline trên thiết bị (`google_mlkit_translation`) kết hợp tùy chọn gọi REST API đám mây để làm bảng đối chứng thực nghiệm.
  - Trạm phát nội bộ bảo mật (`HTTPS` + `Secure WebSocket`) chạy trực tiếp từ nhân `dart:io` bên trong ứng dụng Flutter trên điện thoại.
  - Giao diện Thực tế hỗn hợp trên kính Meta Quest 3 dùng chuẩn **WebXR (`immersive-ar`)** mở qua trình duyệt Meta Quest Browser, giúp bật chế độ xuyên thấu không cần cài đặt tệp APK rời (Zero-Install Thin Client).

---

## 2. Sơ đồ luồng dữ liệu và mục tiêu độ trễ (Latency Budget)

Luồng dữ liệu thời gian thực đi qua 5 chặng liên tiếp:

```text
[Giọng nói môi trường]
       | (1. Thu âm và tiền xử lý qua Micro OnePlus Ace 3V: 50ms - 100ms)
       v
[Nhận dạng giọng nói STT (speech_to_text - partialResults)]
       | (2. Tạo chuỗi tạm thời tức thì và điều tiết Throttle 150ms)
       v
[Dịch máy song ngữ Offline (google_mlkit_translation)]
       | (3. Thời gian suy luận dịch cặp Anh - Việt: 20ms - 40ms)
       v
[Trạm phát Secure WebSocket nội bộ qua Wi-Fi Hotspot trực tiếp]
       | (4. Truyền tải gói JSON siêu nhẹ qua mạng cục bộ: 5ms - 15ms)
       v
[Trình kết xuất WebXR (immersive-ar Passthrough) trên Meta Quest 3]
       | (5. Cập nhật bảng phụ đề 3D làm mượt LERP tại 72Hz - 90Hz: 15ms - 30ms)
       v
[Hiển thị song ngữ trước tầm nhìn người đeo kính]
```

- **Tổng ngân sách độ trễ mục tiêu (End-to-End Latency):** Từ **240ms đến 435ms** (đạt ngưỡng dưới 500ms cho giao tiếp hội thoại tự nhiên).

---

## 3. Lộ trình triển khai 6 Giai đoạn (Giai đoạn 0 đến Giai đoạn 5)

| Giai đoạn | Đầu việc chính | Sản phẩm đầu ra (Deliverables) | Tiêu chí kiểm thử đạt chuẩn (QA Gate) |
|---|---|---|---|
| **Giai đoạn 0: Nền tảng & Kiến trúc** *(Hoàn tất)* | - Khởi tạo dự án Flutter `mr_bilingual_subtitle`.<br>- Tổ chức cấu trúc thư mục Clean Architecture (`core`, `subtitle_session`, `mr_gateway`, `history`).<br>- Xây dựng bộ thành phần UI chuẩn (`CustomAppBar`, `BaseInfoCard`) và màn hình `HomeScreen`.<br>- Lập tài liệu Kế hoạch và Sổ tay Bảo vệ. | - Cây thư mục đầy đủ và sạch sẽ.<br>- `HomeScreen` hoàn chỉnh.<br>- Bộ kiểm thử Widget Test cơ bản và kiểm thử chống tràn màn hình 320dp. | - `flutter analyze` báo `No issues found`.<br>- `flutter test` vượt qua 100% bài kiểm tra, bao gồm bài test thu hẹp màn hình `320x640` với cỡ chữ phóng đại `1.6x`. |
| **Giai đoạn 1: Trạm phát Gateway (`mr_gateway`)** *(Hoàn tất)* | - Tạo chứng chỉ SSL tự ký lưu trong `assets/certs/` bằng OpenSSL.<br>- Cài đặt `HttpServer` bảo mật (`SecurityContext`) trên cổng 8443 bằng `dart:io`.<br>- Nâng cấp kết nối lên `WebSocketTransformer` để truyền nhận gói JSON song ngữ.<br>- Bổ sung cơ chế đo thời gian khứ hồi (`Ping/Pong RTT`) và lấy IP Wi-Fi Hotspot tự động. | - Lớp `MrGatewayDataSource` và `GatewayBloc` hoàn chỉnh.<br>- Trang Web kiểm tra kết nối thử nghiệm từ máy tính và kính. | - Unit Test kiểm tra đóng/mở cổng mạng, xử lý ngoại lệ mất kết nối và phân tích gói JSON.<br>- Đo thực tế độ trễ truyền nhận mạng cục bộ qua Wi-Fi Hotspot dưới 15ms. |
| **Giai đoạn 2: Giao diện Thực tế hỗn hợp WebXR** | - Viết giao diện HTML/CSS/JavaScript sử dụng Three.js và API WebXR `immersive-ar` đặt trong `assets/webxr/`.<br>- Kích hoạt nền trong suốt (`alpha: true`) để hiển thị camera xuyên thấu màu trên Meta Quest 3.<br>- Cài đặt thuật toán làm mượt theo hướng nhìn (Smooth Follow LERP) và chế độ ghim không gian (World-Locked). | - Bộ tệp WebXR hoàn chỉnh phục vụ trực tiếp từ App Flutter.<br>- Bảng phụ đề song ngữ 3D sắc nét trên Meta Quest 3. | - Mở thành công chế độ `immersive-ar` trên Meta Quest Browser.<br>- Tốc độ khung hình ổn định từ 72 FPS trở lên, chữ không rung giật khi xoay đầu. |
| **Giai đoạn 3: Đường ống STT & Dịch thuật (`subtitle_session`)** | - Tích hợp `speech_to_text` cấu hình `partialResults: true` và cơ chế tự động nối phiên nghe khi Android tự ngắt im lặng.<br>- Xây dựng bộ lọc điều tiết luồng dịch (Throttle 150ms) để chống quá tải CPU.<br>- Tích hợp `google_mlkit_translation` tải gói ngôn ngữ Offline Anh - Việt. | - Lớp `SpeechDataSource`, `OfflineTranslationDataSource`, `SubtitleSessionBloc`.<br>- Nút bật/tắt phiên dịch song ngữ thời gian thực trên `HomeScreen`. | - Unit Test kiểm tra thuật toán Throttle (chặn gọi dịch liên tục dưới 150ms) và cơ chế nối phiên.<br>- Thử nghiệm chạy hoàn toàn Offline khi tắt Wi-Fi Internet và dữ liệu di động. |
| **Giai đoạn 4: Lưu trữ & Điều khiển từ xa (`history`)** | - Tích hợp SQLite (`sqflite`) lưu lịch sử các câu hội thoại đã dịch kèm dấu thời gian và thông số độ trễ.<br>- Thêm thanh điều khiển trên điện thoại để thay đổi cỡ chữ, độ cao, chế độ bám đầu/ghim vị trí trên kính theo thời gian thực.<br>- Cài đặt nhánh dịch Cloud qua REST API để làm nhóm đối chứng. | - Tính năng xem lại, tìm kiếm và xuất lịch sử hội thoại.<br>- Bảng tùy chỉnh thông số hiển thị WebXR từ xa.<br>- Công tắc chuyển đổi Offline / Cloud. | - Unit Test kiểm tra thao tác CRUD SQLite và hàm ánh xạ Model.<br>- Khi chỉnh thanh trượt trên điện thoại, bảng phụ đề trên kính Meta Quest 3 thay đổi kích thước tức thì. |
| **Giai đoạn 5: Thực nghiệm QA & Hoàn thiện Báo cáo** | - Thiết kế kịch bản đo đạc tự động độ trễ từng chặng, mức tiêu hao pin trên OnePlus Ace 3V và Meta Quest 3 trong 30 phút liên tục.<br>- Chạy đối chiếu độ chính xác bản dịch (BLEU / WER) giữa mô hình Offline (ML Kit) và mô hình Cloud.<br>- Hoàn thiện quyển báo cáo tốt nghiệp và diễn tập bảo vệ theo Sổ tay. | - Bộ số liệu thực nghiệm và biểu đồ phân tích định lượng.<br>- Mã nguồn đóng gói hoàn chỉnh kèm toàn bộ Unit/Widget/Integration Test. | - Toàn bộ bộ kiểm thử tự động đạt 100%.<br>- Chạy thử nghiệm thực tế qua Wi-Fi Hotspot ổn định liên tục trong thời gian diễn tập bảo vệ. |
