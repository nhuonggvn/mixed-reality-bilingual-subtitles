import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';

/// Trạng thái tổng hợp của màn hình thực nghiệm và đối chứng QA.
class QaBenchmarkState extends Equatable {
  /// Cho biết phiên đánh giá 12 câu chuẩn có đang chạy hay không.
  final bool isRunning;

  /// Cho biết có bật chế độ đối chứng song song với Cloud REST API hay không.
  final bool includeCloud;

  /// Kết quả tổng hợp sau khi chạy xong phiên đánh giá gần nhất.
  final BenchmarkReportSummary? summary;

  /// Chuỗi báo cáo Markdown vừa được xuất để sao chép vào bảng tạm.
  final String? exportedMarkdown;

  /// Thông báo lỗi phát sinh trong quá trình chạy đánh giá hoặc xuất báo cáo.
  final String? errorMessage;

  /// Tập hợp các mốc kiểm thử độ bền 30 phút đã được đánh dấu hoàn thành.
  final Set<int> completedEnduranceMarks;

  /// Bộ đếm giúp BlocListener nhận biết sự kiện sao chép Markdown lặp lại.
  final int exportNonce;

  /// Bộ đếm giúp BlocListener nhận biết thông báo lỗi lặp lại.
  final int errorNonce;

  const QaBenchmarkState({
    this.isRunning = false,
    this.includeCloud = true,
    this.summary,
    this.exportedMarkdown,
    this.errorMessage,
    this.completedEnduranceMarks = const <int>{},
    this.exportNonce = 0,
    this.errorNonce = 0,
  });

  /// Trạng thái khởi tạo mặc định khi mở màn hình thực nghiệm QA.
  const QaBenchmarkState.initial()
    : isRunning = false,
      includeCloud = true,
      summary = null,
      exportedMarkdown = null,
      errorMessage = null,
      completedEnduranceMarks = const <int>{},
      exportNonce = 0,
      errorNonce = 0;

  /// Tạo bản sao trạng thái mới với các thuộc tính cập nhật chọn lọc.
  QaBenchmarkState copyWith({
    bool? isRunning,
    bool? includeCloud,
    BenchmarkReportSummary? summary,
    String? exportedMarkdown,
    String? errorMessage,
    Set<int>? completedEnduranceMarks,
    int? exportNonce,
    int? errorNonce,
    bool clearSummary = false,
    bool clearExportedMarkdown = false,
    bool clearError = false,
  }) {
    return QaBenchmarkState(
      isRunning: isRunning ?? this.isRunning,
      includeCloud: includeCloud ?? this.includeCloud,
      summary: clearSummary ? null : (summary ?? this.summary),
      exportedMarkdown: clearExportedMarkdown
          ? null
          : (exportedMarkdown ?? this.exportedMarkdown),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      completedEnduranceMarks:
          completedEnduranceMarks ?? this.completedEnduranceMarks,
      exportNonce: exportNonce ?? this.exportNonce,
      errorNonce: errorNonce ?? this.errorNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    isRunning,
    includeCloud,
    summary,
    exportedMarkdown,
    errorMessage,
    completedEnduranceMarks,
    exportNonce,
    errorNonce,
  ];
}