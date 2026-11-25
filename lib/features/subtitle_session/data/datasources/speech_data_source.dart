import 'dart:async';

import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Mô tả lỗi phát sinh từ bộ nhận dạng giọng nói ở tầng nền tảng.
class SpeechEngineError {
  /// Mã hoặc thông báo lỗi kỹ thuật từ hệ thống thu âm.
  final String errorMsg;

  /// Đánh dấu lỗi nghiêm trọng khiến bộ thu không thể tự chạy tiếp.
  final bool permanent;

  const SpeechEngineError({required this.errorMsg, required this.permanent});
}

/// Giao diện bọc bộ nhận dạng giọng nói để dễ dàng kiểm thử độc lập.
abstract class SpeechEngineAdapter {
  /// Khởi tạo bộ nhận dạng và đăng ký callback trạng thái cùng lỗi.
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(SpeechEngineError error) onError,
  });

  /// Lấy danh sách mã ngôn ngữ hỗ trợ trên thiết bị.
  Future<List<String>> getAvailableLocaleIds();

  /// Bắt đầu thu âm và trả kết quả nhận dạng qua callback.
  Future<void> startListening({
    required String? localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
  });

  /// Dừng phiên thu âm hiện tại và chờ chốt kết quả cuối.
  Future<void> stop();

  /// Hủy ngay lập tức phiên thu âm hiện tại.
  Future<void> cancel();
}

/// Triển khai mặc định bọc thư viện speech_to_text của Flutter.
class FlutterSpeechEngineAdapter implements SpeechEngineAdapter {
  final SpeechToText _speech;

  FlutterSpeechEngineAdapter({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  @override
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(SpeechEngineError error) onError,
  }) async {
    void errorMapper(SpeechRecognitionError error) => onError(
      SpeechEngineError(errorMsg: error.errorMsg, permanent: error.permanent),
    );
    final bool initialized = await _speech.initialize(
      onStatus: onStatus,
      onError: errorMapper,
      options: <SpeechConfigOption>[SpeechToText.androidNoBluetooth],
    );
    if (initialized) {
      // Gán lại callback trực tiếp vì singleton SpeechToText bỏ qua nếu đã init
      _speech.statusListener = onStatus;
      _speech.errorListener = errorMapper;
    }
    return initialized;
  }

  @override
  Future<List<String>> getAvailableLocaleIds() async {
    final List<LocaleName> locales = await _speech.locales();
    return locales.map((LocaleName item) => item.localeId).toList();
  }

  @override
  Future<void> startListening({
    required String? localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) {
    final SpeechListenOptions options = SpeechListenOptions(
      partialResults: true,
      listenMode: ListenMode.dictation,
      cancelOnError: false,
      listenFor: const Duration(
        seconds: AppConstants.maxSpeechListenSeconds,
      ), // chỉnh thời lượng tối đa mỗi chu kỳ nghe
      localeId: localeId,
    );
    return _speech.listen(
      onResult: (SpeechRecognitionResult result) =>
          onResult(result.recognizedWords, result.finalResult),
      listenOptions: options,
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() => _speech.cancel();
}

/// Nguồn dữ liệu quản lý thu âm liên tục và tự động nối phiên khi ngắt nhịp.
class SpeechDataSource {
  final SpeechEngineAdapter _adapter;
  final Duration _reconnectDelay;
  final Duration _localeLookupTimeout;

  /// Callback thông báo số lần tự động nối lại phiên thu âm.
  final void Function(int reconnectCount)? onReconnecting;

  /// Callback thông báo lỗi nghiêm trọng khiến phiên nghe phải dừng.
  final void Function(String errorMessage)? onFatalError;

  /// Callback thông báo phiên thu âm đã quay lại trạng thái lắng nghe.
  final void Function()? onListeningActive;

  final StreamController<SpeechChunk> _chunkController =
      StreamController<SpeechChunk>.broadcast();

  bool _shouldKeepListening = false;
  bool _isInitialized = false;
  bool _isDisposed = false;
  int _consecutiveErrors = 0;
  int _reconnectCount = 0;
  Timer? _reconnectTimer;
  LanguageDirection? _activeDirection;
  String? _resolvedLocaleId;

  SpeechDataSource({
    SpeechEngineAdapter? adapter,
    Duration? reconnectDelay,
    Duration? localeLookupTimeout,
    this.onReconnecting,
    this.onFatalError,
    this.onListeningActive,
  }) : _adapter = adapter ?? FlutterSpeechEngineAdapter(),
       _reconnectDelay =
           reconnectDelay ??
           const Duration(
             milliseconds: AppConstants.speechReconnectDelayMs,
           ), // chỉnh độ trễ nối phiên thu âm
       _localeLookupTimeout =
           localeLookupTimeout ??
           const Duration(
             milliseconds: AppConstants.speechLocaleLookupTimeoutMs,
           ); // chỉnh thời gian chờ tối đa khi truy vấn locale

  /// Luồng phát các đoạn lời nói nhận dạng được theo thời gian thực.
  Stream<SpeechChunk> get speechChunks => _chunkController.stream;

  /// Hướng dịch của phiên thu âm đang hoạt động.
  LanguageDirection? get activeDirection => _activeDirection;

  /// Bắt đầu phiên thu âm liên tục theo hướng dịch chỉ định.
  Future<void> startListening(LanguageDirection direction) async {
    if (_isDisposed) {
      throw const SpeechRecognitionFailure(
        'Nguồn thu âm đã bị giải phóng tài nguyên',
      );
    }
    _cancelReconnectTimer();
    _shouldKeepListening = false;
    if (_isInitialized) {
      await _safeStopAdapter();
    }
    _shouldKeepListening = true;
    _consecutiveErrors = 0;
    _reconnectCount = 0;
    _activeDirection = direction;
    await _ensureInitialized();
    _resolvedLocaleId = await _resolveBestLocaleId(direction);
    await _beginListenPass();
  }

  /// Dừng hẳn phiên thu âm và hủy bộ đếm tự động nối phiên.
  Future<void> stopListening() async {
    _shouldKeepListening = false;
    _cancelReconnectTimer();
    if (_isInitialized) {
      await _safeStopAdapter();
    }
  }

  /// Giải phóng tài nguyên thu âm và đóng luồng dữ liệu.
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    _shouldKeepListening = false;
    _cancelReconnectTimer();
    if (_isInitialized) {
      await _safeCancelAdapter();
    }
    await _chunkController.close();
  }

  Future<void> _ensureInitialized() async {
    if (_isInitialized) {
      return;
    }
    final bool initialized = await _adapter.initialize(
      onStatus: _handleStatus,
      onError: _handleError,
    );
    if (!initialized) {
      _shouldKeepListening = false;
      throw const SpeechRecognitionFailure(
        'Không thể khởi tạo dịch vụ nhận dạng giọng nói hoặc thiếu quyền micro',
      );
    }
    _isInitialized = true;
  }

  Future<String> _resolveBestLocaleId(LanguageDirection direction) async {
    final List<String> availableIds = await _safeFetchLocales();
    final String expected = _normalizeLocale(direction.speechLocaleId);
    for (final String localeId in availableIds) {
      if (_normalizeLocale(localeId) == expected) {
        return localeId;
      }
    }
    final String prefix = direction.fallbackLocalePrefix.toLowerCase();
    for (final String localeId in availableIds) {
      if (_normalizeLocale(localeId).startsWith(prefix)) {
        return localeId;
      }
    }
    return direction.speechLocaleId;
  }

  Future<List<String>> _safeFetchLocales() async {
    try {
      return await _adapter.getAvailableLocaleIds().timeout(
        _localeLookupTimeout,
      );
    } catch (_) {
      return const <String>[];
    }
  }

  String _normalizeLocale(String localeId) {
    return localeId.trim().replaceAll('-', '_').toLowerCase();
  }

  Future<void> _beginListenPass() async {
    if (_isDisposed || !_shouldKeepListening) {
      return;
    }
    await _adapter.startListening(
      localeId: _resolvedLocaleId,
      onResult: _handleResult,
    );
    onListeningActive?.call();
  }

  void _handleResult(String recognizedWords, bool isFinal) {
    if (_isDisposed) {
      return;
    }
    final String trimmed = recognizedWords.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _consecutiveErrors = 0;
    _chunkController.add(
      SpeechChunk(
        text: trimmed,
        isFinal: isFinal,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  void _handleStatus(String status) {
    if (_isDisposed) {
      return;
    }
    if (status == 'listening') {
      onListeningActive?.call();
      return;
    }
    if ((status == 'done' || status == 'notListening') &&
        _shouldKeepListening) {
      _scheduleReconnect();
    }
  }

  void _handleError(SpeechEngineError error) {
    if (_isDisposed || !_shouldKeepListening) {
      return;
    }
    final String code = error.errorMsg.toLowerCase();
    if (_isFatalErrorCode(code)) {
      _stopWithFatalError(_buildFatalErrorMessage(code));
      return;
    }
    if (_isNormalSilenceTimeout(code)) {
      _scheduleReconnect();
      return;
    }
    _consecutiveErrors++;
    if (_consecutiveErrors < AppConstants.maxConsecutiveSpeechErrors) {
      _scheduleReconnect();
      return;
    }
    _stopWithFatalError(
      'Quá nhiều lỗi thu âm liên tiếp ($code), đã tạm dừng phiên nghe',
    );
  }

  String _buildFatalErrorMessage(String lowerCode) {
    if (lowerCode.contains('permission')) {
      return 'Thiếu quyền Micro cho ứng dụng hoặc dịch vụ Speech Recognition của Google';
    }
    return 'Thiết bị chưa hỗ trợ gói nhận dạng ngôn ngữ này ($lowerCode)';
  }

  bool _isFatalErrorCode(String lowerCode) {
    return lowerCode.contains('permission') ||
        lowerCode.contains('language_not_supported') ||
        lowerCode.contains('language_unavailable');
  }

  bool _isNormalSilenceTimeout(String lowerCode) {
    return lowerCode.contains('speech_timeout') ||
        lowerCode.contains('no_match');
  }

  void _stopWithFatalError(String message) {
    _shouldKeepListening = false;
    _cancelReconnectTimer();
    onFatalError?.call(message);
  }

  void _scheduleReconnect() {
    if (_isDisposed || !_shouldKeepListening || _reconnectTimer != null) {
      return;
    }
    _reconnectCount++;
    onReconnecting?.call(_reconnectCount);
    _reconnectTimer = Timer(_reconnectDelay, _executeReconnect);
  }

  Future<void> _executeReconnect() async {
    _reconnectTimer = null;
    if (_isDisposed || !_shouldKeepListening) {
      return;
    }
    try {
      await _beginListenPass();
    } catch (_) {
      _consecutiveErrors++;
      if (_consecutiveErrors < AppConstants.maxConsecutiveSpeechErrors) {
        _scheduleReconnect();
        return;
      }
      _stopWithFatalError(
        'Quá nhiều lỗi thu âm liên tiếp, đã tạm dừng phiên nghe',
      );
    }
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _safeStopAdapter() async {
    try {
      await _adapter.stop();
    } catch (_) {}
  }

  Future<void> _safeCancelAdapter() async {
    try {
      await _adapter.cancel();
    } catch (_) {}
  }
}

