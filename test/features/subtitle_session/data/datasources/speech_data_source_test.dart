import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/datasources/speech_data_source.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';

void main() {
  test('Khởi động thành công phát SpeechChunk tạm thời và chốt câu ra stream', () async {
    final _FakeSpeechEngineAdapter adapter = _FakeSpeechEngineAdapter();
    final SpeechDataSource dataSource = SpeechDataSource(
      adapter: adapter,
      reconnectDelay: const Duration(milliseconds: 25), // rút ngắn thời gian nối phiên khi test
    );
    addTearDown(dataSource.dispose);

    final List<SpeechChunk> chunks = <SpeechChunk>[];
    final StreamSubscription<SpeechChunk> sub = dataSource.speechChunks.listen(chunks.add);

    await dataSource.startListening(LanguageDirection.enToVi);
    adapter.emitResult('Hello', false);
    adapter.emitResult('Hello world', true);
    await _waitShort();
    await sub.cancel();

    expect(adapter.lastLocaleId, 'en_US');
    expect(chunks.length, 2);
    expect(chunks.first.text, 'Hello');
    expect(chunks.first.isFinal, false);
    expect(chunks.last.text, 'Hello world');
    expect(chunks.last.isFinal, true);
  });

  test('Tự động nối phiên khi nhận status done và lỗi error_speech_timeout dù permanent true', () async {
    final _FakeSpeechEngineAdapter adapter = _FakeSpeechEngineAdapter();
    final List<int> reconnectCounts = <int>[];
    final SpeechDataSource dataSource = SpeechDataSource(
      adapter: adapter,
      reconnectDelay: const Duration(milliseconds: 25), // rút ngắn thời gian nối phiên khi test
      onReconnecting: reconnectCounts.add,
    );
    addTearDown(dataSource.dispose);

    await dataSource.startListening(LanguageDirection.enToVi);
    adapter.emitStatus('done');
    await _waitForReconnect();
    expect(adapter.startListeningCount, 2);

    adapter.emitError('error_speech_timeout', permanent: true);
    await _waitForReconnect();
    expect(adapter.startListeningCount, 3);
    expect(reconnectCounts, <int>[1, 2]);
  });

  test('Dừng hẳn khi gặp lỗi error_permission và sau khi gọi stopListening', () async {
    final _FakeSpeechEngineAdapter adapter = _FakeSpeechEngineAdapter();
    final List<String> fatalErrors = <String>[];
    final SpeechDataSource dataSource = SpeechDataSource(
      adapter: adapter,
      reconnectDelay: const Duration(milliseconds: 25), // rút ngắn thời gian nối phiên khi test
      onFatalError: fatalErrors.add,
    );
    addTearDown(dataSource.dispose);

    await dataSource.startListening(LanguageDirection.viToEn);
    adapter.emitError('error_permission', permanent: true);
    await _waitForReconnect();

    expect(fatalErrors.length, 1);
    expect(adapter.startListeningCount, 1);

    await dataSource.startListening(LanguageDirection.viToEn);
    await dataSource.stopListening();
    adapter.emitStatus('done');
    await _waitForReconnect();

    expect(adapter.stopCallCount, greaterThanOrEqualTo(1));
    expect(adapter.startListeningCount, 2);
  });

  test('Vượt qua getAvailableLocaleIds bị treo và dùng mặc định en_US cho enToVi', () async {
    final Completer<List<String>> hangingCompleter =
        Completer<List<String>>();
    final _FakeSpeechEngineAdapter adapter = _FakeSpeechEngineAdapter(
      pendingLocalesFuture: hangingCompleter.future,
    );
    final SpeechDataSource dataSource = SpeechDataSource(
      adapter: adapter,
      localeLookupTimeout: const Duration(milliseconds: 30), // rút ngắn timeout truy vấn locale khi test
    );
    addTearDown(dataSource.dispose);

    await dataSource.startListening(LanguageDirection.enToVi);

    expect(adapter.startListeningCount, 1);
    expect(adapter.lastLocaleId, 'en_US');
  });

  test('Khi danh sách locale rỗng thì viToEn vẫn truyền mặc định vi_VN', () async {
    final _FakeSpeechEngineAdapter adapter = _FakeSpeechEngineAdapter(
      availableLocales: const <String>[],
    );
    final SpeechDataSource dataSource = SpeechDataSource(adapter: adapter);
    addTearDown(dataSource.dispose);

    await dataSource.startListening(LanguageDirection.viToEn);

    expect(adapter.startListeningCount, 1);
    expect(adapter.lastLocaleId, 'vi_VN');
  });
}

Future<void> _waitShort() async {
  await Future<void>.delayed(const Duration(milliseconds: 15));
}

Future<void> _waitForReconnect() async {
  await Future<void>.delayed(const Duration(milliseconds: 60));
}

/// Bộ giả lập SpeechEngineAdapter phục vụ kiểm thử đơn vị cho SpeechDataSource.
class _FakeSpeechEngineAdapter implements SpeechEngineAdapter {
  final Future<List<String>>? pendingLocalesFuture;
  final List<String> availableLocales;

  _FakeSpeechEngineAdapter({
    this.pendingLocalesFuture,
    this.availableLocales = const <String>['en_US', 'vi_VN'],
  });

  void Function(String status)? _onStatus;
  void Function(SpeechEngineError error)? _onError;
  void Function(String recognizedWords, bool isFinal)? _onResult;

  int startListeningCount = 0;
  int stopCallCount = 0;
  String? lastLocaleId;

  @override
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(SpeechEngineError error) onError,
  }) async {
    _onStatus = onStatus;
    _onError = onError;
    return true;
  }

  @override
  Future<List<String>> getAvailableLocaleIds() async {
    final Future<List<String>>? customFuture = pendingLocalesFuture;
    if (customFuture != null) {
      return customFuture;
    }
    return availableLocales;
  }

  @override
  Future<void> startListening({
    required String? localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) async {
    startListeningCount++;
    lastLocaleId = localeId;
    _onResult = onResult;
  }

  @override
  Future<void> stop() async {
    stopCallCount++;
  }

  @override
  Future<void> cancel() async {}

  void emitResult(String words, bool isFinal) {
    _onResult?.call(words, isFinal);
  }

  void emitStatus(String status) {
    _onStatus?.call(status);
  }

  void emitError(String errorMsg, {required bool permanent}) {
    _onError?.call(SpeechEngineError(errorMsg: errorMsg, permanent: permanent));
  }
}
