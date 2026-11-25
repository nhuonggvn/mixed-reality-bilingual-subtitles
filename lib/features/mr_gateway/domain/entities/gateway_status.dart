import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';

/// Thực thể biểu diễn trạng thái hoạt động hiện tại của trạm phát Gateway.
class GatewayStatus extends Equatable {
  /// Cho biết máy chủ HTTPS và WebSocket có đang chạy hay không.
  final bool isRunning;

  /// Địa chỉ IP nội bộ của thiết bị phát dùng để hiển thị mã kết nối.
  final String hostIp;

  /// Danh sách tất cả các địa chỉ IP hợp lệ đang mở trên thiết bị phát.
  final List<String> candidateIps;

  /// Cổng mạng đang lắng nghe kết nối từ kính thực tế hỗn hợp.
  final int port;

  /// Số lượng thiết bị kính đang kết nối WebSocket đồng thời.
  final int connectedClients;

  /// Độ trễ khứ hồi gần nhất tính bằng mili-giây.
  final int? lastRttMs;

  /// Thông báo lỗi gần nhất nếu trạm phát gặp sự cố.
  final String? errorMessage;

  const GatewayStatus({
    required this.isRunning,
    required this.hostIp,
    this.candidateIps = const <String>[],
    required this.port,
    required this.connectedClients,
    this.lastRttMs,
    this.errorMessage,
  });

  /// Trạng thái khởi tạo mặc định khi trạm phát chưa được bật.
  const GatewayStatus.initial()
      : isRunning = false,
        hostIp = '127.0.0.1',
        candidateIps = const <String>[],
        port = AppConstants.defaultGatewayPort,
        connectedClients = 0,
        lastRttMs = null,
        errorMessage = null;

  /// Đường dẫn HTTPS để kính truy cập giao diện WebXR.
  String get httpsUrl => 'https://$hostIp:$port';

  /// Danh sách toàn bộ đường dẫn HTTPS dự phòng theo từng card mạng khả dụng.
  List<String> get allHttpsUrls => candidateIps.isEmpty
      ? <String>[httpsUrl]
      : candidateIps
          .map((String ip) => 'https://$ip:$port')
          .toList(growable: false);

  /// Đường dẫn Secure WebSocket để kính nhận luồng phụ đề.
  String get wssUrl => 'wss://$hostIp:$port/ws';

  /// Ước lượng độ trễ một chiều tính bằng mili-giây từ chỉ số RTT.
  int? get oneWayLatencyMs =>
      lastRttMs == null ? null : (lastRttMs! / 2).round();

  /// Tạo bản sao trạng thái với các thuộc tính được cập nhật chọn lọc.
  GatewayStatus copyWith({
    bool? isRunning,
    String? hostIp,
    List<String>? candidateIps,
    int? port,
    int? connectedClients,
    int? lastRttMs,
    bool clearLastRtt = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return GatewayStatus(
      isRunning: isRunning ?? this.isRunning,
      hostIp: hostIp ?? this.hostIp,
      candidateIps: candidateIps ?? this.candidateIps,
      port: port ?? this.port,
      connectedClients: connectedClients ?? this.connectedClients,
      lastRttMs: clearLastRtt ? null : (lastRttMs ?? this.lastRttMs),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isRunning,
        hostIp,
        candidateIps,
        port,
        connectedClients,
        lastRttMs,
        errorMessage,
      ];
}

