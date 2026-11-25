import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_event.dart';

void main() {
  late _FakeSubtitleSessionRepository sessionRepo;
  late _FakeGatewayRepository gatewayRepo;
  late SubtitleSessionBloc bloc;

  setUp(() {
    sessionRepo = _FakeSubtitleSessionRepository();
    gatewayRepo = _FakeGatewayRepository();
    bloc = SubtitleSessionBloc(
      sessionRepository: sessionRepo,
      gatewayRepository: gatewayRepo,
    );
  });

  tearDown(() async {
    await bloc.close();
  });

  test('SubtitleModelsCheckRequested kiểm tra và cập nhật trạng thái gói Offline', () async {
    bloc.add(const SubtitleModelsCheckRequested());
    await _pumpEvents();

    expect(sessionRepo.prepareModelsCount, 1);
    expect(bloc.state.sessionStatus.areModelsReady, true);
    expect(bloc.state.sessionStatus.phase, SessionPhase.idle);
    expect(
      bloc.state.feedbackMessage,
      'Gói dịch Offline Anh - Việt đã sẵn sàng',
    );
  });

  test('Bắt đầu nghe, nhận SpeechChunk, tự động dịch và phát SubtitlePacket lên kính', () async {
    bloc.add(const SubtitleSessionStartRequested());
    await _pumpEvents();

    expect(sessionRepo.prepareModelsCount, 1);
    expect(bloc.state.sessionStatus.phase, SessionPhase.listening);

    sessionRepo.emitSpeechChunk(
      const SpeechChunk(text: 'Hello glasses', isFinal: true, timestampMs: 1000),
    );
    await _pumpEvents();

    expect(bloc.state.sentToGlassCount, 1);
    expect(bloc.state.currentSubtitle?.sourceText, 'Hello glasses');
    expect(bloc.state.currentSubtitle?.translatedText, 'VI:Hello glasses');
    expect(bloc.state.currentSubtitle?.isFinal, true);
    expect(gatewayRepo.sentPackets.length, 1);
    expect(gatewayRepo.sentPackets.first.translatedText, 'VI:Hello glasses');
    expect(bloc.state.sessionStatus.lastTranslationLatencyMs, 18);
  });

  test('SubtitleDirectionToggled khi đang nghe tự động dừng và nghe lại hướng mới', () async {
    bloc.add(const SubtitleSessionStartRequested());
    await _pumpEvents();
    sessionRepo.startedDirections.clear();

    bloc.add(const SubtitleDirectionToggled());
    await _pumpEvents();

    expect(sessionRepo.stopCount, 1);
    expect(sessionRepo.startedDirections, <LanguageDirection>[
      LanguageDirection.viToEn,
    ]);
    expect(bloc.state.sessionStatus.direction, LanguageDirection.viToEn);
    expect(bloc.state.sessionStatus.phase, SessionPhase.listening);
  });

  test('Đóng SubtitleSessionBloc giải phóng sessionRepository nhưng không đóng gatewayRepository', () async {
    bloc.add(const SubtitleSessionStartRequested());
    await _pumpEvents();

    bloc.add(const SubtitleSessionStopRequested());
    await _pumpEvents();
    expect(bloc.state.sessionStatus.phase, SessionPhase.idle);

    await bloc.close();
    expect(sessionRepo.isDisposed, true);
    expect(gatewayRepo.isDisposed, false);
  });

  test('Chống bấm đúp SubtitleSessionStartRequested liên tiếp khi đang khởi động', () async {
    sessionRepo.startListeningDelay = const Duration(milliseconds: 40);
    bloc.add(const SubtitleSessionStartRequested());
    bloc.add(const SubtitleSessionStartRequested());
    await Future<void>.delayed(const Duration(milliseconds: 90));

    expect(sessionRepo.startedDirections.length, 1);
    expect(sessionRepo.prepareModelsCount, 1);
    expect(bloc.state.sessionStatus.phase, SessionPhase.listening);
  });

  test('SubtitleEngineModeToggled chuyển sang Cloud bỏ qua tải Offline và tự lưu lịch sử', () async {
    final HistoryRepositoryImpl historyRepo = HistoryRepositoryImpl(
      localDataSource: HistoryLocalDataSource(driver: InMemoryHistoryDatabaseDriver()),
    );
    final SubtitleSessionBloc cloudBloc = SubtitleSessionBloc(
      sessionRepository: sessionRepo,
      gatewayRepository: gatewayRepo,
      historyRepository: historyRepo,
    );
    cloudBloc.add(const SubtitleEngineModeToggled());
    await _pumpEvents();
    expect(cloudBloc.state.sessionStatus.engineMode, TranslationEngineMode.cloudRestApi);
    cloudBloc.add(const SubtitleSessionStartRequested());
    await _pumpEvents();
    expect(sessionRepo.prepareModelsCount, 0);
    sessionRepo.emitSpeechChunk(
      const SpeechChunk(text: 'Cloud test', isFinal: true, timestampMs: 2000),
    );
    await _pumpEvents();
    final List<SubtitleHistoryRecord> records = await historyRepo.getRecords();
    expect(records.length, 1);
    expect(records.first.engineMode, TranslationEngineMode.cloudRestApi);
    await cloudBloc.close();
    await historyRepo.dispose();
  });
}

Future<void> _pumpEvents() async {
  await Future<void>.delayed(const Duration(milliseconds: 25));
}

/// Kho lưu trữ phiên phụ đề giả lập phục vụ kiểm thử đơn vị SubtitleSessionBloc.
class _FakeSubtitleSessionRepository implements SubtitleSessionRepository {
  final StreamController<SubtitleSessionStatus> _statusController =
      StreamController<SubtitleSessionStatus>.broadcast();
  final StreamController<SpeechChunk> _chunkController =
      StreamController<SpeechChunk>.broadcast();

  SubtitleSessionStatus _status = const SubtitleSessionStatus.initial();
  int prepareModelsCount = 0;
  int stopCount = 0;
  bool isDisposed = false;
  Duration? startListeningDelay;
  final List<LanguageDirection> startedDirections = <LanguageDirection>[];

  @override
  Stream<SubtitleSessionStatus> watchStatus() => _statusController.stream;

  @override
  Stream<SpeechChunk> watchSpeechChunks() => _chunkController.stream;

  @override
  SubtitleSessionStatus get currentStatus => _status;

  @override
  Future<bool> prepareOfflineModels() async {
    prepareModelsCount++;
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
    final Duration? delay = startListeningDelay;
    if (delay != null) {
      await Future<void>.delayed(delay);
    }
    startedDirections.add(direction);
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
    stopCount++;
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
    final String prefix = direction == LanguageDirection.enToVi ? 'VI' : 'EN';
    _status = _status.copyWith(lastTranslationLatencyMs: 18);
    _statusController.add(_status);
    return ('$prefix:$sourceText', 18);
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
    isDisposed = true;
    await _statusController.close();
    await _chunkController.close();
  }
}

/// Kho lưu trữ Gateway giả lập giúp kiểm chứng gói SubtitlePacket gửi sang kính.
class _FakeGatewayRepository implements MrGatewayRepository {
  final StreamController<GatewayStatus> _controller =
      StreamController<GatewayStatus>.broadcast();
  final GatewayStatus _status = const GatewayStatus.initial();
  final List<SubtitlePacket> sentPackets = <SubtitlePacket>[];
  bool isDisposed = false;

  @override
  Stream<GatewayStatus> watchStatus() => _controller.stream;

  @override
  GatewayStatus get currentStatus => _status;

  @override
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  }) async => _status;

  @override
  Future<void> stopServer() async {}

  @override
  Future<void> broadcastSubtitle(SubtitlePacket packet) async {
    sentPackets.add(packet);
  }

  @override
  Future<void> broadcastDisplayConfig(SpatialDisplayConfig config) async {}

  @override
  Future<int?> measurePingRtt() async => 10;

  @override
  Future<void> dispose() async {
    isDisposed = true;
    await _controller.close();
  }
}
