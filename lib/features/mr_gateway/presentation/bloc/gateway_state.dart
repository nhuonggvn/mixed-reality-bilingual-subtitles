import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';

/// Các trạng thái vận hành của khối điều khiển trạm phát Gateway.
enum GatewayOperationState { idle, starting, running, stopping, failure }

/// Trạng thái giao diện tổng hợp của tính năng trạm phát Gateway.
class GatewayState extends Equatable {
  /// Trạng thái tiến trình điều khiển hiện tại.
  final GatewayOperationState operationState;

  /// Thông tin mạng và kết nối thực tế của trạm phát.
  final GatewayStatus gatewayStatus;

  /// Tổng số câu phụ đề thử nghiệm đã gửi sang kính.
  final int sentSubtitleCount;

  /// Chế độ neo bảng phụ đề trong không gian 3D đang kích hoạt.
  final SpatialAnchorMode anchorMode;

  /// Tỷ lệ phóng chữ của bảng phụ đề 3D đang cấu hình.
  final double fontScale;

  /// Độ lệch theo trục dọc so với tầm mắt tính bằng mét.
  final double verticalOffsetMeters;

  /// Hệ số nội suy LERP điều khiển độ mượt bám hướng nhìn.
  final double lerpFactor;

  /// Thông báo phản hồi gần nhất cho thao tác của người dùng.
  final String? actionFeedback;

  const GatewayState({
    required this.operationState,
    required this.gatewayStatus,
    required this.sentSubtitleCount,
    this.anchorMode = SpatialAnchorMode.smoothLerp,
    this.fontScale = AppConstants.defaultFontScale,
    this.verticalOffsetMeters = AppConstants.defaultVerticalOffsetM,
    this.lerpFactor = AppConstants.defaultLerpFactor,
    this.actionFeedback,
  });

  /// Trạng thái khởi tạo mặc định khi chưa bật trạm phát.
  const GatewayState.initial()
      : operationState = GatewayOperationState.idle,
        gatewayStatus = const GatewayStatus.initial(),
        sentSubtitleCount = 0,
        anchorMode = SpatialAnchorMode.smoothLerp,
        fontScale = AppConstants.defaultFontScale,
        verticalOffsetMeters = AppConstants.defaultVerticalOffsetM,
        lerpFactor = AppConstants.defaultLerpFactor,
        actionFeedback = null;

  /// Tạo bản sao trạng thái với các trường được cập nhật chọn lọc.
  GatewayState copyWith({
    GatewayOperationState? operationState,
    GatewayStatus? gatewayStatus,
    int? sentSubtitleCount,
    SpatialAnchorMode? anchorMode,
    double? fontScale,
    double? verticalOffsetMeters,
    double? lerpFactor,
    String? actionFeedback,
    bool clearFeedback = false,
  }) {
    return GatewayState(
      operationState: operationState ?? this.operationState,
      gatewayStatus: gatewayStatus ?? this.gatewayStatus,
      sentSubtitleCount: sentSubtitleCount ?? this.sentSubtitleCount,
      anchorMode: anchorMode ?? this.anchorMode,
      fontScale: fontScale ?? this.fontScale,
      verticalOffsetMeters: verticalOffsetMeters ?? this.verticalOffsetMeters,
      lerpFactor: lerpFactor ?? this.lerpFactor,
      actionFeedback:
          clearFeedback ? null : (actionFeedback ?? this.actionFeedback),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        operationState,
        gatewayStatus,
        sentSubtitleCount,
        anchorMode,
        fontScale,
        verticalOffsetMeters,
        lerpFactor,
        actionFeedback,
      ];
}
