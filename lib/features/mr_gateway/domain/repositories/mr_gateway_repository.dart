import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';

/// Hợp đồng tầng Domain quản lý trạm phát HTTPS và Secure WebSocket.
abstract class MrGatewayRepository {
  /// Luồng theo dõi sự thay đổi trạng thái của trạm phát theo thời gian thực.
  Stream<GatewayStatus> watchStatus();

  /// Trạng thái hiện tại mới nhất của trạm phát.
  GatewayStatus get currentStatus;

  /// Khởi động máy chủ bảo mật tại cổng chỉ định.
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  });

  /// Dừng máy chủ và ngắt toàn bộ kết nối kính đang mở.
  Future<void> stopServer();

  /// Phát gói phụ đề song ngữ tới tất cả kính đang kết nối.
  Future<void> broadcastSubtitle(SubtitlePacket packet);

  /// Phát cấu hình hiển thị không gian 3D tới tất cả kính đang kết nối.
  Future<void> broadcastDisplayConfig(SpatialDisplayConfig config);

  /// Đo độ trễ khứ hồi RTT bằng cách gửi gói ping và chờ phản hồi pong.
  Future<int?> measurePingRtt();

  /// Giải phóng toàn bộ tài nguyên của trạm phát khi đóng ứng dụng.
  Future<void> dispose();
}

