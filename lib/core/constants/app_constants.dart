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

  /// Đường dẫn tệp giao diện WebXR Passthrough và 3D Preview chính thức.
  static const String webXrIndexHtmlPath = 'assets/webxr/index.html';

  /// Đường dẫn tệp điều khiển vị trí và chế độ neo bảng phụ đề 3D.
  static const String webXrPoseJsPath = 'assets/webxr/mr_pose_controller.js';

  /// Đường dẫn tệp bộ dựng WebGL và WebXR Passthrough nội bộ.
  static const String webXrRendererJsPath =
      'assets/webxr/mr_spatial_renderer.js';

  /// Đường dẫn tệp điều phối ứng dụng WebXR và kết nối WebSocket.
  static const String webXrAppJsPath = 'assets/webxr/mr_webxr_app.js';

  /// Hệ số bám mượt LERP mặc định cho bảng phụ đề trong không gian 3D.
  static const double defaultLerpFactor = 0.08; // chỉnh hệ số LERP mặc định

  /// Khoảng cách mặc định từ mắt người đeo tới bảng phụ đề tính bằng mét.
  static const double defaultSubtitleDistanceM = 1.35; // chỉnh khoảng cách phụ đề

  /// Chu kỳ kiểm tra nhịp tim kết nối giữa điện thoại và kính tính bằng giây.
  static const int gatewayHeartbeatSeconds = 3;

  /// Độ trễ trước khi tự động nối lại phiên thu âm liên tục (mili-giây).
  static const int speechReconnectDelayMs = 280; // chỉnh độ trễ nối phiên thu âm

  /// Thời gian chờ tối đa khi truy vấn danh sách ngôn ngữ nhận dạng trên thiết bị.
  static const int speechLocaleLookupTimeoutMs = 800; // chỉnh thời gian chờ tối đa khi truy vấn danh sách locale

  /// Thời lượng tối đa cho mỗi chu kỳ nghe giọng nói tính bằng giây.
  static const int maxSpeechListenSeconds = 30; // chỉnh thời lượng mỗi phiên nghe

  /// Ngưỡng im lặng để hệ thống nhận dạng chốt câu tính bằng giây.
  static const int speechPauseForSeconds = 3; // chỉnh ngưỡng nghỉ chốt câu

  /// Số lỗi nhận dạng giọng nói liên tiếp tối đa trước khi dừng tự động nối phiên.
  static const int maxConsecutiveSpeechErrors = 5;

  /// Tỷ lệ phóng chữ mặc định cho bảng phụ đề 3D trên kính.
  static const double defaultFontScale = 1.0; // chỉnh tỷ lệ cỡ chữ mặc định

  /// Tỷ lệ phóng chữ nhỏ nhất cho phép trên bảng phụ đề 3D.
  static const double minFontScale = 0.75; // chỉnh tỷ lệ cỡ chữ nhỏ nhất

  /// Tỷ lệ phóng chữ lớn nhất cho phép trên bảng phụ đề 3D.
  static const double maxFontScale = 1.45; // chỉnh tỷ lệ cỡ chữ lớn nhất

  /// Độ lệch mặc định theo trục dọc so với tầm mắt tính bằng mét.
  static const double defaultVerticalOffsetM = -0.14; // chỉnh độ cao lệch trục dọc mặc định

  /// Độ lệch thấp nhất theo trục dọc tính bằng mét.
  static const double minVerticalOffsetM = -0.40; // chỉnh độ cao lệch trục dọc thấp nhất

  /// Độ lệch cao nhất theo trục dọc tính bằng mét.
  static const double maxVerticalOffsetM = 0.20; // chỉnh độ cao lệch trục dọc cao nhất

  /// Hệ số bám mượt LERP nhỏ nhất cho phép điều chỉnh trên giao diện.
  static const double minLerpFactor = 0.03; // chỉnh hệ số LERP nhỏ nhất

  /// Hệ số bám mượt LERP lớn nhất cho phép điều chỉnh trên giao diện.
  static const double maxLerpFactor = 0.25; // chỉnh hệ số LERP lớn nhất

  /// Tên tệp cơ sở dữ liệu SQLite lưu lịch sử hội thoại song ngữ.
  static const String historyDatabaseName = 'mr_subtitle_history.db';

  /// Tên bảng lưu trữ các bản ghi phụ đề trong SQLite.
  static const String historyTableName = 'subtitle_history';

  /// Tên miền máy chủ dịch thuật Cloud REST API dùng để đối chứng độ trễ.
  static const String cloudTranslateHost = 'translate.googleapis.com';

  /// Đường dẫn endpoint của dịch vụ dịch thuật Cloud REST API.
  static const String cloudTranslatePath = '/translate_a/single';

  /// Thời gian chờ tối đa cho mỗi yêu cầu gọi Cloud REST API tính bằng giây.
  static const int cloudRequestTimeoutSeconds = 6;
}
