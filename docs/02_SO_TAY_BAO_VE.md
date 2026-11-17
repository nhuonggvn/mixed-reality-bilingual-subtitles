# SỔ TAY BẢO VỆ ĐỒ ÁN TỐT NGHIỆP

Tài liệu này giúp bạn nắm chắc 100% cấu trúc mã nguồn và lý do thiết kế kiến trúc để tự tin trả lời các câu hỏi phản biện của Hội đồng bảo vệ.

---

## 1. Giải thích cấu trúc thư mục Clean Architecture trong `lib/`

Toàn bộ mã nguồn Flutter được chia thành 2 phần rõ ràng: lớp lõi dùng chung (`core/`) và các tính năng nghiệp vụ độc lập (`features/`).

### 1.1. Lớp lõi dùng chung (`lib/core/`)
- `constants/`: Chứa các hằng số cấu hình toàn hệ thống như tên thiết bị (`OnePlus Ace 3V`, `Meta Quest 3`), cổng mạng `8443`, chu kỳ điều tiết `150ms`. Giúp tránh việc viết cứng (hard-code) giá trị rải rác trong code.
- `error/`: Định nghĩa lớp cha `Failure` và các lớp lỗi cụ thể (`ServerGatewayFailure`, `SpeechRecognitionFailure`, `TranslationFailure`, `StorageFailure`) để chuẩn hóa việc báo lỗi từ tầng xử lý dữ liệu lên giao diện.
- `theme/`: Quy hoạch tập trung bảng màu tối (`AppColors`), kiểu chữ (`AppTextStyles`) và cấu hình Material 3 (`AppTheme`). Khi cần đổi màu hay cỡ chữ, chỉ sửa một nơi duy nhất.
- `utils/`: Nơi chứa các hàm tiện ích thuần túy (ví dụ bộ điều tiết Throttle, bộ đếm độ trễ, kiểm tra địa chỉ IP cục bộ) không phụ thuộc giao diện.
- `widgets/`: Chứa các thành phần giao diện cơ sở dùng chung (`CustomAppBar`, `BaseInfoCard`) nhằm đồng bộ nút bấm, vùng đệm và quy tắc chống tràn màn hình ở mọi trang.

### 1.2. Các tính năng nghiệp vụ (`lib/features/`)
Hệ thống chia làm 3 module chức năng độc lập để dễ bảo trì và viết Unit Test:
1. `subtitle_session/`: Quản lý luồng thu âm, nhận dạng giọng nói, dịch thuật song ngữ và màn hình điều khiển trung tâm (`HomeScreen`).
2. `mr_gateway/`: Quản lý máy chủ HTTPS và Secure WebSocket nhúng trong điện thoại để phát trang WebXR và đồng bộ chữ sang kính Meta Quest 3.
3. `history/`: Quản lý lưu trữ và truy vấn lịch sử các phiên dịch song ngữ bằng cơ sở dữ liệu cục bộ SQLite.

Mỗi tính năng bên trong lại tuân thủ nghiêm ngặt 3 tầng của Clean Architecture:
- `domain/`: Tầng nghiệp vụ thuần Dart (Entities, Repository Interfaces, UseCases). Tầng này **không được phép import Flutter hay thư viện bên ngoài**, giúp logic cốt lõi hoàn toàn độc lập.
- `data/`: Tầng triển khai kỹ thuật thực tế (Models chuyển đổi JSON/SQL, DataSources gọi micro/ML Kit/WebSocket, Repositories hiện thực hóa các Interface ở tầng `domain`).
- `presentation/`: Tầng giao diện (BLoC quản lý trạng thái, Pages là các màn hình, Widgets là các thẻ thành phần nhỏ đã tách).

---

## 2. Bộ câu hỏi phản biện trọng tâm từ Hội đồng và cách trả lời

### Câu hỏi 1: Tại sao em chọn kiến trúc Clean Architecture kết hợp BLoC thay vì viết gộp logic trong màn hình StatefulWidget?
**Trả lời cốt lõi:**
- Ứng dụng xử lý nhiều luồng bất đồng bộ chạy song song cùng lúc: thu âm liên tục, dịch thuật, phát máy chủ WebSocket và ghi lịch sử. Nếu đặt chung trong `StatefulWidget`, giao diện sẽ bị giật khung hình và rất khó tìm lỗi khi một thành phần gặp sự cố.
- Tách riêng 3 tầng (`domain`, `data`, `presentation`) giúp em dễ dàng thay thế công nghệ mà không ảnh hưởng giao diện. Ví dụ ở tầng dịch thuật, chỉ cần giữ nguyên Interface `TranslationRepository`, em có thể chuyển đổi qua lại giữa bộ dịch Offline (`google_mlkit_translation`) và bộ dịch Cloud (REST API) chỉ bằng một công tắc để làm thực nghiệm so sánh.
- Hơn nữa, tách logic ra khỏi giao diện giúp viết Unit Test tự động cho từng thành phần một cách dễ dàng, đảm bảo chất lượng phần mềm chuẩn QA.

### Câu hỏi 2: Tại sao em chọn chuẩn WebXR nhúng trực tiếp trong Flutter để hiển thị trên Meta Quest 3 thay vì làm một ứng dụng Unity 3D riêng?
**Trả lời cốt lõi:**
- **Phù hợp đúng bản chất bài toán hiển thị phụ đề:** Yêu cầu cốt lõi của đề tài là nhận dạng giọng nói, dịch thuật thời gian thực và hiển thị bảng phụ đề nhẹ nhàng trong môi trường thực tế hỗn hợp. Việc nhúng một trang WebXR gọn nhẹ (~150 dòng mã nguồn JavaScript dùng chế độ `immersive-ar`) giúp tận dụng thẳng tính năng camera xuyên thấu màu (Color Passthrough) của Meta Quest 3 thông qua trình duyệt mặc định, không cần gánh thêm một Engine làm game nặng hàng trăm megabyte.
- **Triển khai không cần cài đặt (Zero-Install Thin Client):** Người dùng đeo kính Meta Quest 3 chỉ cần mở trình duyệt có sẵn và truy cập địa chỉ IP của điện thoại, không phải bật chế độ nhà phát triển hay cài tệp APK bên ngoài.
- **Kiểm soát toàn diện từ một mã nguồn duy nhất:** Toàn bộ tài nguyên WebXR được đóng gói sẵn trong thư mục `assets/webxr/` của dự án Flutter, giúp việc đồng bộ cấu hình, cập nhật giao diện phụ đề và bảo trì hệ thống nằm tập trung tại một nơi.

### Câu hỏi 3: Tại sao em kết nối OnePlus Ace 3V với Meta Quest 3 qua Wi-Fi không dây thay vì dùng dây cáp xuất hình trực tiếp hoặc xử lý hoàn toàn trên kính?
**Trả lời cốt lõi:**
- **Về lý do phần cứng không dùng dây cáp xuất hình:** Cổng USB Type-C của điện thoại OnePlus Ace 3V chỉ trang bị chuẩn dữ liệu **USB 2.0**, không hỗ trợ chuẩn xuất tín hiệu hình ảnh **DisplayPort Alt Mode**. Do đó việc cắm dây xuất hình trực tiếp sang kính là bất khả thi về mặt vật lý.
- **Về lý do phân tách 2 thiết bị (Điện thoại xử lý, Kính hiển thị):** Kính Meta Quest 3 phải gánh tác vụ giải mã camera xuyên thấu độ phân giải cao và dựng khung hình không gian ở tần số 72Hz đến 90Hz nên rất nhạy cảm với nhiệt độ và dung lượng pin. Trong khi đó, OnePlus Ace 3V sở hữu chip Snapdragon 7+ Gen 3 mạnh mẽ, RAM lớn và pin dung lượng cao, rất lý tưởng để đảm nhận vai trò thu âm và chạy các mô hình AI nhận dạng giọng nói cùng dịch máy.
- **Về giải pháp tối ưu mạng:** Điện thoại bật trạm phát Wi-Fi cá nhân trực tiếp (Personal Hotspot) để kính kết nối vào, loại bỏ sự phụ thuộc vào mạng Wi-Fi công cộng và đảm bảo đường truyền chỉ gửi văn bản JSON siêu nhẹ với độ trễ cục bộ dưới 15ms.

### Câu hỏi 4: Em giải quyết bài toán giao diện bị tràn khung hình (Overflow) trên nhiều kích thước điện thoại và cài đặt cỡ chữ hệ thống khác nhau như thế nào?
**Trả lời cốt lõi:**
- **Quy tắc thiết kế giao diện linh hoạt:** Em không bao giờ gán chiều cao cố định (`height`) cho các thẻ chứa văn bản và không lồng `Expanded` vào khung có chiều cao cứng. Toàn bộ cột nội dung đều dùng `mainAxisSize: MainAxisSize.min` kết hợp `SingleChildScrollView` để tự động cuộn khi nội dung dài.
- **Đồng bộ chiều cao hai thẻ đặt cạnh nhau:** Khi đặt hai thẻ thiết bị `OnePlus Ace 3V` và `Meta Quest 3` trên cùng một hàng ngang (`DeviceStatusRow`), em bọc `Row` bằng `IntrinsicHeight` với `crossAxisAlignment: CrossAxisAlignment.stretch` và giới hạn số dòng tối đa (`maxLines`) kèm `TextOverflow.ellipsis` cho các nhãn ngắn. Cách này giúp hai thẻ luôn cao bằng nhau và không bị cắt chữ khi người dùng tăng cỡ chữ hệ thống.
- **Kiểm chứng bằng kiểm thử tự động (Automated QA Testing):** Em viết sẵn bài Widget Test mô phỏng màn hình siêu hẹp chiều rộng `320dp` kết hợp tỷ lệ phóng to phông chữ lên `1.6` lần trong tệp kiểm thử của `HomeScreen`. Chỉ khi bài kiểm thử này vượt qua mà không phát sinh ngoại lệ giao diện nào thì mã nguồn mới được chấp nhận.

---

## 3. Các câu hỏi phản biện chuyên sâu về Giai đoạn 1 (Trạm phát Gateway)

### Câu hỏi 5: Tại sao bắt buộc phải dùng chứng chỉ SSL tự ký (`HTTPS` / `WSS`) cho mạng cục bộ thay vì dùng `HTTP` / `WS` thông thường?
**Trả lời cốt lõi:**
- Theo chuẩn bảo mật của các trình duyệt hiện đại và đặc biệt là **Meta Quest Browser**, API thực tế hỗn hợp **WebXR (`navigator.xr.requestSession('immersive-ar')`)** chỉ được phép kích hoạt trong ngữ cảnh bảo mật (**Secure Context**).
- Nếu máy chủ nội bộ trên điện thoại chỉ mở `HTTP` thường tại địa chỉ IP cục bộ (ví dụ `http://192.168.43.1:8443`), trình duyệt trên kính sẽ chặn quyền truy cập WebXR và không thể bật chế độ camera xuyên thấu màu Passthrough.
- Ngoài ra, khi trang web đã nạp qua `HTTPS`, trình duyệt bắt buộc kết nối socket đi kèm phải dùng giao thức mã hóa **Secure WebSocket (`WSS`)** để tránh lỗi nội dung hỗn hợp (Mixed Content). Vì vậy, việc nhúng sẵn cặp chứng chỉ X.509 tự ký (`gateway_cert.pem` và `gateway_key.pem`) vào `SecurityContext` của `HttpServer.bindSecure` là yêu cầu bắt buộc về mặt kỹ thuật.

### Câu hỏi 6: Lớp `LocalIpResolver` tự động tìm đúng địa chỉ IP của Wi-Fi Hotspot bằng cách nào mà không cần xin quyền vị trí GPS hay quét mạng phức tạp?
**Trả lời cốt lõi:**
- Hệ điều hành Android thường gắn địa chỉ của điểm phát Wi-Fi cá nhân (Personal Hotspot) vào các giao diện mạng đặc trưng như `ap0`, `swlan`, `wlan1`, `softap`, `tether` hoặc cấp phát trong các dải tiền tố quen thuộc (`192.168.43.x`, `192.168.49.x`, `192.168.137.x`, `172.20.10.x`).
- Lớp `LocalIpResolver` sử dụng trực tiếp hàm `NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false)` của thư viện chuẩn `dart:io` để đọc danh sách card mạng cục bộ đang hoạt động trên điện thoại.
- Thuật toán duyệt theo hai tầng ưu tiên: ưu tiên chọn ứng viên khớp tên hoặc dải tiền tố Hotspot trước; nếu điện thoại đang dùng chung bộ định tuyến Wi-Fi thì lùi về chọn dải IP mạng LAN nội bộ hợp lệ theo chuẩn RFC 1918 (`192.168.x.x`, `10.x.x.x`, `172.16.x.x` đến `172.31.x.x`); cuối cùng mới trả về `127.0.0.1` nếu thiết bị chưa kết nối mạng. Cách làm này hoàn toàn thụ động, tức thời và không cần cấp quyền vị trí GPS (`ACCESS_FINE_LOCATION`).

### Câu hỏi 7: Tại sao chọn cơ chế đo độ trễ khứ hồi `Ping / Pong RTT` rồi chia đôi (`RTT / 2`) để ước lượng độ trễ một chiều thay vì lấy dấu thời gian trên kính trừ dấu thời gian trên điện thoại?
**Trả lời cốt lõi:**
- Điện thoại OnePlus Ace 3V và kính Meta Quest 3 chạy trên hai đồng hồ hệ thống hoàn toàn độc lập. Khi chạy ở chế độ mạng cục bộ không có Internet (qua Wi-Fi Hotspot) để đồng bộ chuẩn NTP, đồng hồ giữa hai thiết bị thường bị lệch nhau từ vài trăm mili-giây đến vài giây.
- Nếu lấy `thời gian nhận trên kính - thời gian gửi trên điện thoại`, kết quả độ trễ thu được sẽ bị sai lệch nặng, thậm chí ra số âm.
- Với cơ chế **Ping / Pong RTT**, điện thoại gửi gói `ping` chứa dấu thời gian gốc `sentAtEpochMs` của chính mình, kính chỉ việc phản hồi nguyên vẹn giá trị đó trong gói `pong`. Khi nhận lại `pong`, điện thoại tính hiệu số bằng cùng một đồng hồ hệ thống duy nhất (`now - sentAtEpochMs`) để ra thời gian khứ hồi chính xác **RTT**, từ đó lấy `(RTT / 2).round()` để ước lượng độ trễ truyền tải một chiều một cách khách quan và tin cậy.
