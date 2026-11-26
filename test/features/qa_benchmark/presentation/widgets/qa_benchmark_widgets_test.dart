import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/pipeline_latency_breakdown.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/translation_accuracy_metrics.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/widgets/accuracy_comparison_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/widgets/endurance_checklist_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/widgets/latency_breakdown_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

void main() {
  group('LatencyBreakdownCard trên 320x640 cỡ chữ 1.6x', () {
    testWidgets('Hiển thị trạng thái bình thường với Offline đạt và Cloud vượt ngưỡng', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        LatencyBreakdownCard(
          offlineBreakdown: _buildBreakdown(TranslationEngineMode.offlineMlKit, 80),
          cloudBreakdown: _buildBreakdown(TranslationEngineMode.cloudRestApi, 280),
        ),
      );

      expect(find.text('Phân rã độ trễ 5 chặng'), findsOneWidget);
      expect(find.text('Offline ML Kit'), findsOneWidget);
      expect(find.text('Cloud REST API'), findsOneWidget);
      expect(find.text('Đạt <= 500 ms'), findsOneWidget);
      expect(find.text('Vượt > 500 ms'), findsOneWidget);
      expect(find.text('335 / 500 ms'), findsOneWidget);
      expect(find.text('535 / 500 ms'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị trạng thái chưa bật Cloud không có phần Cloud REST API', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        LatencyBreakdownCard(
          offlineBreakdown: _buildBreakdown(TranslationEngineMode.offlineMlKit, 80),
          cloudBreakdown: null,
          hasCloudFailed: false,
        ),
      );

      expect(find.text('Offline ML Kit'), findsOneWidget);
      expect(find.text('Đạt <= 500 ms'), findsOneWidget);
      expect(find.text('Cloud REST API'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị trạng thái Cloud lỗi 0/12 với nhãn Thất bại (0/12)', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        LatencyBreakdownCard(
          offlineBreakdown: _buildBreakdown(TranslationEngineMode.offlineMlKit, 80),
          cloudBreakdown: null,
          hasCloudFailed: true,
          cloudSampleCount: 12,
        ),
      );

      expect(find.text('Offline ML Kit'), findsOneWidget);
      expect(find.text('Cloud REST API'), findsOneWidget);
      expect(find.text('Thất bại (0/12)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị trạng thái Offline lỗi 0/12 với giá trị chặng --', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        LatencyBreakdownCard(
          offlineBreakdown: _buildBreakdown(TranslationEngineMode.offlineMlKit, 0),
          cloudBreakdown: null,
          hasOfflineSuccess: false,
          offlineSampleCount: 12,
        ),
      );

      expect(find.text('Thất bại (0/12)'), findsNWidgets(2));
      expect(find.text('--'), findsNWidgets(5));
      expect(tester.takeException(), isNull);
    });
  });

  group('AccuracyComparisonCard trên 320x640 cỡ chữ 1.6x', () {
    testWidgets('Hiển thị trạng thái bình thường đủ hai cột Offline và Cloud', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        AccuracyComparisonCard(
          summary: _buildSummary(
            offlineOk: true,
            includeCloud: true,
            cloudOk: true,
          ),
        ),
      );

      expect(find.text('Đối chứng Offline và Cloud'), findsOneWidget);
      expect(find.text('12/12'), findsNWidgets(2));
      expect(find.text('80.0 ms'), findsNWidgets(2));
      expect(find.text('280.0 ms'), findsNWidgets(2));
      expect(find.text('Lịch sử SQLite: Offline 3 mẫu, Cloud 2 mẫu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị trạng thái chưa bật Cloud ở cột phải', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        AccuracyComparisonCard(
          summary: _buildSummary(
            offlineOk: true,
            includeCloud: false,
            cloudOk: false,
          ),
        ),
      );

      expect(find.text('12/12'), findsOneWidget);
      expect(find.text('Chưa bật đối chứng'), findsOneWidget);
      expect(
        find.text('Bật công tắc Cloud rồi chạy lại đánh giá để xem đối chứng.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị trạng thái Cloud lỗi 0/12 với --, 0.00 và 100.00%', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        AccuracyComparisonCard(
          summary: _buildSummary(
            offlineOk: true,
            includeCloud: true,
            cloudOk: false,
          ),
        ),
      );

      expect(find.text('12/12'), findsOneWidget);
      expect(find.text('0/12'), findsOneWidget);
      expect(find.text('--'), findsNWidgets(2));
      expect(find.text('0.00'), findsOneWidget);
      expect(find.text('100.00%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị trạng thái Offline lỗi 0/12 với --, 0.00 và 100.00%', (
      WidgetTester tester,
    ) async {
      await _pumpWidgetCard(
        tester,
        AccuracyComparisonCard(
          summary: _buildSummary(
            offlineOk: false,
            includeCloud: true,
            cloudOk: true,
          ),
        ),
      );

      expect(find.text('0/12'), findsOneWidget);
      expect(find.text('12/12'), findsOneWidget);
      expect(find.text('--'), findsNWidgets(2));
      expect(find.text('0.00'), findsOneWidget);
      expect(find.text('100.00%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('EnduranceChecklistCard trên 320x640 cỡ chữ 1.6x', () {
    testWidgets('Hiển thị 4 mốc thời gian, tiến độ và gọi callback khi bấm chip', (
      WidgetTester tester,
    ) async {
      int? toggledMark;
      await _pumpWidgetCard(
        tester,
        EnduranceChecklistCard(
          completedMarks: const <int>{0, 10},
          onMarkToggled: (int mark) => toggledMark = mark,
        ),
      );

      expect(find.text('Kiểm thử độ bền 30 phút'), findsOneWidget);
      expect(find.text('0 phút'), findsOneWidget);
      expect(find.text('10 phút'), findsOneWidget);
      expect(find.text('20 phút'), findsOneWidget);
      expect(find.text('30 phút'), findsOneWidget);
      expect(find.text('Đã hoàn thành 2/4 mốc kiểm thử'), findsOneWidget);
      expect(find.textContaining('scripts/qa_measure_device.ps1'), findsOneWidget);

      await tester.tap(find.text('20 phút'));
      await tester.pumpAndSettle();

      expect(toggledMark, 20);
      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> _pumpWidgetCard(WidgetTester tester, Widget card) async {
  await tester.binding.setSurfaceSize(const Size(320, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.6),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: card,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

PipelineLatencyBreakdown _buildBreakdown(
  TranslationEngineMode mode,
  int translationMs,
) {
  return PipelineLatencyBreakdown(
    sttCaptureMs: 75,
    throttleWindowMs: 150,
    translationInferenceMs: translationMs,
    networkOneWayMs: 10,
    webxrRenderMs: 20,
    engineMode: mode,
  );
}

List<TranslationAccuracyMetrics> _buildMetrics(
  TranslationEngineMode mode, {
  required bool isSuccess,
}) {
  return List<TranslationAccuracyMetrics>.generate(12, (int index) {
    return TranslationAccuracyMetrics(
      sampleId: 's_$index',
      sourceText: 'Hello',
      referenceText: 'Xin chào',
      hypothesisText: isSuccess ? 'Xin chào' : '',
      engineMode: mode,
      bleuScore: isSuccess ? 92.5 : 0.0,
      werPercent: isSuccess ? 5.0 : 100.0,
      latencyMs: isSuccess ? (mode == TranslationEngineMode.offlineMlKit ? 80 : 280) : 0,
      errorMessage: isSuccess ? null : 'Translation failed',
    );
  });
}

BenchmarkReportSummary _buildSummary({
  required bool offlineOk,
  required bool includeCloud,
  required bool cloudOk,
}) {
  return BenchmarkReportSummary(
    offlineMetrics: _buildMetrics(TranslationEngineMode.offlineMlKit, isSuccess: offlineOk),
    cloudMetrics: includeCloud
        ? _buildMetrics(TranslationEngineMode.cloudRestApi, isSuccess: cloudOk)
        : const <TranslationAccuracyMetrics>[],
    offlineAvgLatencyMs: offlineOk ? 80.0 : 0.0,
    offlineP95LatencyMs: offlineOk ? 80.0 : 0.0,
    cloudAvgLatencyMs: (includeCloud && cloudOk) ? 280.0 : 0.0,
    cloudP95LatencyMs: (includeCloud && cloudOk) ? 280.0 : 0.0,
    offlineAvgBleu: offlineOk ? 92.5 : 0.0,
    cloudAvgBleu: (includeCloud && cloudOk) ? 92.5 : 0.0,
    offlineAvgWer: offlineOk ? 5.0 : 100.0,
    cloudAvgWer: includeCloud ? (cloudOk ? 5.0 : 100.0) : 0.0,
    offlineBreakdown: _buildBreakdown(TranslationEngineMode.offlineMlKit, offlineOk ? 80 : 0),
    cloudBreakdown: _buildBreakdown(
      TranslationEngineMode.cloudRestApi,
      (includeCloud && cloudOk) ? 280 : 0,
    ),
    historyOfflineCount: 3,
    historyCloudCount: 2,
    measuredGatewayOneWayMs: 10,
    generatedAtMs: 1700000000000,
  );
}