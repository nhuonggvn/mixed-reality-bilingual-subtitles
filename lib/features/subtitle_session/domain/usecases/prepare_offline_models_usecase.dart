import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

/// Trường hợp sử dụng chuẩn bị các gói dịch ngoại tuyến trước khi nghe.
class PrepareOfflineModelsUseCase {
  /// Kho lưu trữ điều phối phiên thu âm và dịch thuật.
  final SubtitleSessionRepository repository;

  const PrepareOfflineModelsUseCase(this.repository);

  /// Thực thi kiểm tra và tải các mô hình dịch cần thiết.
  Future<bool> call() => repository.prepareOfflineModels();
}

