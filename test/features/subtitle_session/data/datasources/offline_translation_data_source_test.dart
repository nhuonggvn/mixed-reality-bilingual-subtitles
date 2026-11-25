import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/datasources/offline_translation_data_source.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';

void main() {
  test('Kiểm tra và chỉ tải gói ngôn ngữ còn thiếu cho Anh và Việt', () async {
    final _FakeOfflineTranslatorAdapter adapter = _FakeOfflineTranslatorAdapter(
      downloadedCodes: <String>{'en'},
    );
    final OfflineTranslationDataSource dataSource = OfflineTranslationDataSource(
      adapter: adapter,
    );

    final bool ready = await dataSource.ensureModelsDownloaded();

    expect(ready, true);
    expect(adapter.downloadedRequests, <String>['vi']);
    expect(adapter.downloadedCodes, containsAll(<String>['en', 'vi']));
  });

  test('Ném TranslationFailure khi tải gói ngôn ngữ ngoại tuyến thất bại', () async {
    final _FakeOfflineTranslatorAdapter adapter = _FakeOfflineTranslatorAdapter(
      shouldFailDownload: true,
    );
    final OfflineTranslationDataSource dataSource = OfflineTranslationDataSource(
      adapter: adapter,
    );

    expect(
      dataSource.ensureModelsDownloaded(),
      throwsA(isA<TranslationFailure>()),
    );
  });

  test('Dịch hai chiều enToVi và viToEn trả về bản dịch cùng độ trễ hợp lệ', () async {
    final _FakeOfflineTranslatorAdapter adapter = _FakeOfflineTranslatorAdapter();
    final OfflineTranslationDataSource dataSource = OfflineTranslationDataSource(
      adapter: adapter,
    );

    final (String viText, int viLatency) = await dataSource.translate(
      sourceText: 'Hello world',
      direction: LanguageDirection.enToVi,
    );
    final (String enText, int enLatency) = await dataSource.translate(
      sourceText: 'Xin chào',
      direction: LanguageDirection.viToEn,
    );
    final (String emptyText, int emptyLatency) = await dataSource.translate(
      sourceText: '   ',
      direction: LanguageDirection.enToVi,
    );

    expect(viText, 'VI:Hello world');
    expect(viLatency, greaterThanOrEqualTo(0));
    expect(enText, 'EN:Xin chào');
    expect(enLatency, greaterThanOrEqualTo(0));
    expect(emptyText, '');
    expect(emptyLatency, 0);
  });

  test('Gọi dispose chuyển tiếp giải phóng tài nguyên cho adapter', () async {
    final _FakeOfflineTranslatorAdapter adapter = _FakeOfflineTranslatorAdapter();
    final OfflineTranslationDataSource dataSource = OfflineTranslationDataSource(
      adapter: adapter,
    );

    await dataSource.dispose();

    expect(adapter.isDisposed, true);
  });

  test('Ném TranslationFailure khi downloadModel bị treo vượt quá thời gian chờ', () async {
    final Completer<bool> hangingDownload = Completer<bool>();
    final _FakeOfflineTranslatorAdapter adapter = _FakeOfflineTranslatorAdapter(
      pendingDownloadFuture: hangingDownload.future,
    );
    final OfflineTranslationDataSource dataSource = OfflineTranslationDataSource(
      adapter: adapter,
      downloadTimeout: const Duration(milliseconds: 30), // rút ngắn timeout tải mô hình khi test
    );

    await expectLater(
      dataSource.ensureModelsDownloaded(),
      throwsA(isA<TranslationFailure>()),
    );
  });
}

/// Bộ giả lập OfflineTranslatorAdapter phục vụ kiểm thử dịch ngoại tuyến.
class _FakeOfflineTranslatorAdapter implements OfflineTranslatorAdapter {
  final Set<String> downloadedCodes;
  final List<String> downloadedRequests = <String>[];
  final bool shouldFailDownload;
  final Future<bool>? pendingDownloadFuture;
  bool isDisposed = false;

  _FakeOfflineTranslatorAdapter({
    Set<String>? downloadedCodes,
    this.shouldFailDownload = false,
    this.pendingDownloadFuture,
  }) : downloadedCodes = downloadedCodes ?? <String>{};

  @override
  Future<bool> isModelDownloaded(String bcpCode) async =>
      downloadedCodes.contains(bcpCode);

  @override
  Future<bool> downloadModel(String bcpCode) async {
    downloadedRequests.add(bcpCode);
    final Future<bool>? customFuture = pendingDownloadFuture;
    if (customFuture != null) {
      return customFuture;
    }
    if (shouldFailDownload) {
      return false;
    }
    downloadedCodes.add(bcpCode);
    return true;
  }

  @override
  Future<String> translateText({
    required String text,
    required LanguageDirection direction,
  }) async {
    final String prefix = direction == LanguageDirection.enToVi ? 'VI' : 'EN';
    return '$prefix:$text';
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}
