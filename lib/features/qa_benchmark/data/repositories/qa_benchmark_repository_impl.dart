import 'dart:math';

import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/datasources/golden_dataset_source.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_sample_pair.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/pipeline_latency_breakdown.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/translation_accuracy_metrics.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/repositories/qa_benchmark_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/evaluate_bleu_wer_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

typedef _EngineAggregateStats = ({
  double avgLatencyMs,
  double p95LatencyMs,
  double avgBleu,
  double avgWer,
});

/// Triển khai kho lưu trữ đánh giá định lượng BLEU, WER và độ trễ 5 chặng.
class QaBenchmarkRepositoryImpl implements QaBenchmarkRepository {
  static const int _defaultSttCaptureMs = 75;
  static const int _defaultThrottleWindowMs = 150;
  static const int _defaultGatewayOneWayMs = 10;
  static const int _defaultWebxrRenderMs = 20;

  final SubtitleSessionRepository subtitleSessionRepository;
  final GoldenDatasetSource _goldenDatasetSource;
  final EvaluateBleuWerUseCase _evaluateBleuWerUseCase;

  QaBenchmarkRepositoryImpl({
    required this.subtitleSessionRepository,
    GoldenDatasetSource? goldenDatasetSource,
    EvaluateBleuWerUseCase? evaluateBleuWerUseCase,
  }) : _goldenDatasetSource =
           goldenDatasetSource ?? const GoldenDatasetSource(),
       _evaluateBleuWerUseCase =
           evaluateBleuWerUseCase ?? const EvaluateBleuWerUseCase();

  @override
  List<BenchmarkSamplePair> getGoldenDataset() =>
      _goldenDatasetSource.getSamples();

  @override
  Future<BenchmarkReportSummary> runComparisonBenchmark({
    required bool includeCloud,
    int? measuredGatewayOneWayMs,
    List<SubtitleHistoryRecord>? historyRecords,
  }) async {
    await _ensureOfflineModelsReady();
    final List<BenchmarkSamplePair> dataset = getGoldenDataset();
    final List<TranslationAccuracyMetrics> offlineMetrics =
        await _evaluateEngineMode(dataset, TranslationEngineMode.offlineMlKit);
    final List<TranslationAccuracyMetrics> cloudMetrics = includeCloud
        ? await _evaluateEngineMode(dataset, TranslationEngineMode.cloudRestApi)
        : const <TranslationAccuracyMetrics>[];
    return _assembleReportSummary(
      offlineMetrics: offlineMetrics,
      cloudMetrics: cloudMetrics,
      measuredGatewayOneWayMs: measuredGatewayOneWayMs,
      historyRecords: historyRecords,
    );
  }

  /// Đảm bảo mô hình ngoại tuyến được kiểm tra trước khi chạy đối chứng.
  Future<void> _ensureOfflineModelsReady() async {
    try {
      await subtitleSessionRepository.prepareOfflineModels();
    } on Object {
      // Bỏ qua nếu kiểm tra mô hình lỗi, từng mẫu sẽ tự ghi nhận trạng thái.
    }
  }

  /// Tổng hợp toàn bộ số liệu thống kê và bảng phân rã vào thực thể báo cáo.
  BenchmarkReportSummary _assembleReportSummary({
    required List<TranslationAccuracyMetrics> offlineMetrics,
    required List<TranslationAccuracyMetrics> cloudMetrics,
    required int? measuredGatewayOneWayMs,
    required List<SubtitleHistoryRecord>? historyRecords,
  }) {
    final _EngineAggregateStats offStats = _computeStats(offlineMetrics);
    final _EngineAggregateStats cldStats = _computeStats(cloudMetrics);
    final int gatewayMs = measuredGatewayOneWayMs ?? _defaultGatewayOneWayMs;
    const TranslationEngineMode offMode = TranslationEngineMode.offlineMlKit;
    const TranslationEngineMode cldMode = TranslationEngineMode.cloudRestApi;
    return _buildSummaryEntity(
      offlineMetrics: offlineMetrics,
      cloudMetrics: cloudMetrics,
      offStats: offStats,
      cldStats: cldStats,
      offlineBreakdown: _buildBreakdown(offMode, offStats.avgLatencyMs, gatewayMs),
      cloudBreakdown: _buildBreakdown(cldMode, cldStats.avgLatencyMs, gatewayMs),
      historyOfflineCount: _countHistoryByMode(historyRecords, offMode),
      historyCloudCount: _countHistoryByMode(historyRecords, cldMode),
      measuredGatewayOneWayMs: measuredGatewayOneWayMs,
    );
  }

  /// Tạo thực thể báo cáo tổng hợp từ thống kê và phân rã đã tính sẵn.
  BenchmarkReportSummary _buildSummaryEntity({
    required List<TranslationAccuracyMetrics> offlineMetrics,
    required List<TranslationAccuracyMetrics> cloudMetrics,
    required _EngineAggregateStats offStats,
    required _EngineAggregateStats cldStats,
    required PipelineLatencyBreakdown offlineBreakdown,
    required PipelineLatencyBreakdown cloudBreakdown,
    required int historyOfflineCount,
    required int historyCloudCount,
    required int? measuredGatewayOneWayMs,
  }) {
    return BenchmarkReportSummary(
      offlineMetrics: offlineMetrics,
      cloudMetrics: cloudMetrics,
      offlineAvgLatencyMs: offStats.avgLatencyMs,
      offlineP95LatencyMs: offStats.p95LatencyMs,
      cloudAvgLatencyMs: cldStats.avgLatencyMs,
      cloudP95LatencyMs: cldStats.p95LatencyMs,
      offlineAvgBleu: offStats.avgBleu,
      cloudAvgBleu: cldStats.avgBleu,
      offlineAvgWer: offStats.avgWer,
      cloudAvgWer: cldStats.avgWer,
      offlineBreakdown: offlineBreakdown,
      cloudBreakdown: cloudBreakdown,
      historyOfflineCount: historyOfflineCount,
      historyCloudCount: historyCloudCount,
      measuredGatewayOneWayMs: measuredGatewayOneWayMs,
      generatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  String exportMarkdownReport(BenchmarkReportSummary summary) {
    final StringBuffer buffer = StringBuffer();
    final DateTime generatedAt = DateTime.fromMillisecondsSinceEpoch(
      summary.generatedAtMs,
    );
    buffer.writeln('# BÁO CÁO ĐÁNH GIÁ ĐỊNH LƯỢNG HỆ THỐNG PHỤ ĐỀ SONG NGỮ');
    buffer.writeln();
    buffer.writeln('Thời gian tạo: ${generatedAt.toIso8601String()}');
    buffer.writeln();
    _appendBreakdownTable(buffer, summary);
    _appendComparisonTable(buffer, summary);
    _appendHistorySummary(buffer, summary);
    return buffer.toString();
  }

  /// Chạy lần lượt toàn bộ tập mẫu chuẩn trên một chế độ bộ dịch chỉ định.
  Future<List<TranslationAccuracyMetrics>> _evaluateEngineMode(
    List<BenchmarkSamplePair> dataset,
    TranslationEngineMode engineMode,
  ) async {
    final List<TranslationAccuracyMetrics> results =
        <TranslationAccuracyMetrics>[];
    for (final BenchmarkSamplePair sample in dataset) {
      final TranslationAccuracyMetrics item = await _evaluateSingleSample(
        sample,
        engineMode,
      );
      results.add(item);
    }
    return results;
  }

  /// Dịch và chấm điểm BLEU/WER cho một mẫu câu, tự bắt lỗi để không sập luồng.
  Future<TranslationAccuracyMetrics> _evaluateSingleSample(
    BenchmarkSamplePair sample,
    TranslationEngineMode engineMode,
  ) async {
    try {
      final (String hypothesisText, int latencyMs) =
          await subtitleSessionRepository.translateText(
            sourceText: sample.sourceText,
            direction: sample.direction,
            engineMode: engineMode,
          );
      if (hypothesisText.trim().isEmpty) {
        return _buildFailedMetric(
          sample: sample,
          engineMode: engineMode,
          errorMessage: 'Kết quả dịch trả về rỗng',
        );
      }
      return _buildSuccessMetric(
        sample: sample,
        engineMode: engineMode,
        hypothesisText: hypothesisText,
        latencyMs: max(0, latencyMs),
      );
    } catch (error) {
      return _buildFailedMetric(
        sample: sample,
        engineMode: engineMode,
        errorMessage: error.toString(),
      );
    }
  }

  /// Tạo kết quả đo lường thành công kèm điểm BLEU và WER của mẫu câu.
  TranslationAccuracyMetrics _buildSuccessMetric({
    required BenchmarkSamplePair sample,
    required TranslationEngineMode engineMode,
    required String hypothesisText,
    required int latencyMs,
  }) {
    final double bleu = _evaluateBleuWerUseCase.computeBleuScore(
      sample.referenceTranslation,
      hypothesisText,
    );
    final double wer = _evaluateBleuWerUseCase.computeWerPercent(
      sample.referenceTranslation,
      hypothesisText,
    );
    return TranslationAccuracyMetrics(
      sampleId: sample.id,
      sourceText: sample.sourceText,
      referenceText: sample.referenceTranslation,
      hypothesisText: hypothesisText,
      engineMode: engineMode,
      bleuScore: bleu,
      werPercent: wer,
      latencyMs: latencyMs,
    );
  }

  /// Tạo kết quả đo lường cho mẫu câu thất bại với WER mặc định 100 phần trăm.
  TranslationAccuracyMetrics _buildFailedMetric({
    required BenchmarkSamplePair sample,
    required TranslationEngineMode engineMode,
    required String errorMessage,
  }) {
    return TranslationAccuracyMetrics(
      sampleId: sample.id,
      sourceText: sample.sourceText,
      referenceText: sample.referenceTranslation,
      hypothesisText: '',
      engineMode: engineMode,
      bleuScore: 0.0,
      werPercent: 100.0,
      latencyMs: 0,
      errorMessage: errorMessage,
    );
  }

  /// Tính trung bình độ trễ, P95, BLEU và WER chỉ trên các mẫu thành công.
  _EngineAggregateStats _computeStats(
    List<TranslationAccuracyMetrics> metrics,
  ) {
    final List<TranslationAccuracyMetrics> succeeded = metrics
        .where((TranslationAccuracyMetrics item) => item.isSuccess)
        .toList();
    if (succeeded.isEmpty) {
      return (
        avgLatencyMs: 0.0,
        p95LatencyMs: 0.0,
        avgBleu: 0.0,
        avgWer: metrics.isEmpty ? 0.0 : 100.0,
      );
    }
    return _aggregateSucceededStats(succeeded);
  }

  /// Cộng dồn và chia trung bình các chỉ số trên danh sách mẫu đã thành công.
  _EngineAggregateStats _aggregateSucceededStats(
    List<TranslationAccuracyMetrics> succeeded,
  ) {
    final int count = succeeded.length;
    final List<int> latencies = succeeded
        .map((TranslationAccuracyMetrics item) => item.latencyMs)
        .toList();
    final int totalLatency = latencies.fold<int>(0, (int a, int b) => a + b);
    final double totalBleu = succeeded.fold<double>(
      0.0,
      (double sum, TranslationAccuracyMetrics item) => sum + item.bleuScore,
    );
    final double totalWer = succeeded.fold<double>(
      0.0,
      (double sum, TranslationAccuracyMetrics item) => sum + item.werPercent,
    );
    return (
      avgLatencyMs: totalLatency / count,
      p95LatencyMs: _computeP95(latencies),
      avgBleu: totalBleu / count,
      avgWer: totalWer / count,
    );
  }

  /// Tính giá trị phân vị thứ 95 từ danh sách độ trễ đầu vào.
  double _computeP95(List<int> latencies) {
    if (latencies.isEmpty) {
      return 0.0;
    }
    final List<int> sorted = List<int>.from(latencies)..sort();
    final int index = ((0.95 * sorted.length).ceil() - 1).clamp(
      0,
      sorted.length - 1,
    );
    return sorted[index].toDouble();
  }

  /// Tạo cấu trúc phân rã 5 chặng độ trễ cho một chế độ bộ dịch.
  PipelineLatencyBreakdown _buildBreakdown(
    TranslationEngineMode engineMode,
    double avgLatencyMs,
    int gatewayOneWayMs,
  ) {
    return PipelineLatencyBreakdown(
      sttCaptureMs: _defaultSttCaptureMs,
      throttleWindowMs: _defaultThrottleWindowMs,
      translationInferenceMs: max(0, avgLatencyMs.round()),
      networkOneWayMs: max(0, gatewayOneWayMs),
      webxrRenderMs: _defaultWebxrRenderMs,
      engineMode: engineMode,
    );
  }

  /// Đếm số bản ghi lịch sử SQLite theo chế độ bộ dịch tương ứng.
  int _countHistoryByMode(
    List<SubtitleHistoryRecord>? records,
    TranslationEngineMode mode,
  ) {
    if (records == null) {
      return 0;
    }
    return records
        .where((SubtitleHistoryRecord item) => item.engineMode == mode)
        .length;
  }

  /// Ghi bảng phân rã độ trễ 5 chặng End-to-End vào báo cáo Markdown.
  void _appendBreakdownTable(
    StringBuffer buffer,
    BenchmarkReportSummary summary,
  ) {
    buffer.writeln('## 1. Phân rã độ trễ Pipeline 5 chặng (ms)');
    buffer.writeln();
    buffer.writeln('| Chặng xử lý | Offline ML Kit | Cloud REST API |');
    buffer.writeln('| --- | ---: | ---: |');
    _appendBreakdownRows(buffer, summary);
    buffer.writeln();
  }

  /// Ghi từng dòng thông số của 5 chặng và tổng ngân sách vào bảng Markdown.
  void _appendBreakdownRows(
    StringBuffer buffer,
    BenchmarkReportSummary summary,
  ) {
    final PipelineLatencyBreakdown off = summary.offlineBreakdown;
    final PipelineLatencyBreakdown cld = summary.cloudBreakdown;
    buffer.writeln(_formatStageRow('Thu âm STT', off.sttCaptureMs, cld.sttCaptureMs, summary));
    buffer.writeln(_formatStageRow('Cửa sổ Throttle', off.throttleWindowMs, cld.throttleWindowMs, summary));
    buffer.writeln(_formatStageRow('Suy luận dịch', off.translationInferenceMs, cld.translationInferenceMs, summary));
    buffer.writeln(_formatStageRow('Truyền mạng Gateway 1 chiều', off.networkOneWayMs, cld.networkOneWayMs, summary));
    buffer.writeln(_formatStageRow('Kết xuất WebXR', off.webxrRenderMs, cld.webxrRenderMs, summary));
    buffer.writeln(_formatTotalBreakdownRow(summary));
    buffer.writeln(_formatBudgetBreakdownRow(summary));
  }

  /// Định dạng một dòng chặng độ trễ cho bảng phân rã Markdown.
  String _formatStageRow(
    String stageName,
    int offlineMs,
    int cloudMs,
    BenchmarkReportSummary summary,
  ) {
    final String offCell = summary.hasOfflineSuccess ? '$offlineMs' : '-';
    final String cldCell = !summary.hasCloudEvaluated
        ? 'Chưa bật'
        : (summary.hasCloudSuccess ? '$cloudMs' : '-');
    return '| $stageName | $offCell | $cldCell |';
  }

  /// Định dạng dòng tổng độ trễ End-to-End cho bảng phân rã Markdown.
  String _formatTotalBreakdownRow(BenchmarkReportSummary summary) {
    final String offCell = summary.hasOfflineSuccess
        ? '**${summary.offlineBreakdown.totalEndToEndMs}**'
        : '**Thất bại (0/${summary.offlineMetrics.length})**';
    final String cldCell = !summary.hasCloudEvaluated
        ? 'Chưa bật'
        : (summary.hasCloudSuccess
              ? '**${summary.cloudBreakdown.totalEndToEndMs}**'
              : '**Thất bại (0/${summary.cloudMetrics.length})**');
    return '| **Tổng End-to-End** | $offCell | $cldCell |';
  }

  /// Định dạng dòng đánh giá đạt ngưỡng 500 ms cho bảng phân rã Markdown.
  String _formatBudgetBreakdownRow(BenchmarkReportSummary summary) {
    final String offCell = summary.hasOfflineSuccess
        ? _budgetLabel(summary.offlineBreakdown)
        : 'Thất bại';
    final String cldCell = !summary.hasCloudEvaluated
        ? 'Chưa bật'
        : (summary.hasCloudSuccess
              ? _budgetLabel(summary.cloudBreakdown)
              : 'Thất bại');
    return '| Ngân sách <= 500 ms | $offCell | $cldCell |';
  }

  /// Trả về nhãn trạng thái ngân sách độ trễ cho bảng Markdown.
  String _budgetLabel(PipelineLatencyBreakdown breakdown) =>
      breakdown.isWithinBudget ? 'Đạt' : 'Vượt ngưỡng';

  /// Ghi bảng đối chứng chất lượng dịch Offline ML Kit và Cloud REST API.
  void _appendComparisonTable(
    StringBuffer buffer,
    BenchmarkReportSummary summary,
  ) {
    buffer.writeln('## 2. Đối chứng Offline ML Kit vs Cloud REST API');
    buffer.writeln();
    buffer.writeln(
      '| Bộ dịch | Mẫu đạt | Latency Avg (ms) | Latency P95 (ms) | '
      'BLEU (0-100) | WER (%) |',
    );
    buffer.writeln('| --- | :---: | ---: | ---: | ---: | ---: |');
    buffer.writeln(_buildOfflineComparisonRow(summary));
    buffer.writeln(_buildCloudComparisonRow(summary));
    buffer.writeln();
  }

  /// Tạo chuỗi hàng bảng đối chứng cho chế độ Offline ML Kit.
  String _buildOfflineComparisonRow(BenchmarkReportSummary summary) {
    return _formatComparisonRow(
      label: TranslationEngineMode.offlineMlKit.displayLabel,
      metrics: summary.offlineMetrics,
      avgLatencyMs: summary.offlineAvgLatencyMs,
      p95LatencyMs: summary.offlineP95LatencyMs,
      avgBleu: summary.offlineAvgBleu,
      avgWer: summary.offlineAvgWer,
    );
  }

  /// Tạo chuỗi hàng bảng đối chứng cho chế độ Cloud REST API.
  String _buildCloudComparisonRow(BenchmarkReportSummary summary) {
    if (!summary.hasCloudEvaluated) {
      return '| ${TranslationEngineMode.cloudRestApi.displayLabel} | '
          'Chưa bật | - | - | - | - |';
    }
    return _formatComparisonRow(
      label: TranslationEngineMode.cloudRestApi.displayLabel,
      metrics: summary.cloudMetrics,
      avgLatencyMs: summary.cloudAvgLatencyMs,
      p95LatencyMs: summary.cloudP95LatencyMs,
      avgBleu: summary.cloudAvgBleu,
      avgWer: summary.cloudAvgWer,
    );
  }

  /// Định dạng một hàng trong bảng đối chứng bộ dịch Markdown.
  String _formatComparisonRow({
    required String label,
    required List<TranslationAccuracyMetrics> metrics,
    required double avgLatencyMs,
    required double p95LatencyMs,
    required double avgBleu,
    required double avgWer,
  }) {
    final int successCount = metrics
        .where((TranslationAccuracyMetrics item) => item.isSuccess)
        .length;
    final String avgLatText = successCount == 0
        ? '-'
        : avgLatencyMs.toStringAsFixed(1);
    final String p95LatText = successCount == 0
        ? '-'
        : p95LatencyMs.toStringAsFixed(1);
    return '| $label | $successCount/${metrics.length} | '
        '$avgLatText | $p95LatText | '
        '${avgBleu.toStringAsFixed(2)} | '
        '${avgWer.toStringAsFixed(2)} |';
  }

  /// Ghi thống kê bản ghi lịch sử SQLite và thông số Gateway đo thực tế.
  void _appendHistorySummary(
    StringBuffer buffer,
    BenchmarkReportSummary summary,
  ) {
    final String gatewayNote = summary.measuredGatewayOneWayMs != null
        ? '${summary.measuredGatewayOneWayMs} ms (đo thực tế)'
        : '$_defaultGatewayOneWayMs ms (giá trị mặc định)';
    buffer.writeln('## 3. Thống kê lịch sử SQLite và Gateway');
    buffer.writeln();
    buffer.writeln(
      '- Bản ghi lịch sử Offline ML Kit: ${summary.historyOfflineCount}',
    );
    buffer.writeln(
      '- Bản ghi lịch sử Cloud REST API: ${summary.historyCloudCount}',
    );
    buffer.writeln('- Độ trễ Gateway một chiều: $gatewayNote');
  }
}