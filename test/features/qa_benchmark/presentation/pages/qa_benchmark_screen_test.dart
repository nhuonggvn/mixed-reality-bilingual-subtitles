import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/datasources/golden_dataset_source.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/repositories/qa_benchmark_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_sample_pair.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/run_qa_benchmark_usecase.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_bloc.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/pages/qa_benchmark_screen.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

void main() {
  testWidgets('QaBenchmarkScreen hiển thị đầy đủ trên 320x640 cỡ chữ 1.6x trước khi chạy', (
    WidgetTester tester,
  ) async {
    final _FakeBenchmarkSessionRepository sessionRepo = _FakeBenchmarkSessionRepository();
    final QaBenchmarkBloc bloc = _createTestBloc(sessionRepo: sessionRepo);

    await _pumpQaScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng hệ số phóng chữ lớn nhất
    );

    expect(find.text('Thực nghiệm QA'), findsOneWidget);
    expect(find.text('Đối chứng Cloud REST API'), findsOneWidget);
    expect(find.text('Chạy Đánh Giá 12 Câu Chuẩn'), findsOneWidget);
    expect(find.text('Kiểm thử độ bền 30 phút'), findsOneWidget);
    expect(find.text('0 phút'), findsOneWidget);
    expect(find.text('30 phút'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bấm nút Copy khi chưa có summary hiện SnackBar nhắc chạy đánh giá', (
    WidgetTester tester,
  ) async {
    final QaBenchmarkBloc bloc = _createTestBloc();

    await _pumpQaScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640),
      textScaleFactor: 1.6,
    );

    await tester.tap(find.byIcon(Icons.copy_all_outlined));
    await tester.pumpAndSettle();

    expect(
      find.text('Vui lòng chạy đánh giá trước khi sao chép báo cáo'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Trạng thái isRunning true hiển thị LinearProgressIndicator khi đang chạy', (
    WidgetTester tester,
  ) async {
    final Completer<void> runCompleter = Completer<void>();
    final _FakeBenchmarkSessionRepository sessionRepo = _FakeBenchmarkSessionRepository(
      runBlocker: runCompleter,
    );
    final QaBenchmarkBloc bloc = _createTestBloc(sessionRepo: sessionRepo);

    await _pumpQaScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640),
      textScaleFactor: 1.6,
    );

    await tester.tap(find.text('Chạy Đánh Giá 12 Câu Chuẩn'));
    await tester.pump();

    final Finder loadingBar = find.byWidgetPredicate(
      (Widget widget) => widget is LinearProgressIndicator && widget.value == null,
    );
    expect(loadingBar, findsOneWidget);
    expect(find.text('Đang chạy đánh giá 12 câu'), findsOneWidget);

    runCompleter.complete();
    await tester.pumpAndSettle();
    expect(loadingBar, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Chạy benchmark hiển thị đủ 5 chặng, Vượt > 500 ms và đối chứng trên 320x640 cỡ chữ 1.6x', (
    WidgetTester tester,
  ) async {
    final QaBenchmarkBloc bloc = _createTestBloc();

    await _pumpQaScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng hệ số phóng chữ lớn nhất
    );

    await tester.tap(find.text('Chạy Đánh Giá 12 Câu Chuẩn'));
    await tester.pumpAndSettle();

    expect(find.text('Phân rã độ trễ 5 chặng'), findsOneWidget);
    expect(find.text('1. Thu âm STT'), findsWidgets);
    expect(find.text('5. Kết xuất WebXR'), findsWidgets);
    expect(find.text('Tổng End-to-End'), findsWidgets);
    expect(find.text('Đạt <= 500 ms'), findsOneWidget);
    expect(find.text('Vượt > 500 ms'), findsOneWidget);
    expect(find.text('Đối chứng Offline và Cloud'), findsOneWidget);
    expect(find.text('12/12'), findsWidgets);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Khi 100% Cloud thất bại hiển thị Thất bại (0/12), --, 100.00% và SnackBar cảnh báo', (
    WidgetTester tester,
  ) async {
    final _FakeBenchmarkSessionRepository sessionRepo = _FakeBenchmarkSessionRepository(
      failAllCloud: true,
    );
    final QaBenchmarkBloc bloc = _createTestBloc(sessionRepo: sessionRepo);

    await _pumpQaScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640),
      textScaleFactor: 1.6,
    );

    await tester.tap(find.text('Chạy Đánh Giá 12 Câu Chuẩn'));
    await tester.pumpAndSettle();

    expect(find.text('Thất bại (0/12)'), findsOneWidget);
    expect(find.text('--'), findsWidgets);
    expect(find.text('100.00%'), findsOneWidget);
    expect(
      find.text('Đối chứng Cloud thất bại (0/12 mẫu). Vui lòng kiểm tra Internet.'),
      findsOneWidget,
    );

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tắt Cloud, chọn mốc 10 phút và sao chép báo cáo Markdown hoạt động ổn định', (
    WidgetTester tester,
  ) async {
    String? copiedText;
    _mockClipboardChannel((String? text) => copiedText = text);
    final QaBenchmarkBloc bloc = _createTestBloc();

    await _pumpQaScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng hệ số phóng chữ lớn nhất
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chạy Đánh Giá 12 Câu Chuẩn'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa bật đối chứng'), findsOneWidget);

    final Finder chip10Min = find.text('10 phút');
    await tester.ensureVisible(chip10Min);
    await tester.tap(chip10Min);
    await tester.pumpAndSettle();
    expect(find.text('Đã hoàn thành 1/4 mốc kiểm thử'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.copy_all_outlined));
    await tester.pumpAndSettle();

    expect(copiedText, contains('Phân rã độ trễ Pipeline 5 chặng'));
    expect(find.text('Đã sao chép báo cáo QA Markdown vào bảng tạm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _mockClipboardChannel(ValueChanged<String?> onCopied) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          final Map<dynamic, dynamic> args = call.arguments as Map<dynamic, dynamic>;
          onCopied(args['text'] as String?);
        }
        return null;
      });
  addTearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });
}

QaBenchmarkBloc _createTestBloc({_FakeBenchmarkSessionRepository? sessionRepo}) {
  final _FakeBenchmarkSessionRepository session =
      sessionRepo ?? _FakeBenchmarkSessionRepository();
  final QaBenchmarkRepositoryImpl qaRepo = QaBenchmarkRepositoryImpl(
    subtitleSessionRepository: session,
  );
  final HistoryRepositoryImpl historyRepo = HistoryRepositoryImpl(
    localDataSource: HistoryLocalDataSource(
      driver: InMemoryHistoryDatabaseDriver(),
    ),
  );
  final _FakeBenchmarkGatewayRepository gatewayRepo = _FakeBenchmarkGatewayRepository();
  final QaBenchmarkBloc bloc = QaBenchmarkBloc(
    runQaBenchmarkUseCase: RunQaBenchmarkUseCase(qaRepo),
    gatewayRepository: gatewayRepo,
    historyRepository: historyRepo,
  );
  addTearDown(bloc.close);
  addTearDown(historyRepo.dispose);
  addTearDown(gatewayRepo.dispose);
  addTearDown(session.dispose);
  return bloc;
}

Future<void> _pumpQaScreen(
  WidgetTester tester, {
  required QaBenchmarkBloc bloc,
  Size? surfaceSize,
  double textScaleFactor = 1.0,
}) async {
  if (surfaceSize != null) {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScaleFactor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: BlocProvider<QaBenchmarkBloc>.value(
        value: bloc,
        child: const QaBenchmarkScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeBenchmarkSessionRepository implements SubtitleSessionRepository {
  final Map<String, String> _refMap = <String, String>{
    for (final BenchmarkSamplePair item in const GoldenDatasetSource().getSamples())
      item.sourceText: item.referenceTranslation,
  };
  final bool failAllCloud;
  final Completer<void>? runBlocker;

  _FakeBenchmarkSessionRepository({
    this.failAllCloud = false,
    this.runBlocker,
  });

  @override
  SubtitleSessionStatus get currentStatus => const SubtitleSessionStatus.initial();

  @override
  Stream<SubtitleSessionStatus> watchStatus() =>
      const Stream<SubtitleSessionStatus>.empty();

  @override
  Stream<SpeechChunk> watchSpeechChunks() => const Stream<SpeechChunk>.empty();

  @override
  Future<bool> prepareOfflineModels() async => true;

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
    if (runBlocker != null && !runBlocker!.isCompleted) {
      await runBlocker!.future;
    }
    if (engineMode == TranslationEngineMode.cloudRestApi && failAllCloud) {
      throw Exception('Cloud API failed');
    }
    final int latency = engineMode == TranslationEngineMode.offlineMlKit ? 80 : 280;
    return (_refMap[sourceText] ?? sourceText, latency);
  }

  @override
  Future<void> dispose() async {}
}

class _FakeBenchmarkGatewayRepository implements MrGatewayRepository {
  final GatewayStatus _status = const GatewayStatus(
    isRunning: true,
    hostIp: '192.168.1.50',
    port: AppConstants.defaultGatewayPort,
    connectedClients: 1,
    lastRttMs: 20,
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
  Future<int?> measurePingRtt() async => 20;

  @override
  Future<void> dispose() async {}
}