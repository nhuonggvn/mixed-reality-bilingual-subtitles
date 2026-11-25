import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/datasources/cloud_translation_data_source.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';

void main() {
  group('CloudTranslationDataSource kiểm thử dịch thuật REST API', () {
    test('Dịch thành công văn bản tiếng Việt có dấu và trả về độ trễ', () async {
      final MockClient client = _buildSuccessClient();
      final CloudTranslationDataSource dataSource = CloudTranslationDataSource(
        client: client,
      );
      final (String translated, int latencyMs) = await dataSource.translate(
        sourceText: 'Good morning',
        direction: LanguageDirection.enToVi,
      );
      expect(translated, 'Chào buổi sáng, mọi người');
      expect(latencyMs, greaterThanOrEqualTo(0));
    });

    test('Ném TranslationFailure khi máy chủ trả về mã lỗi HTTP 500', () async {
      final MockClient client = MockClient((http.Request request) async {
        return http.Response('Internal Server Error', 500);
      });
      final CloudTranslationDataSource dataSource = CloudTranslationDataSource(
        client: client,
      );
      await expectLater(
        () => dataSource.translate(
          sourceText: 'Hello',
          direction: LanguageDirection.enToVi,
        ),
        throwsA(isA<TranslationFailure>()),
      );
    });

    test('Ném TranslationFailure khi yêu cầu vượt quá thời gian chờ timeout', () async {
      final MockClient client = MockClient((http.Request request) {
        return Completer<http.Response>().future;
      });
      final CloudTranslationDataSource dataSource = CloudTranslationDataSource(
        client: client,
        timeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        () => dataSource.translate(
          sourceText: 'Timeout test',
          direction: LanguageDirection.enToVi,
        ),
        throwsA(
          isA<TranslationFailure>().having(
            (TranslationFailure f) => f.message,
            'message',
            contains('Quá thời gian phản hồi'),
          ),
        ),
      );
    });
  });
}

MockClient _buildSuccessClient() {
  return MockClient((http.Request request) async {
    expect(request.url.queryParameters['sl'], 'en');
    expect(request.url.queryParameters['tl'], 'vi');
    expect(request.url.queryParameters['q'], 'Good morning');
    const String jsonBody =
        '[[["Chào buổi sáng, ", "Good morning"], ["mọi người", "everyone"]], null, "en"]';
    return http.Response.bytes(
      utf8.encode(jsonBody),
      200,
      headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
    );
  });
}
