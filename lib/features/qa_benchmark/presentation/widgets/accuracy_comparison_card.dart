import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/translation_accuracy_metrics.dart';

/// Thẻ đối chứng hai cột giữa Offline ML Kit và Cloud REST API.
class AccuracyComparisonCard extends StatelessWidget {
  /// Kết quả tổng hợp sau khi chạy phiên đánh giá định lượng QA.
  final BenchmarkReportSummary summary;

  const AccuracyComparisonCard({
    super.key,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 12), // chỉnh khoảng cách dưới tiêu đề đối chứng
          _buildTwoColumnComparison(),
          const SizedBox(height: 10), // chỉnh khoảng cách trên dòng thống kê SQLite
          _buildHistoryFooter(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.compare_arrows_rounded, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề
        Expanded(
          child: Text(
            'Đối chứng Offline và Cloud',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildTwoColumnComparison() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: _buildOfflineColumn()),
          const SizedBox(width: 10), // chỉnh khoảng cách ngang giữa cột Offline và cột Cloud
          Expanded(child: _buildCloudColumn()),
        ],
      ),
    );
  }

  Widget _buildOfflineColumn() {
    return _EngineComparisonColumn(
      title: 'Offline ML Kit',
      accentColor: AppColors.secondary,
      metrics: summary.offlineMetrics,
      avgLatencyMs: summary.offlineAvgLatencyMs,
      p95LatencyMs: summary.offlineP95LatencyMs,
      avgBleu: summary.offlineAvgBleu,
      avgWer: summary.offlineAvgWer,
    );
  }

  Widget _buildCloudColumn() {
    if (!summary.hasCloudEvaluated) {
      return const _CloudDisabledColumn();
    }
    return _EngineComparisonColumn(
      title: 'Cloud REST API',
      accentColor: AppColors.primary,
      metrics: summary.cloudMetrics,
      avgLatencyMs: summary.cloudAvgLatencyMs,
      p95LatencyMs: summary.cloudP95LatencyMs,
      avgBleu: summary.cloudAvgBleu,
      avgWer: summary.cloudAvgWer,
    );
  }

  Widget _buildHistoryFooter() {
    return Text(
      'Lịch sử SQLite: Offline ${summary.historyOfflineCount} mẫu, Cloud ${summary.historyCloudCount} mẫu',
      style: AppTextStyles.cardLabel,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Cột hiển thị các chỉ số Latency, BLEU, WER và số mẫu đạt cho một bộ dịch.
class _EngineComparisonColumn extends StatelessWidget {
  final String title;
  final Color accentColor;
  final List<TranslationAccuracyMetrics> metrics;
  final double avgLatencyMs;
  final double p95LatencyMs;
  final double avgBleu;
  final double avgWer;

  const _EngineComparisonColumn({
    required this.title,
    required this.accentColor,
    required this.metrics,
    required this.avgLatencyMs,
    required this.p95LatencyMs,
    required this.avgBleu,
    required this.avgWer,
  });

  @override
  Widget build(BuildContext context) {
    final int successCount = metrics
        .where((TranslationAccuracyMetrics item) => item.isSuccess)
        .length;
    return Container(
      padding: const EdgeInsets.all(10), // chỉnh vùng đệm bên trong cột đối chứng
      decoration: _buildCardDecoration(),
      child: _buildMetricsColumn(successCount),
    );
  }

  BoxDecoration _buildCardDecoration() {
    return BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc cột đối chứng
      border: Border.all(color: accentColor.withValues(alpha: 0.45)),
    );
  }

  Widget _buildMetricsColumn(int successCount) {
    final ({String avgLat, String p95Lat, String bleu, String wer}) formatted =
        _formatMetricsDisplay(successCount);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: AppTextStyles.cardValue.copyWith(color: accentColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dưới tên bộ dịch trong cột
        _MetricItem(label: 'Mẫu đạt', value: '$successCount/${metrics.length}'),
        _MetricItem(label: 'Latency Avg', value: formatted.avgLat),
        _MetricItem(label: 'Latency P95', value: formatted.p95Lat),
        _MetricItem(label: 'BLEU', value: formatted.bleu),
        _MetricItem(label: 'WER', value: formatted.wer),
      ],
    );
  }

  ({String avgLat, String p95Lat, String bleu, String wer})
  _formatMetricsDisplay(int successCount) {
    final bool isAllFailed = successCount == 0 && metrics.isNotEmpty;
    return (
      avgLat: isAllFailed ? '--' : '${avgLatencyMs.toStringAsFixed(1)} ms',
      p95Lat: isAllFailed ? '--' : '${p95LatencyMs.toStringAsFixed(1)} ms',
      bleu: isAllFailed ? '0.00' : avgBleu.toStringAsFixed(2),
      wer: isAllFailed ? '100.00%' : '${avgWer.toStringAsFixed(2)}%',
    );
  }
}

/// Cột thông báo gọn gàng khi người dùng chưa bật đối chứng Cloud REST API.
class _CloudDisabledColumn extends StatelessWidget {
  const _CloudDisabledColumn();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10), // chỉnh vùng đệm cột trạng thái chưa bật Cloud
      decoration: _buildCardDecoration(),
      child: _buildContent(),
    );
  }

  BoxDecoration _buildCardDecoration() {
    return BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc cột chưa bật Cloud
      border: Border.all(color: AppColors.border),
    );
  }

  Widget _buildContent() {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Cloud REST API',
          style: AppTextStyles.cardValue,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 8), // chỉnh khoảng cách dưới tiêu đề cột Cloud
        Text(
          'Chưa bật đối chứng',
          style: AppTextStyles.cardLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 4), // chỉnh khoảng cách giữa hai dòng ghi chú Cloud
        Text(
          'Bật công tắc Cloud rồi chạy lại đánh giá để xem đối chứng.',
          style: AppTextStyles.bodySecondary,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Một cặp nhãn và giá trị xếp dọc nhằm chống tràn chữ ở màn hình 320dp.
class _MetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetricItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6), // chỉnh khoảng cách giữa các chỉ số
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.cardLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            value,
            style: AppTextStyles.cardValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}