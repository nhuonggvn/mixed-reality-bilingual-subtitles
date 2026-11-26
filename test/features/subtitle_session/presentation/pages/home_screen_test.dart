import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/pages/home_screen.dart';

void main() {
  testWidgets('HomeScreen hiển thị đầy đủ các thẻ thiết bị, điều khiển và xem trước', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    final _FakeHomeSubtitleSessionRepository fakeSessionRepo =
        _FakeHomeSubtitleSessionRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      sessionRepository: fakeSessionRepo,
    );

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.processingDeviceName), findsOneWidget);
    expect(find.text(AppConstants.displayDeviceName), findsOneWidget);
    expect(find.text('Trạm phát Gateway HTTPS / WSS'), findsOneWidget);
    expect(find.text('Phiên dịch giọng nói thời gian thực'), findsOneWidget);
    expect(find.text('Khung xem trước phụ đề song ngữ'), findsOneWidget);
    expect(find.text('Lịch sử hội thoại & Đối chứng độ trễ'), findsOneWidget);
    expect(find.text('Tiến độ triển khai đồ án'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen không tràn giao diện ở màn hình 320dp và cỡ chữ 1.6x khi tắt', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    final _FakeHomeSubtitleSessionRepository fakeSessionRepo =
        _FakeHomeSubtitleSessionRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      sessionRepository: fakeSessionRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cài đặt phóng to chữ của hệ thống
    );

    expect(find.text(AppConstants.processingDeviceName), findsOneWidget);
    expect(find.text(AppConstants.displayDeviceName), findsOneWidget);
    expect(find.text('Bật Trạm Phát HTTPS / WSS'), findsOneWidget);
    expect(find.text('Bắt Đầu Nghe & Dịch Trực Tiếp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bật trạm phát trên màn hình 320dp cỡ chữ 1.6x hiện đủ điều khiển 3D và không tràn', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    final _FakeHomeSubtitleSessionRepository fakeSessionRepo =
        _FakeHomeSubtitleSessionRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      sessionRepository: fakeSessionRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cài đặt phóng to chữ của hệ thống
    );

    final Finder startButton = find.text('Bật Trạm Phát HTTPS / WSS');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    await _verifyRunningControlsAndSwitchMode(tester, fakeRepo);
  });

  testWidgets('Bấm bắt đầu nghe trên màn hình 320dp cỡ chữ 1.6x cập nhật phụ đề và không tràn', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    final _FakeHomeSubtitleSessionRepository fakeSessionRepo =
        _FakeHomeSubtitleSessionRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      sessionRepository: fakeSessionRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cài đặt phóng to chữ của hệ thống
    );

    await _startLiveSessionAndVerifyPreview(tester, fakeSessionRepo, fakeRepo);
  });

  testWidgets('Chuyển bộ dịch Cloud trên 320dp cỡ chữ 1.6x không tràn và hiện nhãn Cloud', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    final _FakeHomeSubtitleSessionRepository fakeSessionRepo =
        _FakeHomeSubtitleSessionRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      sessionRepository: fakeSessionRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cỡ chữ phóng đại hệ thống
    );

    final Finder engineBtn = find.text('Bộ Dịch: Offline ML Kit');
    await tester.ensureVisible(engineBtn);
    await tester.tap(engineBtn);
    await tester.pumpAndSettle();

    expect(find.text('Bộ Dịch: Cloud REST API'), findsOneWidget);
    expect(find.text('Chế độ đối chứng: Dịch qua Cloud REST API'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nhấn nút Thực nghiệm QA mở QaBenchmarkScreen không tràn trên 320dp cỡ chữ 1.6x', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    final _FakeHomeSubtitleSessionRepository fakeSessionRepo =
        _FakeHomeSubtitleSessionRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      sessionRepository: fakeSessionRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cỡ chữ phóng đại hệ thống
    );

    final Finder qaButton = find.byTooltip('Thực nghiệm QA');
    expect(qaButton, findsOneWidget);
    await tester.tap(qaButton);
    await tester.pumpAndSettle();

    expect(find.text('Thực nghiệm QA'), findsOneWidget);
    expect(find.text('Chạy Đánh Giá 12 Câu Chuẩn'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Kiểm tra bấm nút bắt đầu nghe, phát câu nói giả lập và xác minh khung xem trước.
Future<void> _startLiveSessionAndVerifyPreview(
  WidgetTester tester,
  _FakeHomeSubtitleSessionRepository fakeSessionRepo,
  _FakeHomeGatewayRepository fakeGatewayRepo,
) async {
  final Finder liveBtn = find.text('Bắt Đầu Nghe & Dịch Trực Tiếp');
  await tester.ensureVisible(liveBtn);
  await tester.tap(liveBtn);
  await tester.pumpAndSettle();

  expect(find.text('Đang thu âm & dịch Offline'), findsOneWidget);
  expect(find.text('Dừng Phiên Dịch Giọng Nói'), findsOneWidget);

  fakeSessionRepo.emitSpeechChunk(
    const SpeechChunk(
      text: 'Mixed reality subtitles work offline',
      isFinal: true,
      timestampMs: 2000,
    ),
  );
  await tester.pumpAndSettle();

  expect(find.text('Mixed reality subtitles work offline'), findsOneWidget);
  expect(
    find.text('Bản dịch: Mixed reality subtitles work offline'),
    findsOneWidget,
  );
  expect(find.text('Trạng thái: Đã chốt câu'), findsOneWidget);
  expect(fakeGatewayRepo.sentPackets.length, 1);
  expect(tester.takeException(), isNull);
}

/// Kiểm tra hiển thị URL, nút 3D và thao tác đổi chế độ không tràn màn hình.
Future<void> _verifyRunningControlsAndSwitchMode(
  WidgetTester tester,
  _FakeHomeGatewayRepository fakeRepo,
) async {
  expect(find.text('https://10.182.247.186:8443'), findsOneWidget);
  expect(
    find.text('Địa chỉ mạng LAN khác: https://192.168.1.159:8443'),
    findsOneWidget,
  );
  expect(find.text('Chế độ Bám mượt LERP'), findsOneWidget);
  expect(find.text('Chế độ Ghim không gian'), findsOneWidget);
  expect(find.text('Đặt Lại Tâm Nhìn Trên Kính'), findsOneWidget);
  expect(find.text('Gửi Phụ Đề Thử Sang Kính'), findsOneWidget);
  expect(find.text('Đo Độ Trễ Ping RTT'), findsOneWidget);
  expect(find.text('Tắt Trạm Phát'), findsOneWidget);
  expect(find.text('Tinh chỉnh hiển thị không gian 3D từ xa'), findsOneWidget);
  expect(find.text('Cỡ chữ & Bảng 3D'), findsOneWidget);
  expect(find.text('Độ cao tầm nhìn'), findsOneWidget);
  expect(find.text('Độ mượt bám đầu LERP'), findsOneWidget);
  expect(find.text('Khôi Phục Cỡ Chữ & Vị Trí Mặc Định'), findsOneWidget);

  final Finder worldLockedBtn = find.text('Chế độ Ghim không gian');
  await tester.ensureVisible(worldLockedBtn);
  await tester.tap(worldLockedBtn);
  await tester.pumpAndSettle();

  expect(fakeRepo.sentConfigs.last.mode, SpatialAnchorMode.worldLocked);
  expect(
    find.text('Đã chuyển sang chế độ Ghim không gian World-Locked'),
    findsOneWidget,
  );
  expect(tester.takeException(), isNull);
}

/// Hàm hỗ trợ dựng HomeScreen với kho lưu trữ giả lập và tỷ lệ chữ tùy chỉnh.
Future<void> _pumpHomeScreen(
  WidgetTester tester, {
  required MrGatewayRepository repository,
  required SubtitleSessionRepository sessionRepository,
  Size? surfaceSize,
  double textScaleFactor = 1.0,
}) async {
  if (surfaceSize != null) {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  final HistoryRepository historyRepo = HistoryRepositoryImpl(
    localDataSource: HistoryLocalDataSource(
      driver: InMemoryHistoryDatabaseDriver(),
    ),
  );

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
      home: HomeScreen(
        gatewayRepository: repository,
        subtitleSessionRepository: sessionRepository,
        historyRepository: historyRepo,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Kho lưu trữ giả lập gọn nhẹ giúp kiểm thử HomeScreen không mở cổng mạng thật.
class _FakeHomeGatewayRepository implements MrGatewayRepository {
  final StreamController<GatewayStatus> _controller =
      StreamController<GatewayStatus>.broadcast();
  GatewayStatus _status = const GatewayStatus.initial();
  final List<SpatialDisplayConfig> sentConfigs = <SpatialDisplayConfig>[];
  final List<SubtitlePacket> sentPackets = <SubtitlePacket>[];

  @override
  Stream<GatewayStatus> watchStatus() => _controller.stream;

  @override
  GatewayStatus get currentStatus => _status;

  @override
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  }) async {
    _status = GatewayStatus(
      isRunning: true,
      hostIp: '10.182.247.186',
      candidateIps: const <String>['10.182.247.186', '192.168.1.159'],
      port: port,
      connectedClients: 0,
    );
    _controller.add(_status);
    return _status;
  }

  @override
  Future<void> stopServer() async {
    _status = _status.copyWith(isRunning: false, connectedClients: 0);
    _controller.add(_status);
  }

  @override
  Future<void> broadcastSubtitle(SubtitlePacket packet) async {
    sentPackets.add(packet);
  }

  @override
  Future<void> broadcastDisplayConfig(SpatialDisplayConfig config) async {
    sentConfigs.add(config);
  }

  @override
  Future<int?> measurePingRtt() async => 12;

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

/// Kho lưu trữ phiên thu âm và dịch giả lập phục vụ kiểm thử giao diện HomeScreen.
class _FakeHomeSubtitleSessionRepository implements SubtitleSessionRepository {
  final StreamController<SubtitleSessionStatus> _statusController =
      StreamController<SubtitleSessionStatus>.broadcast();
  final StreamController<SpeechChunk> _chunkController =
      StreamController<SpeechChunk>.broadcast();

  SubtitleSessionStatus _status = const SubtitleSessionStatus.initial();

  @override
  Stream<SubtitleSessionStatus> watchStatus() => _statusController.stream;

  @override
  Stream<SpeechChunk> watchSpeechChunks() => _chunkController.stream;

  @override
  SubtitleSessionStatus get currentStatus => _status;

  @override
  Future<bool> prepareOfflineModels() async {
    _status = _status.copyWith(
      phase: SessionPhase.idle,
      areModelsReady: true,
      clearErrorMessage: true,
    );
    _statusController.add(_status);
    return true;
  }

  @override
  Future<void> startListening({required LanguageDirection direction}) async {
    _status = _status.copyWith(
      phase: SessionPhase.listening,
      direction: direction,
      areModelsReady: true,
      clearErrorMessage: true,
    );
    _statusController.add(_status);
  }

  @override
  Future<void> stopListening() async {
    _status = _status.copyWith(
      phase: SessionPhase.idle,
      clearErrorMessage: true,
    );
    _statusController.add(_status);
  }

  @override
  Future<(String translatedText, int latencyMs)> translateText({
    required String sourceText,
    required LanguageDirection direction,
    TranslationEngineMode engineMode = TranslationEngineMode.offlineMlKit,
  }) async {
    _status = _status.copyWith(lastTranslationLatencyMs: 22);
    _statusController.add(_status);
    return ('Bản dịch: $sourceText', 22);
  }

  void emitSpeechChunk(SpeechChunk chunk) {
    if (chunk.isFinal) {
      _status = _status.copyWith(
        completedSentences: _status.completedSentences + 1,
      );
      _statusController.add(_status);
    }
    _chunkController.add(chunk);
  }

  @override
  Future<void> dispose() async {
    await _statusController.close();
    await _chunkController.close();
  }
}
