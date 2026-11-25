import 'dart:async';

import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/datasources/cloud_translation_data_source.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/datasources/offline_translation_data_source.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/datasources/speech_data_source.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';

/// Triển khai kho lưu trữ phiên phụ đề kết nối nguồn thu âm và hai bộ dịch.
class SubtitleSessionRepositoryImpl implements SubtitleSessionRepository {
  late final SpeechDataSource _speechDataSource;
  final OfflineTranslationDataSource _translationDataSource;
  final CloudTranslationDataSource _cloudTranslationDataSource;
  final StreamController<SubtitleSessionStatus> _statusController =
      StreamController<SubtitleSessionStatus>.broadcast();

  SubtitleSessionStatus _currentStatus = const SubtitleSessionStatus.initial();
  StreamSubscription<SpeechChunk>? _chunkSubscription;
  bool _isDisposed = false;

  SubtitleSessionRepositoryImpl({
    SpeechDataSource? speechDataSource,
    OfflineTranslationDataSource? translationDataSource,
    CloudTranslationDataSource? cloudTranslationDataSource,
  }) : _translationDataSource =
           translationDataSource ?? OfflineTranslationDataSource(),
       _cloudTranslationDataSource =
           cloudTranslationDataSource ?? CloudTranslationDataSource() {
    _speechDataSource =
        speechDataSource ??
        SpeechDataSource(
          onReconnecting: _handleReconnecting,
          onFatalError: _handleFatalSpeechError,
          onListeningActive: _handleListeningActive,
        );
    _listenSpeechSentenceCounter();
  }

  /// Khởi tạo triển khai mặc định với các nguồn dữ liệu chuẩn.
  factory SubtitleSessionRepositoryImpl.createDefault() {
    return SubtitleSessionRepositoryImpl();
  }

  @override
  Stream<SubtitleSessionStatus> watchStatus() => _statusController.stream;

  @override
  Stream<SpeechChunk> watchSpeechChunks() => _speechDataSource.speechChunks;

  @override
  SubtitleSessionStatus get currentStatus => _currentStatus;

  @override
  Future<bool> prepareOfflineModels() async {
    _emitStatus(
      _currentStatus.copyWith(
        phase: SessionPhase.preparingModels,
        statusMessage: 'Đang kiểm tra và tải gói dịch ngoại tuyến',
        clearErrorMessage: true,
      ),
    );
    try {
      final bool ready = await _translationDataSource.ensureModelsDownloaded();
      _emitModelsReadyStatus(ready);
      return ready;
    } on TranslationFailure catch (failure) {
      _emitErrorStatus(failure.message);
      rethrow;
    } catch (error) {
      final TranslationFailure failure = TranslationFailure(
        'Lỗi chuẩn bị gói dịch ngoại tuyến: $error',
      );
      _emitErrorStatus(failure.message);
      throw failure;
    }
  }

  @override
  Future<void> startListening({required LanguageDirection direction}) async {
    try {
      await _speechDataSource.startListening(direction);
      _emitStatus(
        _currentStatus.copyWith(
          phase: SessionPhase.listening,
          direction: direction,
          reconnectCount: 0,
          statusMessage: 'Đang thu âm và nhận dạng giọng nói',
          clearErrorMessage: true,
        ),
      );
    } on SpeechRecognitionFailure catch (failure) {
      _emitErrorStatus(failure.message);
      rethrow;
    } catch (error) {
      final SpeechRecognitionFailure failure = SpeechRecognitionFailure(
        'Lỗi khởi động phiên thu âm: $error',
      );
      _emitErrorStatus(failure.message);
      throw failure;
    }
  }

  @override
  Future<void> stopListening() async {
    try {
      await _speechDataSource.stopListening();
      _emitStatus(
        _currentStatus.copyWith(
          phase: SessionPhase.idle,
          statusMessage: 'Đã dừng phiên phụ đề',
          clearErrorMessage: true,
        ),
      );
    } on SpeechRecognitionFailure catch (failure) {
      _emitErrorStatus(failure.message);
      rethrow;
    } catch (error) {
      final SpeechRecognitionFailure failure = SpeechRecognitionFailure(
        'Lỗi dừng phiên thu âm: $error',
      );
      _emitErrorStatus(failure.message);
      throw failure;
    }
  }

  @override
  Future<(String translatedText, int latencyMs)> translateText({
    required String sourceText,
    required LanguageDirection direction,
    TranslationEngineMode engineMode = TranslationEngineMode.offlineMlKit,
  }) async {
    try {
      final (String translated, int latencyMs) = await _executeTranslation(
        sourceText: sourceText,
        direction: direction,
        engineMode: engineMode,
      );
      if (sourceText.trim().isNotEmpty) {
        _emitStatus(
          _currentStatus.copyWith(
            engineMode: engineMode,
            lastTranslationLatencyMs: latencyMs,
          ),
        );
      }
      return (translated, latencyMs);
    } on TranslationFailure {
      rethrow;
    } catch (error) {
      throw TranslationFailure('Lỗi thực thi dịch văn bản: $error');
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await _chunkSubscription?.cancel();
    await _speechDataSource.dispose();
    await _translationDataSource.dispose();
    await _cloudTranslationDataSource.dispose();
    await _statusController.close();
  }

  /// Chọn nguồn dịch Offline ML Kit hoặc Cloud REST API theo chế độ yêu cầu.
  Future<(String translatedText, int latencyMs)> _executeTranslation({
    required String sourceText,
    required LanguageDirection direction,
    required TranslationEngineMode engineMode,
  }) {
    if (engineMode == TranslationEngineMode.cloudRestApi) {
      return _cloudTranslationDataSource.translate(
        sourceText: sourceText,
        direction: direction,
      );
    }
    return _translationDataSource.translate(
      sourceText: sourceText,
      direction: direction,
    );
  }

  void _listenSpeechSentenceCounter() {
    _chunkSubscription = _speechDataSource.speechChunks.listen((
      SpeechChunk chunk,
    ) {
      if (chunk.isFinal) {
        _emitStatus(
          _currentStatus.copyWith(
            completedSentences: _currentStatus.completedSentences + 1,
          ),
        );
      }
    });
  }

  void _emitModelsReadyStatus(bool ready) {
    final SessionPhase nextPhase =
        _currentStatus.phase == SessionPhase.preparingModels
        ? SessionPhase.idle
        : _currentStatus.phase;
    _emitStatus(
      _currentStatus.copyWith(
        phase: nextPhase,
        areModelsReady: ready,
        statusMessage: 'Gói dịch ngoại tuyến đã sẵn sàng',
        clearErrorMessage: true,
      ),
    );
  }

  void _handleReconnecting(int reconnectCount) {
    _emitStatus(
      _currentStatus.copyWith(
        phase: SessionPhase.reconnecting,
        reconnectCount: reconnectCount,
        statusMessage: 'Đang tự động nối lại phiên nghe lần $reconnectCount',
      ),
    );
  }

  void _handleListeningActive() {
    if (_currentStatus.phase != SessionPhase.reconnecting) {
      return;
    }
    _emitStatus(
      _currentStatus.copyWith(
        phase: SessionPhase.listening,
        statusMessage: 'Đã nối lại phiên thu âm',
        clearErrorMessage: true,
      ),
    );
  }

  void _handleFatalSpeechError(String errorMessage) {
    _emitErrorStatus(errorMessage);
  }

  void _emitErrorStatus(String message) {
    _emitStatus(
      _currentStatus.copyWith(
        phase: SessionPhase.error,
        errorMessage: message,
        clearStatusMessage: true,
      ),
    );
  }

  void _emitStatus(SubtitleSessionStatus nextStatus) {
    if (_isDisposed || _statusController.isClosed) {
      return;
    }
    _currentStatus = nextStatus;
    _statusController.add(nextStatus);
  }
}

