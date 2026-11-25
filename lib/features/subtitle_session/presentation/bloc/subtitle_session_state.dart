import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/bilingual_subtitle.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';

/// Trạng thái tổng thể của phiên nhận dạng giọng nói và dịch song ngữ trên UI.
class SubtitleSessionState extends Equatable {
  /// Trạng thái vận hành hiện tại của phiên thu âm và bộ dịch Offline.
  final SubtitleSessionStatus sessionStatus;

  /// Cặp phụ đề song ngữ mới nhất đã dịch thành công.
  final BilingualSubtitle? currentSubtitle;

  /// Tổng số gói phụ đề đã phát sang kính Meta Quest 3 trong phiên.
  final int sentToGlassCount;

  /// Thông báo phản hồi ngắn gọn hiển thị cho người dùng.
  final String? feedbackMessage;

  const SubtitleSessionState({
    required this.sessionStatus,
    this.currentSubtitle,
    this.sentToGlassCount = 0,
    this.feedbackMessage,
  });

  /// Khởi tạo trạng thái mặc định ban đầu khi chưa bật phiên thu âm.
  const SubtitleSessionState.initial()
    : sessionStatus = const SubtitleSessionStatus.initial(),
      currentSubtitle = null,
      sentToGlassCount = 0,
      feedbackMessage = null;

  /// Tạo bản sao trạng thái mới với các thuộc tính cần cập nhật.
  SubtitleSessionState copyWith({
    SubtitleSessionStatus? sessionStatus,
    BilingualSubtitle? currentSubtitle,
    int? sentToGlassCount,
    String? feedbackMessage,
    bool clearFeedback = false,
  }) {
    return SubtitleSessionState(
      sessionStatus: sessionStatus ?? this.sessionStatus,
      currentSubtitle: currentSubtitle ?? this.currentSubtitle,
      sentToGlassCount: sentToGlassCount ?? this.sentToGlassCount,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    sessionStatus,
    currentSubtitle,
    sentToGlassCount,
    feedbackMessage,
  ];
}
