import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_event.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_state.dart';

void main() {
  late _FakeGatewayRepository repository;
  late GatewayBloc bloc;

  setUp(() {
    repository = _FakeGatewayRepository();
    bloc = GatewayBloc(repository: repository);
  });

  tearDown(() async {
    await bloc.close();
  });

  test('Bật trạm phát thành công phát trạng thái starting rồi running', () async {
    final List<GatewayState> emitted = <GatewayState>[];
    final StreamSubscription<GatewayState> sub = bloc.stream.listen(emitted.add);

    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();
    await sub.cancel();

    expect(emitted.length, greaterThanOrEqualTo(2));
    expect(emitted.first.operationState, GatewayOperationState.starting);
    expect(emitted.last.operationState, GatewayOperationState.running);
    expect(emitted.last.gatewayStatus.isRunning, true);
    expect(
      emitted.last.actionFeedback,
      'Trạm phát đã sẵn sàng tại https://192.168.43.1:8443',
    );
  });

  test('Bật trạm phát gặp ServerGatewayFailure phát trạng thái failure', () async {
    repository.shouldFailStart = true;
    final List<GatewayState> emitted = <GatewayState>[];
    final StreamSubscription<GatewayState> sub = bloc.stream.listen(emitted.add);

    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();
    await sub.cancel();

    expect(emitted.first.operationState, GatewayOperationState.starting);
    expect(emitted.last.operationState, GatewayOperationState.failure);
    expect(emitted.last.actionFeedback, 'Cổng 8443 đang bận');
  });

  test('Gửi phụ đề mẫu khi đang tắt báo nhắc nhở và không tăng bộ đếm', () async {
    bloc.add(const GatewayDemoSubtitleSent());
    await _pumpEventQueue();

    expect(bloc.state.sentSubtitleCount, 0);
    expect(
      bloc.state.actionFeedback,
      'Hãy bật trạm phát trước khi gửi phụ đề thử',
    );
    expect(repository.sentPackets, isEmpty);
  });

  test('Gửi phụ đề mẫu khi đang chạy tăng sentSubtitleCount và phát gói tin', () async {
    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();

    bloc.add(const GatewayDemoSubtitleSent());
    await _pumpEventQueue();

    expect(bloc.state.sentSubtitleCount, 1);
    expect(repository.sentPackets.length, 1);
    expect(repository.sentPackets.first.sequenceId, 1);
    expect(
      bloc.state.actionFeedback,
      'Đã gửi câu phụ đề thử thứ 1 sang kính',
    );
  });

  test('Đo Ping RTT cập nhật thông báo phù hợp khi có hoặc chưa có phản hồi', () async {
    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();

    repository.nextRttMs = null;
    bloc.add(const GatewayPingRequested());
    await _pumpEventQueue();
    expect(bloc.state.actionFeedback, 'Chưa có thiết bị phản hồi Ping');

    repository.nextRttMs = 14;
    bloc.add(const GatewayPingRequested());
    await _pumpEventQueue();
    expect(bloc.state.actionFeedback, 'Độ trễ khứ hồi hiện tại là 14 ms');
    expect(bloc.state.gatewayStatus.lastRttMs, 14);
  });

  test('Tắt trạm phát chuyển trạng thái về idle và thông báo an toàn', () async {
    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();

    bloc.add(const GatewayStopRequested());
    await _pumpEventQueue();

    expect(bloc.state.operationState, GatewayOperationState.idle);
    expect(bloc.state.gatewayStatus.isRunning, false);
    expect(bloc.state.actionFeedback, 'Đã tắt trạm phát an toàn');
  });

  test('GatewayAnchorModeChanged cập nhật anchorMode và phát cấu hình sang kính', () async {
    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();
    repository.sentConfigs.clear();

    bloc.add(const GatewayAnchorModeChanged(SpatialAnchorMode.worldLocked));
    await _pumpEventQueue();

    expect(bloc.state.anchorMode, SpatialAnchorMode.worldLocked);
    expect(
      bloc.state.actionFeedback,
      'Đã chuyển sang chế độ Ghim không gian World-Locked',
    );
    expect(repository.sentConfigs.length, 1);
    expect(repository.sentConfigs.first.mode, SpatialAnchorMode.worldLocked);
    expect(repository.sentConfigs.first.recenter, false);
  });

  test('GatewayRecenterRequested nhắc bật trạm khi tắt và gửi lệnh khi đang chạy', () async {
    bloc.add(const GatewayRecenterRequested());
    await _pumpEventQueue();
    expect(
      bloc.state.actionFeedback,
      'Hãy bật trạm phát trước khi đặt lại tâm nhìn',
    );
    expect(repository.sentConfigs, isEmpty);

    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();
    repository.sentConfigs.clear();

    bloc.add(const GatewayRecenterRequested());
    await _pumpEventQueue();
    expect(
      bloc.state.actionFeedback,
      'Đã gửi lệnh đặt lại tâm nhìn sang kính',
    );
    expect(repository.sentConfigs.length, 1);
    expect(repository.sentConfigs.first.recenter, true);
  });

  test('GatewaySpatialTuningChanged cập nhật state tức thì và gửi khi đang chạy', () async {
    bloc.add(
      const GatewaySpatialTuningChanged(
        fontScale: 1.25,
        verticalOffsetMeters: -0.04,
        lerpFactor: 0.14,
      ),
    );
    await _pumpEventQueue();
    expect(bloc.state.fontScale, 1.25);
    expect(repository.sentConfigs, isEmpty);

    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();
    repository.sentConfigs.clear();

    bloc.add(const GatewaySpatialTuningChanged(fontScale: 1.35));
    await _pumpEventQueue();
    expect(repository.sentConfigs.length, 1);
    expect(repository.sentConfigs.first.fontScale, 1.35);
  });

  test('GatewaySpatialTuningResetRequested khôi phục mặc định và phát sang kính', () async {
    bloc.add(const GatewayStartRequested());
    await _pumpEventQueue();
    bloc.add(const GatewaySpatialTuningChanged(fontScale: 1.35));
    await _pumpEventQueue();
    repository.sentConfigs.clear();

    bloc.add(const GatewaySpatialTuningResetRequested());
    await _pumpEventQueue();
    expect(bloc.state.fontScale, AppConstants.defaultFontScale);
    expect(bloc.state.verticalOffsetMeters, AppConstants.defaultVerticalOffsetM);
    expect(bloc.state.lerpFactor, AppConstants.defaultLerpFactor);
    expect(repository.sentConfigs.length, 1);
    expect(repository.sentConfigs.last.fontScale, AppConstants.defaultFontScale);
  });
}

/// Chờ vòng lặp sự kiện hoàn tất các tác vụ bất đồng bộ ngắn trong kiểm thử.
Future<void> _pumpEventQueue() async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
}

/// Kho lưu trữ giả lập phục vụ kiểm thử đơn vị cho GatewayBloc.
class _FakeGatewayRepository implements MrGatewayRepository {
  final StreamController<GatewayStatus> _controller =
      StreamController<GatewayStatus>.broadcast();
  GatewayStatus _status = const GatewayStatus.initial();
  final List<SubtitlePacket> sentPackets = <SubtitlePacket>[];
  final List<SpatialDisplayConfig> sentConfigs = <SpatialDisplayConfig>[];
  bool shouldFailStart = false;
  int? nextRttMs;

  @override
  Stream<GatewayStatus> watchStatus() => _controller.stream;

  @override
  GatewayStatus get currentStatus => _status;

  @override
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  }) async {
    if (shouldFailStart) {
      throw const ServerGatewayFailure('Cổng 8443 đang bận');
    }
    _status = GatewayStatus(
      isRunning: true,
      hostIp: '192.168.43.1',
      port: port,
      connectedClients: 0,
    );
    _controller.add(_status);
    return _status;
  }

  @override
  Future<void> stopServer() async {
    _status = _status.copyWith(
      isRunning: false,
      connectedClients: 0,
      clearLastRtt: true,
    );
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
  Future<int?> measurePingRtt() async {
    if (nextRttMs != null) {
      _status = _status.copyWith(lastRttMs: nextRttMs);
      _controller.add(_status);
    }
    return nextRttMs;
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
