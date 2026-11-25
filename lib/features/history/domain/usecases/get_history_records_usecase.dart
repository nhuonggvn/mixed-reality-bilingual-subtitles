import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';

/// Trường hợp sử dụng truy vấn danh sách bản ghi lịch sử phụ đề.
class GetHistoryRecordsUseCase {
  /// Kho lưu trữ lịch sử phụ đề.
  final HistoryRepository repository;

  const GetHistoryRecordsUseCase(this.repository);

  /// Lấy danh sách bản ghi lịch sử theo từ khóa tìm kiếm tùy chọn.
  Future<List<SubtitleHistoryRecord>> call({String query = ''}) =>
      repository.getRecords(query: query);
}
