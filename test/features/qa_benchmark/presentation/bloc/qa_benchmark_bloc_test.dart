import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_sample_pair.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/pipeline_latency_breakdown.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/translation_accuracy_metrics.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/repositories/qa_benchmark_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/run_qa_benchmark_usecase.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_bloc.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_event.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_state.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

void main() {
  late _FakeQaBenchmarkRepository fakeQaRepo;
  late _FakeGatewayRepository fakeGatewayRepo;
  late _FakeHistoryRepository fakeHistoryRepo;
  late QaBenchmarkBloc bloc;

  setUp(() {
    fakeQaRepo = _FakeQaBenchmarkRepository();
    fakeGatewayRepo = _FakeGatewayRepository(lastRttMs: 24);
    fakeHistoryRepo = _FakeHistoryRepository(records: _sampleHistoryRecords());
    bloc = QaBenchmarkBloc(
      runQaBenchmarkUseCase: RunQaBenchmarkUseCase(fakeQaRepo),
      gatewayRepository: fakeGatewayRepo,
      historyRepository: fakeHistoryRepo,
    );
  });

  tearDown(() async {
    await bloc.close();
    await fakeGatewayRepo.dispose();
    await fakeHistoryRepo.dispose();
  });

  test('Trạng thái khởi tạo mặc định có includeCloud là true và chưa có báo cáo', () {
    expect(bloc.state.isRunning, isFalse);
    expect(bloc.state.includeCloud, isTrue);
    expect(bloc.state.summary, isNull);
    expect(bloc.state.exportedMarkdown, isNull);
    expect(bloc.state.errorMessage, isNull);
    expect(bloc.state.completedEnduranceMarks, isEmpty);
  });

  test('QaBenchmarkIncludeCloudToggled đảo trạng thái đối chứng Cloud REST API', () async {
    bloc.add(const QaBenchmarkIncludeCloudToggled());
    await pumpEventQueue();
    expect(bloc.state.includeCloud, isFalse);

    bloc.add(const QaBenchmarkIncludeCloudToggled());
    await pumpEventQueue();
    expect(bloc.state.includeCloud, isTrue);
  });

  test('QaBenchmarkRunRequested lấy độ trễ Gateway và lịch sử SQLite để chạy đánh giá', () async {
    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();

    expect(bloc.state.isRunning, isFalse);
    expect(bloc.state.summary, isNotNull);
    expect(bloc.state.errorMessage, isNull);
    expect(fakeQaRepo.lastIncludeCloud, isTrue);
    expect(fakeQaRepo.lastGatewayOneWayMs, 12);
    expect(fakeQaRepo.lastHistoryCount, 2);
  });

  test('QaBenchmarkRunRequested truyền null khi Gateway chưa đo được RTT', () async {
    final _FakeGatewayRepository nullGatewayRepo = _FakeGatewayRepository(lastRttMs: null);
    addTearDown(nullGatewayRepo.dispose);
    final QaBenchmarkBloc nullGatewayBloc = QaBenchmarkBloc(
      runQaBenchmarkUseCase: RunQaBenchmarkUseCase(fakeQaRepo),
      gatewayRepository: nullGatewayRepo,
      historyRepository: fakeHistoryRepo,
    );
    addTearDown(nullGatewayBloc.close);

    nullGatewayBloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();

    expect(fakeQaRepo.lastGatewayOneWayMs, isNull);
    expect(nullGatewayBloc.state.summary?.measuredGatewayOneWayMs, isNull);
  });

  test('Bỏ qua QaBenchmarkRunRequested và QaBenchmarkIncludeCloudToggled khi isRunning true', () async {
    final Completer<void> blocker = Completer<void>();
    fakeQaRepo.runBlocker = blocker;

    final Future<void> expectation = expectLater(
      bloc.stream,
      emitsInOrder(<Matcher>[
        isA<QaBenchmarkState>().having((QaBenchmarkState s) => s.isRunning, 'isRunning', isTrue),
        isA<QaBenchmarkState>().having((QaBenchmarkState s) => s.isRunning, 'isRunning', isFalse),
      ]),
    );

    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();
    bloc.add(const QaBenchmarkRunRequested());
    bloc.add(const QaBenchmarkIncludeCloudToggled());
    await pumpEventQueue();

    expect(bloc.state.isRunning, isTrue);
    expect(bloc.state.includeCloud, isTrue);
    expect(fakeQaRepo.runCallCount, 1);

    blocker.complete();
    await expectation;
  });

  test('QaBenchmarkRunRequested vẫn hoàn tất với lịch sử rỗng khi SQLite gặp lỗi', () async {
    fakeHistoryRepo.shouldThrowOnGet = true;

    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();

    expect(bloc.state.isRunning, isFalse);
    expect(bloc.state.summary, isNotNull);
    expect(fakeQaRepo.lastHistoryCount, 0);
  });

  test('QaBenchmarkRunRequested phát errorMessage và tăng errorNonce khi 100% Cloud thất bại', () async {
    fakeQaRepo.failAllCloud = true;

    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();

    expect(bloc.state.isRunning, isFalse);
    expect(bloc.state.summary, isNotNull);
    expect(bloc.state.summary?.hasCloudSuccess, isFalse);
    expect(bloc.state.errorMessage, contains('Đối chứng Cloud thất bại (0/1 mẫu)'));
    expect(bloc.state.errorNonce, 1);

    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();
    expect(bloc.state.errorNonce, 2);
  });

  test('QaBenchmarkRunRequested phát errorMessage khi quá trình đánh giá thất bại', () async {
    fakeQaRepo.shouldThrowOnRun = true;

    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();

    expect(bloc.state.isRunning, isFalse);
    expect(bloc.state.summary, isNull);
    expect(bloc.state.errorMessage, contains('Lỗi khi chạy đánh giá QA'));
    expect(bloc.state.errorNonce, 1);
  });

  test('QaBenchmarkExportMarkdownRequested xuất báo cáo và tăng exportNonce khi bấm lặp lại', () async {
    bloc.add(const QaBenchmarkExportMarkdownRequested());
    await pumpEventQueue();
    expect(bloc.state.exportedMarkdown, isNull);
    expect(bloc.state.exportNonce, 0);

    bloc.add(const QaBenchmarkRunRequested());
    await pumpEventQueue();
    bloc.add(const QaBenchmarkExportMarkdownRequested());
    await pumpEventQueue();
    expect(bloc.state.exportedMarkdown, contains('# BÁO CÁO QA TEST'));
    expect(bloc.state.exportNonce, 1);

    bloc.add(const QaBenchmarkExportMarkdownRequested());
    await pumpEventQueue();
    expect(bloc.state.exportNonce, 2);
  });

  test('QaBenchmarkEnduranceMarkToggled thêm, bỏ và bỏ qua các mốc phút không hợp lệ', () async {
    bloc.add(const QaBenchmarkEnduranceMarkToggled(0));
    bloc.add(const QaBenchmarkEnduranceMarkToggled(10));
    bloc.add(const QaBenchmarkEnduranceMarkToggled(15));
    bloc.add(const QaBenchmarkEnduranceMarkToggled(-1));
    await pumpEventQueue();

    expect(bloc.state.completedEnduranceMarks, equals(<int>{0, 10}));

    bloc.add(const QaBenchmarkEnduranceMarkToggled(10));
    await pumpEventQueue();

    expect(bloc.state.completedEnduranceMarks, equals(<int>{0}));
  });
}

List<SubtitleHistoryRecord> _sampleHistoryRecords() {
  return const <SubtitleHistoryRecord>[
    SubtitleHistoryRecord(
      id: 1,
      sourceText: 'Hello',
      translatedText: 'Xin chào',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.offlineMlKit,
      translationLatencyMs: 60,
      createdAtMs: 1000,
    ),
    SubtitleHistoryRecord(
      id: 2,
      sourceText: 'Cloud test',
      translatedText: 'Kiểm thử đám mây',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.cloudRestApi,
      translationLatencyMs: 210,
      createdAtMs: 2000,
    ),
  ];
}

class _FakeQaBenchmarkRepository implements QaBenchmarkRepository {
  bool? lastIncludeCloud;
  int? lastGatewayOneWayMs;
  int lastHistoryCount = 0;
  int runCallCount = 0;
  bool shouldThrowOnRun = false;
  bool failAllCloud = false;
  Completer<void>? runBlocker;

  @override
  List<BenchmarkSamplePair> getGoldenDataset() => const <BenchmarkSamplePair>[];

  @override
  Future<BenchmarkReportSummary> runComparisonBenchmark({
    required bool includeCloud,
    int? measuredGatewayOneWayMs,
    List<SubtitleHistoryRecord>? historyRecords,
  }) async {
    runCallCount++;
    if (runBlocker != null && !runBlocker!.isCompleted) {
      await runBlocker!.future;
    }
    if (shouldThrowOnRun) {
      throw Exception('Benchmark failed');
    }
    lastIncludeCloud = includeCloud;
    lastGatewayOneWayMs = measuredGatewayOneWayMs;
    lastHistoryCount = historyRecords?.length ?? 0;
    return _buildSummary(includeCloud, measuredGatewayOneWayMs);
  }

  BenchmarkReportSummary _buildSummary(bool includeCloud, int? gatewayMs) {
    final List<TranslationAccuracyMetrics> cloudMetrics =
        _buildCloudMetrics(includeCloud);
    final int oneWay = gatewayMs ?? 10;
    final bool cloudOk = includeCloud && !failAllCloud;
    return BenchmarkReportSummary(
      offlineMetrics: _buildOfflineMetrics(),
      cloudMetrics: cloudMetrics,
      offlineAvgLatencyMs: 85.0,
      offlineP95LatencyMs: 85.0,
      cloudAvgLatencyMs: cloudOk ? 260.0 : 0.0,
      cloudP95LatencyMs: cloudOk ? 260.0 : 0.0,
      offlineAvgBleu: 95.0,
      cloudAvgBleu: cloudOk ? 98.0 : 0.0,
      offlineAvgWer: 5.0,
      cloudAvgWer: includeCloud ? (failAllCloud ? 100.0 : 2.0) : 0.0,
      offlineBreakdown: _buildBreakdown(TranslationEngineMode.offlineMlKit, 85, oneWay),
      cloudBreakdown: _buildBreakdown(
        TranslationEngineMode.cloudRestApi,
        cloudOk ? 260 : 0,
        oneWay,
      ),
      historyOfflineCount: 1,
      historyCloudCount: 1,
      measuredGatewayOneWayMs: gatewayMs,
      generatedAtMs: 1700000000000,
    );
  }

  List<TranslationAccuracyMetrics> _buildOfflineMetrics() {
    return const <TranslationAccuracyMetrics>[
      TranslationAccuracyMetrics(
        sampleId: 's1',
        sourceText: 'Hello',
        referenceText: 'Xin chào',
        hypothesisText: 'Xin chào',
        engineMode: TranslationEngineMode.offlineMlKit,
        bleuScore: 95.0,
        werPercent: 5.0,
        latencyMs: 85,
      ),
    ];
  }

  List<TranslationAccuracyMetrics> _buildCloudMetrics(bool includeCloud) {
    if (!includeCloud) {
      return const <TranslationAccuracyMetrics>[];
    }
    return <TranslationAccuracyMetrics>[
      TranslationAccuracyMetrics(
        sampleId: 's1',
        sourceText: 'Hello',
        referenceText: 'Xin chào',
        hypothesisText: failAllCloud ? '' : 'Xin chào',
        engineMode: TranslationEngineMode.cloudRestApi,
        bleuScore: failAllCloud ? 0.0 : 98.0,
        werPercent: failAllCloud ? 100.0 : 2.0,
        latencyMs: failAllCloud ? 0 : 260,
        errorMessage: failAllCloud ? 'Cloud failed' : null,
      ),
    ];
  }

  PipelineLatencyBreakdown _buildBreakdown(
    TranslationEngineMode mode,
    int translationMs,
    int oneWayMs,
  ) {
    return PipelineLatencyBreakdown(
      sttCaptureMs: 75,
      throttleWindowMs: 150,
      translationInferenceMs: translationMs,
      networkOneWayMs: oneWayMs,
      webxrRenderMs: 20,
      engineMode: mode,
    );
  }

  @override
  String exportMarkdownReport(BenchmarkReportSummary summary) {
    return '# BÁO CÁO QA TEST\n- Offline Avg: ${summary.offlineAvgLatencyMs}';
  }
}

class _FakeGatewayRepository implements MrGatewayRepository {
  final GatewayStatus _status;

  _FakeGatewayRepository({int? lastRttMs})
    : _status = GatewayStatus(
        isRunning: true,
        hostIp: '192.168.1.10',
        port: AppConstants.defaultGatewayPort,
        connectedClients: 1,
        lastRttMs: lastRttMs,
      );

  @override
  GatewayStatus get currentStatus => _status;

  @override
  Stream<GatewayStatus> watchStatus() => const Stream<GatewayStatus>.empty();

  @override
  Future<GatewayStatus> startServer({int port = AppConstants.defaultGatewayPort}) async =>
      _status;

  @override
  Future<void> stopServer() async {}

  @override
  Future<void> broadcastSubtitle(SubtitlePacket packet) async {}

  @override
  Future<void> broadcastDisplayConfig(SpatialDisplayConfig config) async {}

  @override
  Future<int?> measurePingRtt() async => _status.lastRttMs;

  @override
  Future<void> dispose() async {}
}

class _FakeHistoryRepository implements HistoryRepository {
  final List<SubtitleHistoryRecord> records;
  bool shouldThrowOnGet = false;

  _FakeHistoryRepository({required this.records});

  @override
  Future<SubtitleHistoryRecord> saveRecord(SubtitleHistoryRecord record) async =>
      record;

  @override
  Future<List<SubtitleHistoryRecord>> getRecords({String query = ''}) async {
    if (shouldThrowOnGet) {
      throw Exception('SQLite read failed');
    }
    return records;
  }

  @override
  Future<void> deleteRecord(int id) async {}

  @override
  Future<void> clearAllRecords() async {}

  @override
  Stream<List<SubtitleHistoryRecord>> watchRecords() =>
      const Stream<List<SubtitleHistoryRecord>>.empty();

  @override
  Future<String> exportRecordsAsReport({String query = ''}) async => '';

  @override
  Future<void> dispose() async {}
}