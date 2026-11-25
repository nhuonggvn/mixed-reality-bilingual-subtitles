import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';

/// Nguồn dữ liệu dịch thuật trực tuyến qua Cloud REST API để đối chứng độ trễ.
class CloudTranslationDataSource {
  final http.Client _client;
  final Duration _timeout;
  final bool _ownsClient;

  CloudTranslationDataSource({http.Client? client, Duration? timeout})
    : _ownsClient = client == null,
      _client = client ?? http.Client(),
      _timeout =
          timeout ??
          const Duration(
            seconds: AppConstants.cloudRequestTimeoutSeconds,
          ); // chỉnh thời gian chờ phản hồi Cloud API

  /// Dịch văn bản nguồn qua Cloud REST API và đo thời gian xử lý tính bằng ms.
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
      final String translated = await _requestTranslation(trimmed, direction);
      stopwatch.stop();
      return (translated, stopwatch.elapsedMilliseconds);
    } on TimeoutException {
      stopwatch.stop();
      throw const TranslationFailure('Quá thời gian phản hồi Cloud REST API');
    } on TranslationFailure {
      stopwatch.stop();
      rethrow;
    } catch (error) {
      stopwatch.stop();
      throw TranslationFailure('Lỗi dịch thuật Cloud REST API: $error');
    }
  }

  /// Đóng HTTP client nếu đối tượng được khởi tạo nội bộ trong nguồn dữ liệu.
  Future<void> dispose() async {
    if (_ownsClient) {
      _client.close();
    }
  }

  /// Gửi yêu cầu HTTPS GET tới Cloud REST API và trích xuất văn bản đã dịch.
  Future<String> _requestTranslation(
    String trimmed,
    LanguageDirection direction,
  ) async {
    final Uri uri = Uri.https(
      AppConstants.cloudTranslateHost,
      AppConstants.cloudTranslatePath,
      <String, String>{
        'client': 'gtx',
        'sl': direction.sourceLangCode,
        'tl': direction.targetLangCode,
        'dt': 't',
        'q': trimmed,
      },
    );
    final http.Response response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw TranslationFailure(
        'Cloud REST API trả về mã lỗi HTTP ${response.statusCode}',
      );
    }
    final String body = utf8.decode(response.bodyBytes);
    return _extractTranslatedText(body);
  }

  /// Giải mã cấu trúc mảng JSON trả về từ Cloud REST API thành chuỗi dịch.
  String _extractTranslatedText(String body) {
    final Object? decoded = jsonDecode(body);
    if (decoded is! List<dynamic> || decoded.isEmpty) {
      throw const TranslationFailure('Phản hồi Cloud REST API không hợp lệ');
    }
    final Object? sentences = decoded[0];
    if (sentences is! List<dynamic>) {
      throw const TranslationFailure('Phản hồi Cloud REST API không hợp lệ');
    }
    final StringBuffer buffer = StringBuffer();
    for (final Object? item in sentences) {
      if (item is List<dynamic> && item.isNotEmpty && item[0] is String) {
        buffer.write(item[0] as String);
      }
    }
    final String result = buffer.toString().trim();
    if (result.isEmpty) {
      throw const TranslationFailure('Cloud REST API không trả về bản dịch');
    }
    return result;
  }
}
