import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_sample_pair.dart';

/// Giao diện kho lưu trữ điều phối kiểm thử định lượng BLEU, WER và độ trễ.
abstract class QaBenchmarkRepository {
  /// Lấy danh sách bộ câu mẫu song ngữ chuẩn phục vụ kiểm thử.
  List<BenchmarkSamplePair> getGoldenDataset();

  /// Chạy phiên đánh giá đối chứng giữa Offline ML Kit và Cloud REST API.
  Future<BenchmarkReportSummary> runComparisonBenchmark({
    required bool includeCloud,
    int? measuredGatewayOneWayMs,
    List<SubtitleHistoryRecord>? historyRecords,
  });

  /// Xuất báo cáo tổng hợp định dạng Markdown bằng Tiếng Việt.
  String exportMarkdownReport(BenchmarkReportSummary summary);
}