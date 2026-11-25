import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/usecases/broadcast_subtitle_usecase.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/usecases/start_gateway_usecase.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/usecases/stop_gateway_usecase.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_event.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_state.dart';

/// Khối quản lý trạng thái và điều phối vòng đời trạm phát Gateway.
class GatewayBloc extends Bloc<GatewayEvent, GatewayState> {
  final MrGatewayRepository _repository;
  final StartGatewayUseCase _startGatewayUseCase;
  final StopGatewayUseCase _stopGatewayUseCase;
  final BroadcastSubtitleUseCase _broadcastSubtitleUseCase;
  StreamSubscription<GatewayStatus>? _statusSubscription;

  static const List<_DemoSubtitleSample> _demoSamples = <_DemoSubtitleSample>[
    _DemoSubtitleSample(
      sourceText: 'Hello, welcome to the mixed reality subtitle system.',
      translatedText: 'Xin chào, chào mừng đến với hệ thống phụ đề thực tế hỗn hợp.',
    ),
    _DemoSubtitleSample(
      sourceText: 'The secure WebSocket channel is connected at low latency.',
      translatedText: 'Kênh WebSocket bảo mật đã kết nối với độ trễ thấp.',
    ),
    _DemoSubtitleSample(
      sourceText: 'Bilingual subtitles are synced smoothly to Meta Quest 3.',
      translatedText: 'Phụ đề song ngữ đang đồng bộ mượt mà sang kính Meta Quest 3.',
    ),
  ];

  GatewayBloc({
    required MrGatewayRepository repository,
    StartGatewayUseCase? startGatewayUseCase,
    StopGatewayUseCase? stopGatewayUseCase,
    BroadcastSubtitleUseCase? broadcastSubtitleUseCase,
  })  : _repository = repository,
        _startGatewayUseCase =
            startGatewayUseCase ?? StartGatewayUseCase(repository),
        _stopGatewayUseCase =
            stopGatewayUseCase ?? StopGatewayUseCase(repository),
        _broadcastSubtitleUseCase =
            broadcastSubtitleUseCase ?? BroadcastSubtitleUseCase(repository),
        super(_createInitialState(repository.currentStatus)) {
    _registerEventHandlers();
    _subscribeStatusStream();
  }

  /// Khởi tạo trạng thái ban đầu khớp với trạng thái thực tế của kho lưu trữ.
  static GatewayState _createInitialState(GatewayStatus status) {
    return GatewayState(
      operationState: status.isRunning
          ? GatewayOperationState.running
          : GatewayOperationState.idle,
      gatewayStatus: status,
      sentSubtitleCount: 0,
    );
  }

  /// Đăng ký toàn bộ hàm xử lý cho các sự kiện điều khiển Gateway.
  void _registerEventHandlers() {
    on<GatewayStartRequested>(_onStartRequested);
    on<GatewayStopRequested>(_onStopRequested);
    on<GatewayPingRequested>(_onPingRequested);
    on<GatewayDemoSubtitleSent>(_onDemoSubtitleSent);
    on<GatewayStatusChanged>(_onStatusChanged);
    on<GatewayAnchorModeChanged>(_onAnchorModeChanged);
    on<GatewayRecenterRequested>(_onRecenterRequested);
    on<GatewaySpatialTuningChanged>(_onSpatialTuningChanged);
    on<GatewaySpatialTuningResetRequested>(_onSpatialTuningReset);
  }

  /// Lắng nghe luồng thay đổi trạng thái máy chủ để đồng bộ lên giao diện.
  void _subscribeStatusStream() {
    _statusSubscription = _repository.watchStatus().listen(
      (GatewayStatus status) => add(GatewayStatusChanged(status)),
    );
  }

  /// Xử lý yêu cầu bật trạm phát HTTPS và Secure WebSocket.
  Future<void> _onStartRequested(
    GatewayStartRequested event,
    Emitter<GatewayState> emit,
  ) async {
    emit(state.copyWith(
      operationState: GatewayOperationState.starting,
      clearFeedback: true,
    ));
    try {
      final GatewayStatus status = await _startGatewayUseCase(port: event.port);
      await _repository.broadcastDisplayConfig(
        _buildDisplayConfig(state.anchorMode, recenter: false),
      );
      emit(state.copyWith(
        operationState: GatewayOperationState.running,
        gatewayStatus: status,
        actionFeedback: 'Trạm phát đã sẵn sàng tại ${status.httpsUrl}',
      ));
    } on ServerGatewayFailure catch (failure) {
      _emitOperationFailure(emit, failure.message);
    } catch (error) {
      _emitOperationFailure(emit, 'Lỗi khởi động trạm phát: $error');
    }
  }

  /// Xử lý yêu cầu dừng trạm phát và đặt lại trạng thái an toàn.
  Future<void> _onStopRequested(
    GatewayStopRequested event,
    Emitter<GatewayState> emit,
  ) async {
    emit(state.copyWith(
      operationState: GatewayOperationState.stopping,
      clearFeedback: true,
    ));
    try {
      await _stopGatewayUseCase();
      emit(state.copyWith(
        operationState: GatewayOperationState.idle,
        gatewayStatus: _resolveStoppedStatus(),
        actionFeedback: 'Đã tắt trạm phát an toàn',
      ));
    } on ServerGatewayFailure catch (failure) {
      _emitOperationFailure(emit, failure.message);
    } catch (error) {
      _emitOperationFailure(emit, 'Lỗi tắt trạm phát: $error');
    }
  }

  /// Phát trạng thái lỗi kèm thông báo chi tiết cho giao diện.
  void _emitOperationFailure(Emitter<GatewayState> emit, String message) {
    emit(state.copyWith(
      operationState: GatewayOperationState.failure,
      gatewayStatus: _repository.currentStatus,
      actionFeedback: message,
    ));
  }

  /// Xử lý yêu cầu đo độ trễ khứ hồi Ping RTT tới kính.
  Future<void> _onPingRequested(
    GatewayPingRequested event,
    Emitter<GatewayState> emit,
  ) async {
    try {
      final int? rtt = await _repository.measurePingRtt();
      final String feedback = rtt == null
          ? 'Chưa có thiết bị phản hồi Ping'
          : 'Độ trễ khứ hồi hiện tại là $rtt ms';
      emit(state.copyWith(
        gatewayStatus: _repository.currentStatus,
        actionFeedback: feedback,
      ));
    } on ServerGatewayFailure catch (failure) {
      emit(state.copyWith(actionFeedback: failure.message));
    } catch (error) {
      emit(state.copyWith(actionFeedback: 'Lỗi đo độ trễ Ping: $error'));
    }
  }

  /// Xử lý gửi gói phụ đề song ngữ thử nghiệm luân phiên theo bộ đếm.
  Future<void> _onDemoSubtitleSent(
    GatewayDemoSubtitleSent event,
    Emitter<GatewayState> emit,
  ) async {
    if (!state.gatewayStatus.isRunning) {
      emit(state.copyWith(
        actionFeedback: 'Hãy bật trạm phát trước khi gửi phụ đề thử',
      ));
      return;
    }
    try {
      final SubtitlePacket packet = _buildDemoPacket(state.sentSubtitleCount);
      await _broadcastSubtitleUseCase(packet);
      final int nextCount = state.sentSubtitleCount + 1;
      emit(state.copyWith(
        sentSubtitleCount: nextCount,
        actionFeedback: 'Đã gửi câu phụ đề thử thứ $nextCount sang kính',
      ));
    } on ServerGatewayFailure catch (failure) {
      emit(state.copyWith(actionFeedback: failure.message));
    } catch (error) {
      emit(state.copyWith(actionFeedback: 'Lỗi gửi phụ đề thử: $error'));
    }
  }

  /// Đồng bộ trạng thái Gateway mới nhận từ luồng dữ liệu.
  void _onStatusChanged(
    GatewayStatusChanged event,
    Emitter<GatewayState> emit,
  ) {
    final GatewayOperationState nextOperation = event.status.isRunning
        ? GatewayOperationState.running
        : (event.status.errorMessage != null ||
                state.operationState == GatewayOperationState.failure
            ? GatewayOperationState.failure
            : GatewayOperationState.idle);
    emit(state.copyWith(
      operationState: nextOperation,
      gatewayStatus: event.status,
    ));
  }

  /// Xử lý chuyển đổi chế độ bám mượt LERP hoặc ghim không gian cố định.
  Future<void> _onAnchorModeChanged(
    GatewayAnchorModeChanged event,
    Emitter<GatewayState> emit,
  ) async {
    try {
      final SpatialDisplayConfig config = _buildDisplayConfig(
        event.mode,
        recenter: false,
      );
      await _repository.broadcastDisplayConfig(config);
      final String feedback = event.mode == SpatialAnchorMode.smoothLerp
          ? 'Đã chuyển sang chế độ Bám mượt LERP'
          : 'Đã chuyển sang chế độ Ghim không gian World-Locked';
      emit(state.copyWith(
        anchorMode: event.mode,
        actionFeedback: feedback,
      ));
    } on ServerGatewayFailure catch (failure) {
      emit(state.copyWith(actionFeedback: failure.message));
    } catch (error) {
      emit(state.copyWith(actionFeedback: 'Lỗi đổi chế độ không gian: $error'));
    }
  }

  /// Xử lý yêu cầu đặt lại bảng phụ đề về ngay trước tầm nhìn trên kính.
  Future<void> _onRecenterRequested(
    GatewayRecenterRequested event,
    Emitter<GatewayState> emit,
  ) async {
    if (!state.gatewayStatus.isRunning) {
      emit(state.copyWith(
        actionFeedback: 'Hãy bật trạm phát trước khi đặt lại tâm nhìn',
      ));
      return;
    }
    try {
      final SpatialDisplayConfig config = _buildDisplayConfig(
        state.anchorMode,
        recenter: true,
      );
      await _repository.broadcastDisplayConfig(config);
      emit(state.copyWith(
        actionFeedback: 'Đã gửi lệnh đặt lại tâm nhìn sang kính',
      ));
    } on ServerGatewayFailure catch (failure) {
      emit(state.copyWith(actionFeedback: failure.message));
    } catch (error) {
      emit(state.copyWith(actionFeedback: 'Lỗi đặt lại tâm nhìn: $error'));
    }
  }

  /// Xử lý điều chỉnh cỡ chữ, độ cao tầm nhìn và độ mượt LERP từ xa.
  Future<void> _onSpatialTuningChanged(
    GatewaySpatialTuningChanged event,
    Emitter<GatewayState> emit,
  ) async {
    final double nextFontScale = (event.fontScale ?? state.fontScale).clamp(
      AppConstants.minFontScale,
      AppConstants.maxFontScale,
    );
    final double nextVerticalOffset =
        (event.verticalOffsetMeters ?? state.verticalOffsetMeters).clamp(
          AppConstants.minVerticalOffsetM,
          AppConstants.maxVerticalOffsetM,
        );
    final double nextLerpFactor = (event.lerpFactor ?? state.lerpFactor).clamp(
      AppConstants.minLerpFactor,
      AppConstants.maxLerpFactor,
    );
    emit(state.copyWith(
      fontScale: nextFontScale,
      verticalOffsetMeters: nextVerticalOffset,
      lerpFactor: nextLerpFactor,
    ));
    await _broadcastCurrentTuningIfRunning(
      emit,
      fontScale: nextFontScale,
      verticalOffsetMeters: nextVerticalOffset,
      lerpFactor: nextLerpFactor,
    );
  }

  /// Khôi phục các thông số hiển thị không gian 3D về giá trị mặc định.
  Future<void> _onSpatialTuningReset(
    GatewaySpatialTuningResetRequested event,
    Emitter<GatewayState> emit,
  ) async {
    emit(state.copyWith(
      fontScale: AppConstants.defaultFontScale,
      verticalOffsetMeters: AppConstants.defaultVerticalOffsetM,
      lerpFactor: AppConstants.defaultLerpFactor,
      actionFeedback: 'Đã khôi phục cỡ chữ và vị trí mặc định',
    ));
    await _broadcastCurrentTuningIfRunning(
      emit,
      fontScale: AppConstants.defaultFontScale,
      verticalOffsetMeters: AppConstants.defaultVerticalOffsetM,
      lerpFactor: AppConstants.defaultLerpFactor,
    );
  }

  /// Gửi cấu hình hiển thị hiện tại sang kính nếu trạm phát đang hoạt động.
  Future<void> _broadcastCurrentTuningIfRunning(
    Emitter<GatewayState> emit, {
    required double fontScale,
    required double verticalOffsetMeters,
    required double lerpFactor,
  }) async {
    if (!state.gatewayStatus.isRunning) {
      return;
    }
    try {
      final SpatialDisplayConfig config = _buildDisplayConfig(
        state.anchorMode,
        recenter: false,
        fontScale: fontScale,
        verticalOffsetMeters: verticalOffsetMeters,
        lerpFactor: lerpFactor,
      );
      await _repository.broadcastDisplayConfig(config);
    } on ServerGatewayFailure catch (failure) {
      emit(state.copyWith(actionFeedback: failure.message));
    } catch (error) {
      emit(state.copyWith(actionFeedback: 'Lỗi đồng bộ cấu hình 3D: $error'));
    }
  }

  /// Tạo gói cấu hình hiển thị không gian 3D kèm dấu thời gian hiện tại.
  SpatialDisplayConfig _buildDisplayConfig(
    SpatialAnchorMode mode, {
    required bool recenter,
    double? fontScale,
    double? verticalOffsetMeters,
    double? lerpFactor,
  }) {
    return SpatialDisplayConfig(
      mode: mode,
      lerpFactor: lerpFactor ?? state.lerpFactor,
      recenter: recenter,
      fontScale: fontScale ?? state.fontScale,
      verticalOffsetMeters: verticalOffsetMeters ?? state.verticalOffsetMeters,
      sentAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Xác định trạng thái sau khi tắt máy chủ nhưng vẫn giữ IP vừa phát.
  GatewayStatus _resolveStoppedStatus() {
    final GatewayStatus current = _repository.currentStatus;
    if (!current.isRunning) {
      return current;
    }
    return const GatewayStatus.initial().copyWith(
      hostIp: state.gatewayStatus.hostIp,
    );
  }

  /// Tạo gói phụ đề mẫu song ngữ dựa trên số thứ tự đã gửi.
  SubtitlePacket _buildDemoPacket(int currentCount) {
    final _DemoSubtitleSample sample =
        _demoSamples[currentCount % _demoSamples.length];
    return SubtitlePacket(
      sequenceId: currentCount + 1,
      sourceText: sample.sourceText,
      translatedText: sample.translatedText,
      isFinal: true,
      sentAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> close() async {
    await _statusSubscription?.cancel();
    await _repository.dispose();
    return super.close();
  }
}

/// Cấu trúc lưu trữ cặp câu phụ đề mẫu song ngữ phục vụ kiểm thử nhanh.
class _DemoSubtitleSample {
  final String sourceText;
  final String translatedText;

  const _DemoSubtitleSample({
    required this.sourceText,
    required this.translatedText,
  });
}
