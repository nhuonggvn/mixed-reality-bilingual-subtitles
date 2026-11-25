import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';

/// Trường hợp sử dụng xuất báo cáo lịch sử hội thoại và độ trễ dịch.
class ExportHistoryRecordsUseCase {
  /// Kho lưu trữ lịch sử phụ đề.
  final HistoryRepository repository;

  const ExportHistoryRecordsUseCase(this.repository);

  /// Tạo báo cáo dạng văn bản từ các bản ghi khớp từ khóa tìm kiếm.
  Future<String> call({String query = ''}) =>
      repository.exportRecordsAsReport(query: query);
}
