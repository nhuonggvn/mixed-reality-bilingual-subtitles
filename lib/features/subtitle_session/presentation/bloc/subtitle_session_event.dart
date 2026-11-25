import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';

/// Lớp cơ sở cho toàn bộ sự kiện điều khiển phiên thu âm và dịch phụ đề.
abstract class SubtitleSessionEvent extends Equatable {
  const SubtitleSessionEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Sự kiện yêu cầu kiểm tra và tải các gói mô hình dịch ngoại tuyến.
class SubtitleModelsCheckRequested extends SubtitleSessionEvent {
  const SubtitleModelsCheckRequested();
}

/// Sự kiện yêu cầu bắt đầu phiên thu âm và dịch phụ đề trực tiếp.
class SubtitleSessionStartRequested extends SubtitleSessionEvent {
  const SubtitleSessionStartRequested();
}

/// Sự kiện yêu cầu dừng phiên thu âm hiện tại.
class SubtitleSessionStopRequested extends SubtitleSessionEvent {
  const SubtitleSessionStopRequested();
}

/// Sự kiện yêu cầu đảo chiều hướng dịch song ngữ Anh - Việt hoặc Việt - Anh.
class SubtitleDirectionToggled extends SubtitleSessionEvent {
  const SubtitleDirectionToggled();
}

/// Sự kiện chuyển đổi giữa bộ dịch Offline ML Kit và Cloud REST API.
class SubtitleEngineModeToggled extends SubtitleSessionEvent {
  const SubtitleEngineModeToggled();
}

/// Sự kiện nhận một đoạn lời nói thô từ nguồn thu âm thời gian thực.
class SubtitleSpeechChunkReceived extends SubtitleSessionEvent {
  /// Đoạn lời nói nhận dạng được kèm trạng thái tạm thời hoặc chốt câu.
  final SpeechChunk chunk;

  const SubtitleSpeechChunkReceived(this.chunk);

  @override
  List<Object?> get props => <Object?>[chunk];
}

/// Sự kiện yêu cầu dịch đoạn văn bản đã đi qua bộ điều tiết Throttle.
class SubtitleThrottledTranslateRequested extends SubtitleSessionEvent {
  /// Nội dung văn bản nguồn cần dịch.
  final String text;

  /// Đánh dấu đoạn văn bản là câu hoàn chỉnh hay bản tạm thời.
  final bool isFinal;

  const SubtitleThrottledTranslateRequested({
    required this.text,
    required this.isFinal,
  });

  @override
  List<Object?> get props => <Object?>[text, isFinal];
}

/// Sự kiện đồng bộ trạng thái phiên thu âm mới nhận từ kho lưu trữ.
class SubtitleStatusChanged extends SubtitleSessionEvent {
  /// Trạng thái mới nhất của phiên thu âm và dịch ngoại tuyến.
  final SubtitleSessionStatus status;

  const SubtitleStatusChanged(this.status);

  @override
  List<Object?> get props => <Object?>[status];
}
