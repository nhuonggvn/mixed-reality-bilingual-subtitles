/// Lớp chứa các hằng số cấu hình dùng chung trong toàn bộ ứng dụng.
class AppConstants {
  const AppConstants._();

  /// Tên hiển thị chính thức của ứng dụng trên điện thoại.
  static const String appName = 'MR Phụ Đề Song Ngữ';

  /// Tên mô hình thiết bị đóng vai trò xử lý trung tâm.
  static const String processingDeviceName = 'OnePlus Ace 3V';

  /// Tên thiết bị kính thực tế hỗn hợp dùng để hiển thị phụ đề.
  static const String displayDeviceName = 'Meta Quest 3';

  /// Cổng mạng mặc định cho máy chủ HTTPS và WebSocket nội bộ.
  static const int defaultGatewayPort = 8443;

  /// Chu kỳ điều tiết gọi bộ dịch tính bằng mili-giây để tránh nghẽn luồng.
  static const int translationThrottleMs = 150;

  /// Ngôn ngữ nguồn mặc định khi khởi tạo phiên hội thoại.
  static const String defaultSourceLanguage = 'Tiếng Anh';

  /// Ngôn ngữ đích mặc định khi khởi tạo phiên hội thoại.
  static const String defaultTargetLanguage = 'Tiếng Việt';

  /// Đường dẫn thư mục chứa tài nguyên WebXR nhúng sẵn.
  static const String webXrAssetDirectory = 'assets/webxr/';

  /// Đường dẫn thư mục chứa chứng chỉ bảo mật nội bộ cho HTTPS.
  static const String certificateAssetDirectory = 'assets/certs/';

  /// Đường dẫn tệp chứng chỉ X.509 tự ký dùng cho máy chủ HTTPS.
  static const String certFilePath = 'assets/certs/gateway_cert.pem';

  /// Đường dẫn tệp khóa riêng tư RSA dùng cho máy chủ HTTPS.
  static const String privateKeyFilePath = 'assets/certs/gateway_key.pem';

  /// Đường dẫn tệp trang HTML kiểm tra kết nối WebSocket và WebXR.
  static const String gatewayTestHtmlPath = 'assets/webxr/gateway_test.html';

  /// Đường dẫn tệp mã nguồn JavaScript điều khiển trang kiểm tra kết nối.
  static const String gatewayTestJsPath = 'assets/webxr/gateway_test.js';

  /// Chu kỳ kiểm tra nhịp tim kết nối giữa điện thoại và kính tính bằng giây.
  static const int gatewayHeartbeatSeconds = 3;
}
