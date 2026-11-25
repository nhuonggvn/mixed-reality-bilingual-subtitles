import 'dart:async';

import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';

/// Bộ điều tiết tần suất gọi dịch thuật cho kết quả nhận dạng tạm thời và chốt câu.
class TranslationThrottle {
  /// Khoảng thời gian tối thiểu giữa hai lần dịch kết quả tạm thời.
  final Duration interval;

  final DateTime Function() _clock;

  Timer? _pendingTimer;
  DateTime? _lastDispatchTime;
  String _lastDispatchedText = '';
  String? _pendingText;
  void Function(String text, bool isFinal)? _pendingCallback;
  bool _isDisposed = false;

  TranslationThrottle({
    this.interval = const Duration(
      milliseconds: AppConstants.translationThrottleMs,
    ), // chỉnh chu kỳ điều tiết gọi bộ dịch
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Lên lịch thực thi hàm gọi dịch theo cơ chế ưu tiên câu chốt cuối.
  void schedule({
    required String text,
    required bool isFinal,
    required void Function(String text, bool isFinal) onInvoke,
  }) {
    if (_isDisposed || text.trim().isEmpty) {
      return;
    }
    if (isFinal) {
      _handleFinal(text, onInvoke);
      return;
    }
    if (text == _lastDispatchedText && _pendingText == null) {
      return;
    }
    _handleInterim(text, onInvoke);
  }

  /// Đặt lại trạng thái bộ điều tiết và hủy bộ đếm đang chờ.
  void reset() {
    _clearPendingTimer();
    _lastDispatchTime = null;
    _lastDispatchedText = '';
    _pendingText = null;
    _pendingCallback = null;
  }

  /// Giải phóng bộ đếm và ngừng nhận yêu cầu mới.
  void dispose() {
    _isDisposed = true;
    reset();
  }

  void _handleFinal(
    String text,
    void Function(String text, bool isFinal) onInvoke,
  ) {
    _clearPendingTimer();
    _pendingText = null;
    _pendingCallback = null;
    _dispatchNow(text, true, onInvoke);
  }

  void _handleInterim(
    String text,
    void Function(String text, bool isFinal) onInvoke,
  ) {
    final Duration? elapsed = _elapsedSinceLastDispatch();
    if (_pendingTimer == null && (elapsed == null || elapsed >= interval)) {
      _dispatchNow(text, false, onInvoke);
      return;
    }
    _pendingText = text;
    _pendingCallback = onInvoke;
    if (_pendingTimer == null) {
      final Duration remaining = elapsed == null
          ? interval
          : interval - elapsed;
      final Duration delay = remaining.isNegative ? Duration.zero : remaining;
      _pendingTimer = Timer(delay, _flushPending);
    }
  }

  Duration? _elapsedSinceLastDispatch() {
    if (_lastDispatchTime == null) {
      return null;
    }
    return _clock().difference(_lastDispatchTime!);
  }

  void _flushPending() {
    final String? text = _pendingText;
    final void Function(String text, bool isFinal)? callback = _pendingCallback;
    _pendingText = null;
    _pendingCallback = null;
    _pendingTimer = null;
    if (_isDisposed || text == null || callback == null) {
      return;
    }
    _dispatchNow(text, false, callback);
  }

  void _dispatchNow(
    String text,
    bool isFinal,
    void Function(String text, bool isFinal) onInvoke,
  ) {
    _lastDispatchTime = _clock();
    _lastDispatchedText = text;
    onInvoke(text, isFinal);
  }

  void _clearPendingTimer() {
    _pendingTimer?.cancel();
    _pendingTimer = null;
  }
}

