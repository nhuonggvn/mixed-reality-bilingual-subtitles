import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

/// Trường hợp sử dụng dịch nhanh một đoạn lời nói sang ngôn ngữ đích.
class TranslateLiveChunkUseCase {
  /// Kho lưu trữ điều phối phiên thu âm và dịch thuật.
  final SubtitleSessionRepository repository;

  const TranslateLiveChunkUseCase(this.repository);

  /// Thực thi dịch đoạn văn bản nguồn và trả về cặp kết quả cùng độ trễ.
  Future<(String translatedText, int latencyMs)> call({
    required String sourceText,
    required LanguageDirection direction,
    TranslationEngineMode engineMode = TranslationEngineMode.offlineMlKit,
  }) => repository.translateText(
    sourceText: sourceText,
    direction: direction,
    engineMode: engineMode,
  );
}

