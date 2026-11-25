import 'dart:async';

import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';

/// Giao diện trừu tượng cho bộ dịch ngoại tuyến để hỗ trợ kiểm thử độc lập.
abstract class OfflineTranslatorAdapter {
  /// Kiểm tra gói ngôn ngữ đã được tải về thiết bị hay chưa.
  Future<bool> isModelDownloaded(String bcpCode);

  /// Tải gói ngôn ngữ theo mã BCP-47 về bộ nhớ thiết bị.
  Future<bool> downloadModel(String bcpCode);

  /// Dịch đoạn văn bản theo hướng ngôn ngữ chỉ định.
  Future<String> translateText({
    required String text,
    required LanguageDirection direction,
  });

  /// Giải phóng tài nguyên của bộ dịch ngoại tuyến.
  Future<void> dispose();
}

/// Triển khai bộ dịch ngoại tuyến bằng Google ML Kit On-Device Translation.
class MlKitOfflineTranslatorAdapter implements OfflineTranslatorAdapter {
  final OnDeviceTranslatorModelManager _modelManager;

  OnDeviceTranslator? _enToViTranslator;
  OnDeviceTranslator? _viToEnTranslator;

  MlKitOfflineTranslatorAdapter({OnDeviceTranslatorModelManager? modelManager})
    : _modelManager = modelManager ?? OnDeviceTranslatorModelManager();

  @override
  Future<bool> isModelDownloaded(String bcpCode) =>
      _modelManager.isModelDownloaded(bcpCode);

  @override
  Future<bool> downloadModel(String bcpCode) =>
      _modelManager.downloadModel(bcpCode, isWifiRequired: false);

  @override
  Future<String> translateText({
    required String text,
    required LanguageDirection direction,
  }) {
    final OnDeviceTranslator translator = _getOrCreateTranslator(direction);
    return translator.translateText(text);
  }

  @override
  Future<void> dispose() async {
    await _enToViTranslator?.close();
    await _viToEnTranslator?.close();
    _enToViTranslator = null;
    _viToEnTranslator = null;
  }

  OnDeviceTranslator _getOrCreateTranslator(LanguageDirection direction) {
    if (direction == LanguageDirection.enToVi) {
      return _enToViTranslator ??= OnDeviceTranslator(
        sourceLanguage: TranslateLanguage.english,
        targetLanguage: TranslateLanguage.vietnamese,
      );
    }
    return _viToEnTranslator ??= OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.vietnamese,
      targetLanguage: TranslateLanguage.english,
    );
  }
}

/// Nguồn dữ liệu quản lý tải mô hình và dịch thuật văn bản ngoại tuyến.
class OfflineTranslationDataSource {
  final OfflineTranslatorAdapter _adapter;
  final Duration _checkTimeout;
  final Duration _downloadTimeout;

  OfflineTranslationDataSource({
    OfflineTranslatorAdapter? adapter,
    Duration? checkTimeout,
    Duration? downloadTimeout,
  }) : _adapter = adapter ?? MlKitOfflineTranslatorAdapter(),
       _checkTimeout =
           checkTimeout ??
           const Duration(seconds: 5), // chỉnh thời gian chờ kiểm tra gói dịch
       _downloadTimeout =
           downloadTimeout ??
           const Duration(seconds: 45); // chỉnh thời gian chờ tải gói dịch

  /// Đảm bảo cả hai gói ngôn ngữ Anh và Việt đều đã sẵn sàng ngoại tuyến.
  Future<bool> ensureModelsDownloaded() async {
    try {
      await _ensureSingleModel('en');
      await _ensureSingleModel('vi');
      return true;
    } on TimeoutException {
      throw const TranslationFailure(
        'Quá thời gian kiểm tra hoặc tải gói dịch ngoại tuyến',
      );
    } on TranslationFailure {
      rethrow;
    } catch (error) {
      throw TranslationFailure(
        'Lỗi kiểm tra hoặc tải gói dịch ngoại tuyến: $error',
      );
    }
  }

  /// Dịch văn bản nguồn và đo thời gian xử lý tính bằng mili-giây.
  Future<(String translatedText, int latencyMs)> translate({
    required String sourceText,
    required LanguageDirection direction,
  }) async {
    final String trimmed = sourceText.trim();
    if (trimmed.isEmpty) {
      return ('', 0);
    }
    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      final String translated = await _adapter.translateText(
        text: trimmed,
        direction: direction,
      );
      stopwatch.stop();
      return (translated, stopwatch.elapsedMilliseconds);
    } on TranslationFailure {
      stopwatch.stop();
      rethrow;
    } catch (error) {
      stopwatch.stop();
      throw TranslationFailure('Lỗi dịch thuật ngoại tuyến: $error');
    }
  }

  /// Đóng và giải phóng tài nguyên bộ dịch.
  Future<void> dispose() => _adapter.dispose();

  Future<void> _ensureSingleModel(String bcpCode) async {
    final bool isReady = await _adapter
        .isModelDownloaded(bcpCode)
        .timeout(_checkTimeout);
    if (isReady) {
      return;
    }
    final bool downloaded = await _adapter
        .downloadModel(bcpCode)
        .timeout(_downloadTimeout);
    if (!downloaded) {
      throw TranslationFailure(
        'Không thể tải gói ngôn ngữ ngoại tuyến: $bcpCode',
      );
    }
  }
}

