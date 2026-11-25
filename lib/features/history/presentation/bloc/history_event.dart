import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';

/// Lớp cơ sở cho toàn bộ sự kiện quản lý lịch sử phụ đề song ngữ.
abstract class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Sự kiện yêu cầu tải danh sách lịch sử hội thoại từ bộ nhớ SQLite.
class HistoryLoadRequested extends HistoryEvent {
  /// Từ khóa lọc danh sách tùy chọn khi tải dữ liệu.
  final String query;

  const HistoryLoadRequested({this.query = ''});

  @override
  List<Object?> get props => <Object?>[query];
}

/// Sự kiện thay đổi từ khóa tìm kiếm trong màn hình lịch sử hội thoại.
class HistorySearchQueryChanged extends HistoryEvent {
  /// Từ khóa tìm kiếm người dùng vừa nhập.
  final String query;

  const HistorySearchQueryChanged(this.query);

  @override
  List<Object?> get props => <Object?>[query];
}

/// Sự kiện yêu cầu xóa một bản ghi lịch sử theo mã định danh.
class HistoryRecordDeleteRequested extends HistoryEvent {
  /// Mã khóa chính của bản ghi cần xóa.
  final int id;

  const HistoryRecordDeleteRequested(this.id);

  @override
  List<Object?> get props => <Object?>[id];
}

/// Sự kiện yêu cầu xóa toàn bộ dữ liệu lịch sử hội thoại đã lưu.
class HistoryClearAllRequested extends HistoryEvent {
  const HistoryClearAllRequested();
}

/// Sự kiện yêu cầu xuất báo cáo tổng hợp độ trễ và nội dung hội thoại.
class HistoryExportRequested extends HistoryEvent {
  const HistoryExportRequested();
}

/// Sự kiện nội bộ cập nhật danh sách bản ghi mới từ luồng theo dõi.
class HistoryRecordsStreamUpdated extends HistoryEvent {
  /// Danh sách bản ghi mới nhất phát ra từ kho lưu trữ.
  final List<SubtitleHistoryRecord> records;

  const HistoryRecordsStreamUpdated(this.records);

  @override
  List<Object?> get props => <Object?>[records];
}
