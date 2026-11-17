import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';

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

  /// Thông báo phản hồi gần nhất cho thao tác của người dùng.
  final String? actionFeedback;

  const GatewayState({
    required this.operationState,
    required this.gatewayStatus,
    required this.sentSubtitleCount,
    this.actionFeedback,
  });

  /// Trạng thái khởi tạo mặc định khi chưa bật trạm phát.
  const GatewayState.initial()
      : operationState = GatewayOperationState.idle,
        gatewayStatus = const GatewayStatus.initial(),
        sentSubtitleCount = 0,
        actionFeedback = null;

  /// Tạo bản sao trạng thái với các trường được cập nhật chọn lọc.
  GatewayState copyWith({
    GatewayOperationState? operationState,
    GatewayStatus? gatewayStatus,
    int? sentSubtitleCount,
    String? actionFeedback,
    bool clearFeedback = false,
  }) {
    return GatewayState(
      operationState: operationState ?? this.operationState,
      gatewayStatus: gatewayStatus ?? this.gatewayStatus,
      sentSubtitleCount: sentSubtitleCount ?? this.sentSubtitleCount,
      actionFeedback:
          clearFeedback ? null : (actionFeedback ?? this.actionFeedback),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        operationState,
        gatewayStatus,
        sentSubtitleCount,
        actionFeedback,
      ];
}
