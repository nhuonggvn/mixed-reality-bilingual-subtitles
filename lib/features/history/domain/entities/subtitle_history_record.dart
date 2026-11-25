import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Thực thể đại diện cho một bản ghi lịch sử phụ đề song ngữ đã chốt.
class SubtitleHistoryRecord extends Equatable {
  /// Khóa chính tự tăng trong cơ sở dữ liệu SQLite cục bộ.
  final int? id;

  /// Nội dung câu gốc nhận dạng từ giọng nói.
  final String sourceText;

  /// Nội dung câu đã được dịch sang ngôn ngữ đích.
  final String translatedText;

  /// Hướng dịch song ngữ của câu phụ đề.
  final LanguageDirection direction;

  /// Chế độ bộ dịch đã xử lý bản ghi này.
  final TranslationEngineMode engineMode;

  /// Thời gian xử lý dịch tính bằng mili-giây.
  final int translationLatencyMs;

  /// Dấu thời gian tạo bản ghi tính theo mili-giây Unix.
  final int createdAtMs;

  const SubtitleHistoryRecord({
    this.id,
    required this.sourceText,
    required this.translatedText,
    required this.direction,
    this.engineMode = TranslationEngineMode.offlineMlKit,
    required this.translationLatencyMs,
    required this.createdAtMs,
  });

  /// Tạo bản sao bản ghi với các trường cần cập nhật.
  SubtitleHistoryRecord copyWith({
    int? id,
    String? sourceText,
    String? translatedText,
    LanguageDirection? direction,
    TranslationEngineMode? engineMode,
    int? translationLatencyMs,
    int? createdAtMs,
  }) {
    return SubtitleHistoryRecord(
      id: id ?? this.id,
      sourceText: sourceText ?? this.sourceText,
      translatedText: translatedText ?? this.translatedText,
      direction: direction ?? this.direction,
      engineMode: engineMode ?? this.engineMode,
      translationLatencyMs: translationLatencyMs ?? this.translationLatencyMs,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    sourceText,
    translatedText,
    direction,
    engineMode,
    translationLatencyMs,
    createdAtMs,
  ];
}
