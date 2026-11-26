import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/pipeline_latency_breakdown.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/translation_accuracy_metrics.dart';

/// Thực thể tổng hợp kết quả đánh giá chất lượng và hiệu năng toàn hệ thống.
class BenchmarkReportSummary extends Equatable {
  /// Danh sách kết quả đo chi tiết từng câu của bộ dịch Offline ML Kit.
  final List<TranslationAccuracyMetrics> offlineMetrics;

  /// Danh sách kết quả đo chi tiết từng câu của bộ dịch Cloud REST API.
  final List<TranslationAccuracyMetrics> cloudMetrics;

  /// Độ trễ dịch trung bình của Offline ML Kit tính bằng mili-giây.
  final double offlineAvgLatencyMs;

  /// Độ trễ phân vị thứ 95 của Offline ML Kit tính bằng mili-giây.
  final double offlineP95LatencyMs;

  /// Độ trễ dịch trung bình của Cloud REST API tính bằng mili-giây.
  final double cloudAvgLatencyMs;

  /// Độ trễ phân vị thứ 95 của Cloud REST API tính bằng mili-giây.
  final double cloudP95LatencyMs;

  /// Điểm BLEU trung bình của Offline ML Kit.
  final double offlineAvgBleu;

  /// Điểm BLEU trung bình của Cloud REST API.
  final double cloudAvgBleu;

  /// Tỷ lệ WER trung bình của Offline ML Kit tính theo phần trăm.
  final double offlineAvgWer;

  /// Tỷ lệ WER trung bình của Cloud REST API tính theo phần trăm.
  final double cloudAvgWer;

  /// Phân rã độ trễ 5 chặng cho cấu hình Offline ML Kit.
  final PipelineLatencyBreakdown offlineBreakdown;

  /// Phân rã độ trễ 5 chặng cho cấu hình Cloud REST API.
  final PipelineLatencyBreakdown cloudBreakdown;

  /// Số bản ghi lịch sử SQLite sử dụng Offline ML Kit.
  final int historyOfflineCount;

  /// Số bản ghi lịch sử SQLite sử dụng Cloud REST API.
  final int historyCloudCount;

  /// Độ trễ truyền mạng một chiều đo thực tế qua Gateway tính bằng mili-giây.
  final int? measuredGatewayOneWayMs;

  /// Dấu thời gian tạo báo cáo tính theo mili-giây Unix.
  final int generatedAtMs;

  const BenchmarkReportSummary({
    required this.offlineMetrics,
    required this.cloudMetrics,
    required this.offlineAvgLatencyMs,
    required this.offlineP95LatencyMs,
    required this.cloudAvgLatencyMs,
    required this.cloudP95LatencyMs,
    required this.offlineAvgBleu,
    required this.cloudAvgBleu,
    required this.offlineAvgWer,
    required this.cloudAvgWer,
    required this.offlineBreakdown,
    required this.cloudBreakdown,
    required this.historyOfflineCount,
    required this.historyCloudCount,
    required this.measuredGatewayOneWayMs,
    required this.generatedAtMs,
  });

  /// Kiểm tra bộ dịch Offline ML Kit có ít nhất một mẫu thành công hay không.
  bool get hasOfflineSuccess =>
      offlineMetrics.any((TranslationAccuracyMetrics item) => item.isSuccess);

  /// Kiểm tra phiên đánh giá có chạy đối chứng Cloud REST API hay không.
  bool get hasCloudEvaluated => cloudMetrics.isNotEmpty;

  /// Kiểm tra bộ dịch Cloud REST API có ít nhất một mẫu thành công hay không.
  bool get hasCloudSuccess =>
      cloudMetrics.any((TranslationAccuracyMetrics item) => item.isSuccess);

  @override
  List<Object?> get props => <Object?>[
    offlineMetrics,
    cloudMetrics,
    offlineAvgLatencyMs,
    offlineP95LatencyMs,
    cloudAvgLatencyMs,
    cloudP95LatencyMs,
    offlineAvgBleu,
    cloudAvgBleu,
    offlineAvgWer,
    cloudAvgWer,
    offlineBreakdown,
    cloudBreakdown,
    historyOfflineCount,
    historyCloudCount,
    measuredGatewayOneWayMs,
    generatedAtMs,
  ];
}