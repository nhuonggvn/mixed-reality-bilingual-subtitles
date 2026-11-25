import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';

/// Trường hợp sử dụng xóa toàn bộ bản ghi lịch sử phụ đề.
class ClearHistoryRecordsUseCase {
  /// Kho lưu trữ lịch sử phụ đề.
  final HistoryRepository repository;

  const ClearHistoryRecordsUseCase(this.repository);

  /// Xóa sạch toàn bộ bản ghi đang lưu trong kho lịch sử.
  Future<void> call() => repository.clearAllRecords();
}
