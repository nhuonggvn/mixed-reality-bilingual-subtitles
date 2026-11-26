import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/datasources/golden_dataset_source.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/repositories/qa_benchmark_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_sample_pair.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/translation_accuracy_metrics.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/run_qa_benchmark_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

void main() {
  late _FakeSubtitleSessionRepository fakeSessionRepository;
  late QaBenchmarkRepositoryImpl repository;
  late RunQaBenchmarkUseCase runUseCase;

  setUp(() {
    fakeSessionRepository = _FakeSubtitleSessionRepository();
    repository = QaBenchmarkRepositoryImpl(
      subtitleSessionRepository: fakeSessionRepository,
    );
    runUseCase = RunQaBenchmarkUseCase(repository);
  });

  tearDown(() async {
    await fakeSessionRepository.dispose();
  });

  test('GoldenDatasetSource cung cấp đủ 12 cặp câu với 8 EN-VI và 4 VI-EN', () {
    final List<BenchmarkSamplePair> samples = repository.getGoldenDataset();
    final int enToViCount = samples
        .where((BenchmarkSamplePair item) => item.direction == LanguageDirection.enToVi)
        .length;
    final int viToEnCount = samples
        .where((BenchmarkSamplePair item) => item.direction == LanguageDirection.viToEn)
        .length;

    expect(samples.length, 12);
    expect(enToViCount, 8);
    expect(viToEnCount, 4);
  });

  test('Chạy benchmark chỉ với Offline ML Kit và tính đúng ngân sách 5 chặng', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 80);

    final BenchmarkReportSummary summary = await runUseCase(
      includeCloud: false,
    );

    expect(summary.offlineMetrics.length, 12);
    expect(summary.cloudMetrics, isEmpty);
    expect(summary.offlineAvgLatencyMs, closeTo(80.0, 0.001));
    expect(summary.offlineP95LatencyMs, closeTo(80.0, 0.001));
    expect(summary.offlineAvgBleu, closeTo(100.0, 0.001));
    expect(summary.offlineAvgWer, closeTo(0.0, 0.001));
    expect(summary.offlineBreakdown.totalEndToEndMs, 335);
    expect(summary.offlineBreakdown.isWithinBudget, isTrue);
    expect(fakeSessionRepository.cloudCallCount, 0);
  });

  test('Chạy đối chứng cả Offline và Cloud kèm độ trễ Gateway đo thực tế và lịch sử', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 90);
    fakeSessionRepository.configureCloudResponses(latencyMs: 300);
    final List<SubtitleHistoryRecord> history = _buildSampleHistory();

    final BenchmarkReportSummary summary = await repository.runComparisonBenchmark(
      includeCloud: true,
      measuredGatewayOneWayMs: 25,
      historyRecords: history,
    );

    expect(summary.offlineMetrics.length, 12);
    expect(summary.cloudMetrics.length, 12);
    expect(summary.offlineBreakdown.networkOneWayMs, 25);
    expect(summary.cloudBreakdown.networkOneWayMs, 25);
    expect(summary.cloudBreakdown.totalEndToEndMs, 570);
    expect(summary.cloudBreakdown.isWithinBudget, isFalse);
    expect(summary.historyOfflineCount, 2);
    expect(summary.historyCloudCount, 1);
  });

  test('Ghi nhận errorMessage khi Cloud lỗi một phần mà không làm sập benchmark', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 100);
    fakeSessionRepository.failCloudOnSamples = <String>{
      'The mixed reality headset renders bilingual subtitles in real time.',
      'Please keep end to end latency under five hundred milliseconds.',
    };
    fakeSessionRepository.configureCloudResponses(latencyMs: 220);

    final BenchmarkReportSummary summary = await repository.runComparisonBenchmark(
      includeCloud: true,
    );

    final List<TranslationAccuracyMetrics> failedCloud = summary.cloudMetrics
        .where((TranslationAccuracyMetrics item) => item.errorMessage != null)
        .toList();
    expect(failedCloud.length, 2);
    expect(summary.cloudMetrics.length, 12);
    expect(summary.cloudAvgLatencyMs, closeTo(220.0, 0.001));
  });

  test('Trả về hasCloudSuccess false và cloudAvgWer 100.0 khi toàn bộ mẫu Cloud gặp lỗi', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 70);
    fakeSessionRepository.failAllCloud = true;

    final BenchmarkReportSummary summary = await repository.runComparisonBenchmark(
      includeCloud: true,
    );

    expect(
      summary.cloudMetrics.every((TranslationAccuracyMetrics item) => !item.isSuccess),
      isTrue,
    );
    expect(summary.hasCloudEvaluated, isTrue);
    expect(summary.hasCloudSuccess, isFalse);
    expect(summary.cloudAvgLatencyMs, 0.0);
    expect(summary.cloudP95LatencyMs, 0.0);
    expect(summary.cloudAvgBleu, 0.0);
    expect(summary.cloudAvgWer, 100.0);
  });

  test('Vẫn chạy hoàn tất khi prepareOfflineModels ném lỗi', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 80);
    fakeSessionRepository.throwOnPrepareOffline = true;

    final BenchmarkReportSummary summary = await runUseCase(includeCloud: false);

    expect(summary.hasOfflineSuccess, isTrue);
    expect(summary.offlineMetrics.length, 12);
    expect(summary.offlineAvgBleu, closeTo(100.0, 0.001));
  });

  test('Ghi nhận hasOfflineSuccess false và offlineAvgWer 100.0 khi 100% mẫu Offline rỗng', () async {
    fakeSessionRepository.returnEmptyOffline = true;

    final BenchmarkReportSummary summary = await runUseCase(includeCloud: false);

    expect(summary.hasOfflineSuccess, isFalse);
    expect(summary.offlineMetrics.length, 12);
    expect(summary.offlineAvgLatencyMs, 0.0);
    expect(summary.offlineP95LatencyMs, 0.0);
    expect(summary.offlineAvgBleu, 0.0);
    expect(summary.offlineAvgWer, 100.0);
  });

  test('Ghi nhận hasOfflineSuccess false và offlineAvgWer 100.0 khi 100% mẫu Offline lỗi', () async {
    fakeSessionRepository.throwOnPrepareOffline = true;
    fakeSessionRepository.failAllOffline = true;

    final BenchmarkReportSummary summary = await runUseCase(includeCloud: false);
    final String markdown = runUseCase.exportMarkdownReport(summary);

    expect(summary.hasOfflineSuccess, isFalse);
    expect(summary.offlineAvgWer, 100.0);
    expect(markdown, contains('**Thất bại (0/12)**'));
    expect(markdown, contains('| Offline ML Kit | 0/12 | - | - | 0.00 | 100.00 |'));
  });

  test('exportMarkdownReport tạo báo cáo Tiếng Việt đầy đủ bảng 5 chặng và đối chứng', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 85);
    fakeSessionRepository.configureCloudResponses(latencyMs: 240);

    final BenchmarkReportSummary summary = await runUseCase(
      includeCloud: true,
      measuredGatewayOneWayMs: 18,
      historyRecords: _buildSampleHistory(),
    );
    final String markdown = runUseCase.exportMarkdownReport(summary);

    expect(markdown, contains('Phân rã độ trễ Pipeline 5 chặng'));
    expect(markdown, contains('Đối chứng Offline ML Kit vs Cloud REST API'));
    expect(markdown, contains('Offline ML Kit'));
    expect(markdown, contains('Cloud REST API'));
    expect(markdown, contains('18 ms (đo thực tế)'));
    expect(markdown, contains('Bản ghi lịch sử Offline ML Kit: 2'));
    expect(markdown, contains('Bản ghi lịch sử Cloud REST API: 1'));
  });

  test('exportMarkdownReport khi includeCloud false ghi cột Cloud là Chưa bật', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 85);

    final BenchmarkReportSummary summary = await runUseCase(includeCloud: false);
    final String markdown = runUseCase.exportMarkdownReport(summary);

    expect(markdown, contains('| Thu âm STT | 75 | Chưa bật |'));
    expect(markdown, contains('| **Tổng End-to-End** | **340** | Chưa bật |'));
    expect(markdown, contains('| Ngân sách <= 500 ms | Đạt | Chưa bật |'));
    expect(markdown, contains('| Cloud REST API | Chưa bật | - | - | - | - |'));
    expect(markdown, isNot(contains('255')));
  });

  test('exportMarkdownReport khi 100% Cloud lỗi ghi Thất bại (0/12) và dấu gạch ngang', () async {
    fakeSessionRepository.configurePerfectOffline(latencyMs: 70);
    fakeSessionRepository.failAllCloud = true;

    final BenchmarkReportSummary summary = await runUseCase(includeCloud: true);
    final String markdown = runUseCase.exportMarkdownReport(summary);

    expect(markdown, contains('| Thu âm STT | 75 | - |'));
    expect(markdown, contains('| **Tổng End-to-End** | **325** | **Thất bại (0/12)** |'));
    expect(markdown, contains('| Ngân sách <= 500 ms | Đạt | Thất bại |'));
    expect(markdown, contains('| Cloud REST API | 0/12 | - | - | 0.00 | 100.00 |'));
  });
}

/// Tạo danh sách bản ghi lịch sử mẫu để kiểm tra đếm số lượng theo bộ dịch.
List<SubtitleHistoryRecord> _buildSampleHistory() {
  return const <SubtitleHistoryRecord>[
    SubtitleHistoryRecord(
      id: 1,
      sourceText: 'Hello',
      translatedText: 'Xin chào',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.offlineMlKit,
      translationLatencyMs: 80,
      createdAtMs: 1000,
    ),
    SubtitleHistoryRecord(
      id: 2,
      sourceText: 'Good morning',
      translatedText: 'Chào buổi sáng',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.offlineMlKit,
      translationLatencyMs: 95,
      createdAtMs: 2000,
    ),
    SubtitleHistoryRecord(
      id: 3,
      sourceText: 'Testing cloud',
      translatedText: 'Kiểm thử đám mây',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.cloudRestApi,
      translationLatencyMs: 230,
      createdAtMs: 3000,
    ),
  ];
}

/// Kho lưu trữ phiên phụ đề giả lập phục vụ kiểm thử đơn vị cho benchmark.
class _FakeSubtitleSessionRepository implements SubtitleSessionRepository {
  final Map<String, String> _referenceBySource = <String, String>{};
  int _offlineLatencyMs = 80;
  int _cloudLatencyMs = 200;
  int cloudCallCount = 0;
  bool failAllCloud = false;
  bool failAllOffline = false;
  bool returnEmptyOffline = false;
  bool throwOnPrepareOffline = false;
  Set<String> failCloudOnSamples = <String>{};

  /// Cấu hình bộ dịch Offline trả về đúng bản dịch tham chiếu chuẩn.
  void configurePerfectOffline({required int latencyMs}) {
    _offlineLatencyMs = latencyMs;
    _referenceBySource.clear();
    for (final BenchmarkSamplePair item in const GoldenDatasetSource().getSamples()) {
      _referenceBySource[item.sourceText] = item.referenceTranslation;
    }
  }

  /// Cấu hình bộ dịch Cloud trả về bản dịch tham chiếu với độ trễ chỉ định.
  void configureCloudResponses({required int latencyMs}) {
    _cloudLatencyMs = latencyMs;
  }

  @override
  SubtitleSessionStatus get currentStatus => const SubtitleSessionStatus.initial();

  @override
  Stream<SubtitleSessionStatus> watchStatus() => const Stream<SubtitleSessionStatus>.empty();

  @override
  Stream<SpeechChunk> watchSpeechChunks() => const Stream<SpeechChunk>.empty();

  @override
  Future<bool> prepareOfflineModels() async {
    if (throwOnPrepareOffline) {
      throw Exception('Offline model check failed');
    }
    return true;
  }

  @override
  Future<void> startListening({required LanguageDirection direction}) async {}

  @override
  Future<void> stopListening() async {}

  @override
  Future<(String translatedText, int latencyMs)> translateText({
    required String sourceText,
    required LanguageDirection direction,
    TranslationEngineMode engineMode = TranslationEngineMode.offlineMlKit,
  }) async {
    if (engineMode == TranslationEngineMode.cloudRestApi) {
      cloudCallCount++;
      if (failAllCloud || failCloudOnSamples.contains(sourceText)) {
        throw Exception('Cloud API unavailable');
      }
      return (_referenceBySource[sourceText] ?? sourceText, _cloudLatencyMs);
    }
    if (failAllOffline) {
      throw Exception('Offline ML Kit failed');
    }
    if (returnEmptyOffline) {
      return ('   ', _offlineLatencyMs);
    }
    return (_referenceBySource[sourceText] ?? sourceText, _offlineLatencyMs);
  }

  @override
  Future<void> dispose() async {}
}