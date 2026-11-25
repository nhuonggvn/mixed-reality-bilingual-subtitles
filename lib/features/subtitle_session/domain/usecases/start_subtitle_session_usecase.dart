import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

/// Trường hợp sử dụng bắt đầu phiên thu âm phụ đề trực tiếp.
class StartSubtitleSessionUseCase {
  /// Kho lưu trữ điều phối phiên thu âm và dịch thuật.
  final SubtitleSessionRepository repository;

  const StartSubtitleSessionUseCase(this.repository);

  /// Khởi động luồng nhận dạng giọng nói theo hướng dịch chỉ định.
  Future<void> call({required LanguageDirection direction}) =>
      repository.startListening(direction: direction);
}

