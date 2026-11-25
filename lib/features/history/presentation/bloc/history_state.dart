import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Các trạng thái tải và hiển thị của khối quản lý lịch sử hội thoại.
enum HistoryViewStatus { initial, loading, loaded, failure }

/// Trạng thái tổng hợp cho tính năng lịch sử phụ đề và đối chứng độ trễ.
class HistoryState extends Equatable {
  /// Trạng thái tiến trình xử lý dữ liệu lịch sử hiện tại.
  final HistoryViewStatus status;

  /// Danh sách bản ghi lịch sử hiển thị theo từ khóa lọc hiện hành.
  final List<SubtitleHistoryRecord> records;

  /// Từ khóa tìm kiếm đang áp dụng trên danh sách.
  final String searchQuery;

  /// Nội dung báo cáo văn bản vừa xuất để sao chép vào bảng tạm.
  final String? exportedReport;

  /// Thông báo phản hồi ngắn gọn sau thao tác người dùng.
  final String? feedbackMessage;

  /// Thông báo lỗi chi tiết khi thao tác SQLite thất bại.
  final String? errorMessage;

  const HistoryState({
    required this.status,
    required this.records,
    this.searchQuery = '',
    this.exportedReport,
    this.feedbackMessage,
    this.errorMessage,
  });

  /// Trạng thái khởi tạo mặc định trước khi tải dữ liệu SQLite.
  const HistoryState.initial()
      : status = HistoryViewStatus.initial,
        records = const <SubtitleHistoryRecord>[],
        searchQuery = '',
        exportedReport = null,
        feedbackMessage = null,
        errorMessage = null;

  /// Tổng số bản ghi đã dịch bằng bộ dịch Offline ML Kit.
  int get offlineCount => _countByMode(TranslationEngineMode.offlineMlKit);

  /// Tổng số bản ghi đã dịch bằng bộ dịch Cloud REST API.
  int get cloudCount => _countByMode(TranslationEngineMode.cloudRestApi);

  /// Độ trễ trung bình của các câu dịch Offline ML Kit tính bằng ms.
  double? get offlineAverageLatencyMs =>
      _averageLatency(TranslationEngineMode.offlineMlKit);

  /// Độ trễ trung bình của các câu dịch Cloud REST API tính bằng ms.
  double? get cloudAverageLatencyMs =>
      _averageLatency(TranslationEngineMode.cloudRestApi);

  /// Tạo bản sao trạng thái mới với các trường cập nhật chọn lọc.
  HistoryState copyWith({
    HistoryViewStatus? status,
    List<SubtitleHistoryRecord>? records,
    String? searchQuery,
    String? exportedReport,
    String? feedbackMessage,
    String? errorMessage,
    bool clearExportedReport = false,
    bool clearFeedback = false,
    bool clearError = false,
  }) {
    return HistoryState(
      status: status ?? this.status,
      records: records ?? this.records,
      searchQuery: searchQuery ?? this.searchQuery,
      exportedReport: clearExportedReport
          ? null
          : (exportedReport ?? this.exportedReport),
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        records,
        searchQuery,
        exportedReport,
        feedbackMessage,
        errorMessage,
      ];

  int _countByMode(TranslationEngineMode mode) {
    return records
        .where((SubtitleHistoryRecord item) => item.engineMode == mode)
        .length;
  }

  double? _averageLatency(TranslationEngineMode mode) {
    final List<SubtitleHistoryRecord> matched = records
        .where((SubtitleHistoryRecord item) => item.engineMode == mode)
        .toList();
    if (matched.isEmpty) {
      return null;
    }
    final int total = matched.fold<int>(
      0,
      (int sum, SubtitleHistoryRecord item) => sum + item.translationLatencyMs,
    );
    return total / matched.length;
  }
}
