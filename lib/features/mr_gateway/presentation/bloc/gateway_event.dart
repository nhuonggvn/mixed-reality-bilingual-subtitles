import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';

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

/// Sự kiện chuyển đổi chế độ neo bảng phụ đề trong không gian 3D.
class GatewayAnchorModeChanged extends GatewayEvent {
  /// Chế độ neo không gian mới cần áp dụng lên kính.
  final SpatialAnchorMode mode;

  const GatewayAnchorModeChanged(this.mode);

  @override
  List<Object?> get props => <Object?>[mode];
}

/// Sự kiện yêu cầu đặt lại vị trí bảng phụ đề về ngay trước tầm nhìn kính.
class GatewayRecenterRequested extends GatewayEvent {
  const GatewayRecenterRequested();
}

/// Sự kiện điều chỉnh thông số hiển thị không gian 3D từ xa trên điện thoại.
class GatewaySpatialTuningChanged extends GatewayEvent {
  /// Tỷ lệ phóng chữ bảng phụ đề 3D mới cần áp dụng.
  final double? fontScale;

  /// Độ lệch theo trục dọc so với tầm mắt tính bằng mét.
  final double? verticalOffsetMeters;

  /// Hệ số bám mượt LERP mới cho chế độ bám hướng nhìn.
  final double? lerpFactor;

  const GatewaySpatialTuningChanged({
    this.fontScale,
    this.verticalOffsetMeters,
    this.lerpFactor,
  });

  @override
  List<Object?> get props => <Object?>[
        fontScale,
        verticalOffsetMeters,
        lerpFactor,
      ];
}

/// Sự kiện yêu cầu khôi phục cỡ chữ, độ cao và độ mượt 3D về mặc định.
class GatewaySpatialTuningResetRequested extends GatewayEvent {
  const GatewaySpatialTuningResetRequested();
}
