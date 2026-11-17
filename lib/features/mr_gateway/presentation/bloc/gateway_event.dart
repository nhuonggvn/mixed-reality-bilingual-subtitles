import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';

/// Lớp cơ sở cho toàn bộ sự kiện điều khiển trạm phát Gateway.
abstract class GatewayEvent extends Equatable {
  const GatewayEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Sự kiện yêu cầu khởi động máy chủ HTTPS và Secure WebSocket.
class GatewayStartRequested extends GatewayEvent {
  /// Cổng mạng dùng để lắng nghe kết nối từ kính thực tế hỗn hợp.
  final int port;

  const GatewayStartRequested({
    this.port = AppConstants.defaultGatewayPort,
  });

  @override
  List<Object?> get props => <Object?>[port];
}

/// Sự kiện yêu cầu tắt trạm phát Gateway và đóng các kết nối kính.
class GatewayStopRequested extends GatewayEvent {
  const GatewayStopRequested();
}

/// Sự kiện yêu cầu đo độ trễ khứ hồi Ping RTT tới kính đang kết nối.
class GatewayPingRequested extends GatewayEvent {
  const GatewayPingRequested();
}

/// Sự kiện gửi một câu phụ đề song ngữ mẫu sang kính để kiểm tra đường truyền.
class GatewayDemoSubtitleSent extends GatewayEvent {
  const GatewayDemoSubtitleSent();
}

/// Sự kiện nội bộ đồng bộ trạng thái mới phát ra từ luồng kho lưu trữ.
class GatewayStatusChanged extends GatewayEvent {
  /// Trạng thái mới nhất của máy chủ Gateway.
  final GatewayStatus status;

  const GatewayStatusChanged(this.status);

  @override
  List<Object?> get props => <Object?>[status];
}
