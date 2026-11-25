import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';

/// Trường hợp sử dụng xóa một bản ghi phụ đề theo mã định danh.
class DeleteHistoryRecordUseCase {
  /// Kho lưu trữ lịch sử phụ đề.
  final HistoryRepository repository;

  const DeleteHistoryRecordUseCase(this.repository);

  /// Xóa bản ghi có mã định danh tương ứng.
  Future<void> call(int id) => repository.deleteRecord(id);
}
