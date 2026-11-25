import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

/// Trường hợp sử dụng dừng phiên thu âm phụ đề trực tiếp.
class StopSubtitleSessionUseCase {
  /// Kho lưu trữ điều phối phiên thu âm và dịch thuật.
  final SubtitleSessionRepository repository;

  const StopSubtitleSessionUseCase(this.repository);

  /// Dừng phiên nhận dạng giọng nói đang hoạt động.
  Future<void> call() => repository.stopListening();
}

