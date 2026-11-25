import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';

/// Giao diện trừu tượng quản lý lưu trữ và truy vấn lịch sử hội thoại song ngữ.
abstract class HistoryRepository {
  /// Theo dõi luồng danh sách bản ghi lịch sử mỗi khi có thay đổi.
  Stream<List<SubtitleHistoryRecord>> watchRecords();

  /// Lưu một bản ghi phụ đề mới xuống bộ nhớ cục bộ và trả về bản ghi đã gắn id.
  Future<SubtitleHistoryRecord> saveRecord(SubtitleHistoryRecord record);

  /// Lấy danh sách bản ghi lịch sử, có hỗ trợ lọc theo từ khóa tìm kiếm.
  Future<List<SubtitleHistoryRecord>> getRecords({String query = ''});

  /// Xóa một bản ghi lịch sử theo mã định danh.
  Future<void> deleteRecord(int id);

  /// Xóa toàn bộ các bản ghi lịch sử hiện có trong cơ sở dữ liệu.
  Future<void> clearAllRecords();

  /// Xuất báo cáo tổng hợp độ trễ và nội dung các bản ghi dưới dạng văn bản.
  Future<String> exportRecordsAsReport({String query = ''});

  /// Giải phóng tài nguyên luồng và đóng kết nối cơ sở dữ liệu.
  Future<void> dispose();
}
