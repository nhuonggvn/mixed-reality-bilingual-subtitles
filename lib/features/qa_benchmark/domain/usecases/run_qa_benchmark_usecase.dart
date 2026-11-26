import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/repositories/qa_benchmark_repository.dart';

/// UseCase điều phối chạy bộ kiểm thử QA và xuất báo cáo Markdown.
class RunQaBenchmarkUseCase {
  final QaBenchmarkRepository repository;

  const RunQaBenchmarkUseCase(this.repository);

  /// Chạy kiểm thử đối chứng toàn bộ tập câu chuẩn với tùy chọn Cloud.
  Future<BenchmarkReportSummary> call({
    required bool includeCloud,
    int? measuredGatewayOneWayMs,
    List<SubtitleHistoryRecord>? historyRecords,
  }) {
    return repository.runComparisonBenchmark(
      includeCloud: includeCloud,
      measuredGatewayOneWayMs: measuredGatewayOneWayMs,
      historyRecords: historyRecords,
    );
  }

  /// Xuất báo cáo kết quả kiểm thử sang chuỗi Markdown Tiếng Việt.
  String exportMarkdownReport(BenchmarkReportSummary summary) {
    return repository.exportMarkdownReport(summary);
  }
}