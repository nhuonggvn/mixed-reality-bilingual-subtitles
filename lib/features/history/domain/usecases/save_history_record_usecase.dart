import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';

/// Trường hợp sử dụng lưu một bản ghi phụ đề song ngữ vào lịch sử.
class SaveHistoryRecordUseCase {
  /// Kho lưu trữ lịch sử phụ đề.
  final HistoryRepository repository;

  const SaveHistoryRecordUseCase(this.repository);

  /// Lưu bản ghi và trả về bản ghi đã có mã định danh từ bộ nhớ cục bộ.
  Future<SubtitleHistoryRecord> call(SubtitleHistoryRecord record) =>
      repository.saveRecord(record);
}
