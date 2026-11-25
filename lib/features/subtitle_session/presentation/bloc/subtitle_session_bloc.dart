import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/core/utils/translation_throttle.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/usecases/save_history_record_usecase.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/usecases/broadcast_subtitle_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/bilingual_subtitle.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/usecases/prepare_offline_models_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/usecases/start_subtitle_session_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/usecases/stop_subtitle_session_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/usecases/translate_live_chunk_usecase.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_event.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_state.dart';

/// Khối quản lý trạng thái điều phối thu âm, dịch Offline và phát phụ đề lên kính.
class SubtitleSessionBloc
    extends Bloc<SubtitleSessionEvent, SubtitleSessionState> {
  final SubtitleSessionRepository _sessionRepository;
  final PrepareOfflineModelsUseCase _prepareOfflineModelsUseCase;
  final StartSubtitleSessionUseCase _startSessionUseCase;
  final StopSubtitleSessionUseCase _stopSessionUseCase;
  final TranslateLiveChunkUseCase _translateLiveChunkUseCase;
  final BroadcastSubtitleUseCase _broadcastSubtitleUseCase;
  final SaveHistoryRecordUseCase? _saveHistoryRecordUseCase;
  final TranslationThrottle _throttle;

  StreamSubscription<SubtitleSessionStatus>? _statusSubscription;
  StreamSubscription<SpeechChunk>? _chunkSubscription;
  int _sequenceCounter = 0;
  bool _isStartingSession = false;

  SubtitleSessionBloc({
    required SubtitleSessionRepository sessionRepository,
    required MrGatewayRepository gatewayRepository,
    HistoryRepository? historyRepository,
    TranslationThrottle? throttle,
  }) : _sessionRepository = sessionRepository,
       _prepareOfflineModelsUseCase = PrepareOfflineModelsUseCase(
         sessionRepository,
       ),
       _startSessionUseCase = StartSubtitleSessionUseCase(sessionRepository),
       _stopSessionUseCase = StopSubtitleSessionUseCase(sessionRepository),
       _translateLiveChunkUseCase = TranslateLiveChunkUseCase(
         sessionRepository,
       ),
       _broadcastSubtitleUseCase = BroadcastSubtitleUseCase(gatewayRepository),
       _saveHistoryRecordUseCase = historyRepository == null
           ? null
           : SaveHistoryRecordUseCase(historyRepository),
       _throttle = throttle ?? TranslationThrottle(),
       super(SubtitleSessionState(sessionStatus: sessionRepository.currentStatus)) {
    _registerEventHandlers();
    _subscribeStreams();
  }

  /// Đăng ký các hàm xử lý sự kiện cho vòng đời phiên phụ đề trực tiếp.
  void _registerEventHandlers() {
    on<SubtitleModelsCheckRequested>(_onModelsCheckRequested);
    on<SubtitleSessionStartRequested>(_onStartRequested);
    on<SubtitleSessionStopRequested>(_onStopRequested);
    on<SubtitleDirectionToggled>(_onDirectionToggled);
    on<SubtitleEngineModeToggled>(_onEngineModeToggled);
    on<SubtitleSpeechChunkReceived>(_onSpeechChunkReceived);
    on<SubtitleThrottledTranslateRequested>(_onThrottledTranslateRequested);
    on<SubtitleStatusChanged>(_onStatusChanged);
  }

  /// Đăng ký lắng nghe luồng trạng thái và luồng đoạn lời nói từ kho lưu trữ.
  void _subscribeStreams() {
    _statusSubscription = _sessionRepository.watchStatus().listen(
      (SubtitleSessionStatus status) => add(SubtitleStatusChanged(status)),
    );
    _chunkSubscription = _sessionRepository.watchSpeechChunks().listen(
      (SpeechChunk chunk) => add(SubtitleSpeechChunkReceived(chunk)),
    );
  }

  /// Kiểm tra và tải trước các gói mô hình dịch Offline Anh - Việt.
  Future<void> _onModelsCheckRequested(
    SubtitleModelsCheckRequested event,
    Emitter<SubtitleSessionState> emit,
  ) async {
    emit(_buildPreparingState());
    try {
      final bool ready = await _prepareOfflineModelsUseCase();
      emit(_buildModelsCheckedState(ready));
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi kiểm tra gói dịch Offline: $error');
    }
  }

  /// Bắt đầu phiên nghe giọng nói và đảm bảo mô hình dịch đã sẵn sàng.
  Future<void> _onStartRequested(
    SubtitleSessionStartRequested event,
    Emitter<SubtitleSessionState> emit,
  ) async {
    if (_isStartingSession) {
      return;
    }
    _isStartingSession = true;
    try {
      final bool modelsReady = await _ensureModelsBeforeStart(emit);
      if (!modelsReady) {
        return;
      }
      emit(_buildStartingMicState());
      await _startSessionUseCase(direction: state.sessionStatus.direction);
      _emitListeningStarted(emit);
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi khởi động phiên thu âm: $error');
    } finally {
      _isStartingSession = false;
    }
  }

  Future<bool> _ensureModelsBeforeStart(
    Emitter<SubtitleSessionState> emit,
  ) async {
    if (state.sessionStatus.engineMode != TranslationEngineMode.offlineMlKit) {
      return true;
    }
    if (state.sessionStatus.areModelsReady) {
      return true;
    }
    emit(_buildPreparingState());
    final bool ready = await _prepareOfflineModelsUseCase();
    if (!ready) {
      _emitFailure(emit, 'Không thể tải đầy đủ gói dịch Offline');
      return false;
    }
    return true;
  }

  /// Dừng phiên nghe hiện tại và đặt lại bộ điều tiết dịch thuật.
  Future<void> _onStopRequested(
    SubtitleSessionStopRequested event,
    Emitter<SubtitleSessionState> emit,
  ) async {
    _throttle.reset();
    try {
      await _stopSessionUseCase();
      emit(
        state.copyWith(
          sessionStatus: _sessionRepository.currentStatus.copyWith(
            phase: SessionPhase.idle,
            direction: state.sessionStatus.direction,
            engineMode: state.sessionStatus.engineMode,
            clearErrorMessage: true,
          ),
          feedbackMessage: 'Đã dừng phiên thu âm',
        ),
      );
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi dừng phiên thu âm: $error');
    }
  }

  /// Đảo chiều dịch song ngữ và tự khởi động lại phiên nghe nếu đang chạy.
  Future<void> _onDirectionToggled(
    SubtitleDirectionToggled event,
    Emitter<SubtitleSessionState> emit,
  ) async {
    final LanguageDirection nextDirection = state.sessionStatus.direction.reversed;
    final bool wasActive = _isActivePhase(state.sessionStatus.phase);
    _throttle.reset();
    try {
      if (wasActive) {
        await _stopSessionUseCase();
        await _startSessionUseCase(direction: nextDirection);
      }
      _emitDirectionUpdated(emit, nextDirection, wasActive);
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi đổi chiều ngôn ngữ: $error');
    }
  }

  /// Chuyển đổi qua lại giữa bộ dịch Offline ML Kit và Cloud REST API.
  void _onEngineModeToggled(
    SubtitleEngineModeToggled event,
    Emitter<SubtitleSessionState> emit,
  ) {
    final TranslationEngineMode nextMode =
        state.sessionStatus.engineMode.reversed;
    emit(
      state.copyWith(
        sessionStatus: state.sessionStatus.copyWith(
          engineMode: nextMode,
          clearErrorMessage: true,
        ),
        feedbackMessage: 'Đã chuyển bộ dịch: ${nextMode.displayLabel}',
      ),
    );
  }

  /// Đưa đoạn lời nói mới nhận qua bộ điều tiết Throttle 150ms.
  void _onSpeechChunkReceived(
    SubtitleSpeechChunkReceived event,
    Emitter<SubtitleSessionState> emit,
  ) {
    _throttle.schedule(
      text: event.chunk.text,
      isFinal: event.chunk.isFinal,
      onInvoke: (String text, bool isFinal) => add(
        SubtitleThrottledTranslateRequested(text: text, isFinal: isFinal),
      ),
    );
  }

  /// Dịch văn bản qua bộ dịch đang chọn và phát gói phụ đề sang kính.
  Future<void> _onThrottledTranslateRequested(
    SubtitleThrottledTranslateRequested event,
    Emitter<SubtitleSessionState> emit,
  ) async {
    final String trimmed = event.text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    try {
      final LanguageDirection direction = state.sessionStatus.direction;
      final TranslationEngineMode engineMode = state.sessionStatus.engineMode;
      final (String translatedText, int latencyMs) =
          await _translateLiveChunkUseCase(
            sourceText: trimmed,
            direction: direction,
            engineMode: engineMode,
          );
      await _broadcastAndEmitSubtitle(
        emit,
        sourceText: trimmed,
        translatedText: translatedText,
        isFinal: event.isFinal,
        direction: direction,
        engineMode: engineMode,
        latencyMs: latencyMs,
      );
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi dịch hoặc phát phụ đề: $error');
    }
  }

  /// Đồng bộ trạng thái mới từ kho lưu trữ nhưng bảo toàn chiều và bộ dịch.
  void _onStatusChanged(
    SubtitleStatusChanged event,
    Emitter<SubtitleSessionState> emit,
  ) {
    final bool staleIdleDuringStart =
        event.status.phase == SessionPhase.idle &&
        (_isStartingSession ||
            _isActivePhase(_sessionRepository.currentStatus.phase));
    if (staleIdleDuringStart) {
      return;
    }
    final bool keepLocalDirection = !_isActivePhase(event.status.phase);
    final SubtitleSessionStatus mergedStatus = event.status.copyWith(
      direction: keepLocalDirection
          ? state.sessionStatus.direction
          : event.status.direction,
      engineMode: state.sessionStatus.engineMode,
      lastTranslationLatencyMs:
          event.status.lastTranslationLatencyMs ??
          state.sessionStatus.lastTranslationLatencyMs,
    );
    emit(state.copyWith(sessionStatus: mergedStatus));
  }

  Future<void> _broadcastAndEmitSubtitle(
    Emitter<SubtitleSessionState> emit, {
    required String sourceText,
    required String translatedText,
    required bool isFinal,
    required LanguageDirection direction,
    required TranslationEngineMode engineMode,
    required int latencyMs,
  }) async {
    _sequenceCounter++;
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final BilingualSubtitle subtitle = _buildSubtitleEntity(
      sourceText: sourceText,
      translatedText: translatedText,
      isFinal: isFinal,
      direction: direction,
      engineMode: engineMode,
      latencyMs: latencyMs,
      nowMs: nowMs,
    );
    await _broadcastSubtitleUseCase(_buildSubtitlePacket(subtitle, nowMs));
    emit(_buildSubtitleEmittedState(subtitle, latencyMs));
    if (isFinal) {
      await _persistFinalRecord(subtitle);
    }
  }

  SubtitleSessionState _buildSubtitleEmittedState(
    BilingualSubtitle subtitle,
    int latencyMs,
  ) {
    return state.copyWith(
      currentSubtitle: subtitle,
      sentToGlassCount: state.sentToGlassCount + 1,
      sessionStatus: state.sessionStatus.copyWith(
        lastTranslationLatencyMs: latencyMs,
      ),
    );
  }

  /// Lưu câu phụ đề đã chốt vào lịch sử SQLite mà không làm gián đoạn luồng live.
  Future<void> _persistFinalRecord(BilingualSubtitle subtitle) async {
    final SaveHistoryRecordUseCase? saveHistory = _saveHistoryRecordUseCase;
    if (saveHistory == null) {
      return;
    }
    try {
      await saveHistory(
        SubtitleHistoryRecord(
          sourceText: subtitle.sourceText,
          translatedText: subtitle.translatedText,
          direction: subtitle.direction,
          engineMode: subtitle.engineMode,
          translationLatencyMs: subtitle.translationLatencyMs,
          createdAtMs: subtitle.updatedAtMs,
        ),
      );
    } on Object {
      // Bỏ qua lỗi ghi đĩa tức thời để luồng hiển thị phụ đề trực tiếp không gián đoạn.
    }
  }

  BilingualSubtitle _buildSubtitleEntity({
    required String sourceText,
    required String translatedText,
    required bool isFinal,
    required LanguageDirection direction,
    required TranslationEngineMode engineMode,
    required int latencyMs,
    required int nowMs,
  }) {
    return BilingualSubtitle(
      sequenceId: _sequenceCounter,
      sourceText: sourceText,
      translatedText: translatedText,
      isFinal: isFinal,
      direction: direction,
      engineMode: engineMode,
      translationLatencyMs: latencyMs,
      updatedAtMs: nowMs,
    );
  }

  SubtitlePacket _buildSubtitlePacket(BilingualSubtitle subtitle, int nowMs) {
    return SubtitlePacket(
      sequenceId: subtitle.sequenceId,
      sourceText: subtitle.sourceText,
      translatedText: subtitle.translatedText,
      isFinal: subtitle.isFinal,
      sentAtEpochMs: nowMs,
    );
  }

  SubtitleSessionState _buildPreparingState() {
    return state.copyWith(
      sessionStatus: state.sessionStatus.copyWith(
        phase: SessionPhase.preparingModels,
        clearErrorMessage: true,
      ),
      clearFeedback: true,
    );
  }

  SubtitleSessionState _buildStartingMicState() {
    final bool keepReady =
        state.sessionStatus.engineMode == TranslationEngineMode.offlineMlKit
        ? true
        : state.sessionStatus.areModelsReady;
    return state.copyWith(
      sessionStatus: state.sessionStatus.copyWith(
        areModelsReady: keepReady,
        clearErrorMessage: true,
      ),
      feedbackMessage: 'Đang khởi động micro nhận dạng giọng nói',
    );
  }

  SubtitleSessionState _buildModelsCheckedState(bool ready) {
    final SubtitleSessionStatus repoStatus = _sessionRepository.currentStatus;
    final SessionPhase nextPhase =
        repoStatus.phase == SessionPhase.preparingModels
        ? SessionPhase.idle
        : repoStatus.phase;
    return state.copyWith(
      sessionStatus: repoStatus.copyWith(
        phase: nextPhase,
        areModelsReady: ready,
        direction: state.sessionStatus.direction,
        engineMode: state.sessionStatus.engineMode,
        clearErrorMessage: true,
      ),
      feedbackMessage: ready
          ? 'Gói dịch Offline Anh - Việt đã sẵn sàng'
          : 'Chưa thể tải đầy đủ gói dịch Offline',
    );
  }

  void _emitListeningStarted(Emitter<SubtitleSessionState> emit) {
    final bool keepReady =
        state.sessionStatus.engineMode == TranslationEngineMode.offlineMlKit
        ? true
        : state.sessionStatus.areModelsReady;
    emit(
      state.copyWith(
        sessionStatus: _sessionRepository.currentStatus.copyWith(
          phase: SessionPhase.listening,
          areModelsReady: keepReady,
          direction: state.sessionStatus.direction,
          engineMode: state.sessionStatus.engineMode,
          clearErrorMessage: true,
        ),
        feedbackMessage: 'Đang thu âm và dịch song ngữ trực tiếp',
      ),
    );
  }

  void _emitDirectionUpdated(
    Emitter<SubtitleSessionState> emit,
    LanguageDirection nextDirection,
    bool wasActive,
  ) {
    emit(
      state.copyWith(
        sessionStatus: state.sessionStatus.copyWith(
          direction: nextDirection,
          engineMode: state.sessionStatus.engineMode,
          phase: wasActive ? SessionPhase.listening : state.sessionStatus.phase,
          clearErrorMessage: true,
        ),
        feedbackMessage: 'Đã chuyển hướng dịch: ${nextDirection.displayLabel}',
      ),
    );
  }

  void _emitFailure(Emitter<SubtitleSessionState> emit, String message) {
    emit(
      state.copyWith(
        sessionStatus: _sessionRepository.currentStatus.copyWith(
          phase: SessionPhase.error,
          direction: state.sessionStatus.direction,
          engineMode: state.sessionStatus.engineMode,
          errorMessage: message,
        ),
        feedbackMessage: message,
      ),
    );
  }

  bool _isActivePhase(SessionPhase phase) {
    return phase == SessionPhase.listening ||
        phase == SessionPhase.reconnecting;
  }

  @override
  Future<void> close() async {
    await _statusSubscription?.cancel();
    await _chunkSubscription?.cancel();
    _throttle.dispose();
    await _sessionRepository.dispose();
    return super.close();
  }
}
