import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Thực thể biểu diễn một cặp phụ đề song ngữ đã dịch hoàn chỉnh.
class BilingualSubtitle extends Equatable {
  /// Số thứ tự tăng dần của gói phụ đề trong phiên.
  final int sequenceId;

  /// Văn bản gốc nhận dạng từ giọng nói.
  final String sourceText;

  /// Văn bản đã dịch sang ngôn ngữ đích.
  final String translatedText;

  /// Trạng thái câu đã chốt cuối hoặc đang cập nhật tạm thời.
  final bool isFinal;

  /// Hướng dịch của câu phụ đề hiện tại.
  final LanguageDirection direction;

  /// Chế độ bộ dịch đã tạo ra bản dịch hiện tại.
  final TranslationEngineMode engineMode;

  /// Thời gian xử lý dịch tính bằng mili-giây.
  final int translationLatencyMs;

  /// Dấu thời gian cập nhật gần nhất tính bằng mili-giây.
  final int updatedAtMs;

  const BilingualSubtitle({
    required this.sequenceId,
    required this.sourceText,
    required this.translatedText,
    required this.isFinal,
    required this.direction,
    this.engineMode = TranslationEngineMode.offlineMlKit,
    required this.translationLatencyMs,
    required this.updatedAtMs,
  });

  @override
  List<Object?> get props => <Object?>[
    sequenceId,
    sourceText,
    translatedText,
    isFinal,
    direction,
    engineMode,
    translationLatencyMs,
    updatedAtMs,
  ];
}

