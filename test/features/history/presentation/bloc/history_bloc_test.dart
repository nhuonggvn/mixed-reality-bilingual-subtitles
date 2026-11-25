import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_event.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_state.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

void main() {
  late HistoryRepositoryImpl repository;
  late HistoryBloc bloc;

  setUp(() async {
    repository = HistoryRepositoryImpl(
      localDataSource: HistoryLocalDataSource(
        driver: InMemoryHistoryDatabaseDriver(),
      ),
    );
    await _seedSampleRecords(repository);
    bloc = HistoryBloc(repository: repository);
  });

  tearDown(() async {
    await bloc.close();
  });

  test('HistoryLoadRequested tải danh sách và tính đúng độ trễ trung bình', () async {
    bloc.add(const HistoryLoadRequested());
    await _pumpHistoryEvents();

    expect(bloc.state.status, HistoryViewStatus.loaded);
    expect(bloc.state.records.length, 3);
    expect(bloc.state.offlineCount, 2);
    expect(bloc.state.cloudCount, 1);
    expect(bloc.state.offlineAverageLatencyMs, 30.0);
    expect(bloc.state.cloudAverageLatencyMs, 180.0);
  });

  test('HistorySearchQueryChanged lọc đúng bản ghi theo từ khóa', () async {
    bloc.add(const HistorySearchQueryChanged('Quest'));
    await _pumpHistoryEvents();

    expect(bloc.state.records.length, 1);
    expect(bloc.state.records.first.sourceText, contains('Quest'));
  });

  test('HistoryRecordDeleteRequested xóa một bản ghi và cập nhật danh sách', () async {
    bloc.add(const HistoryLoadRequested());
    await _pumpHistoryEvents();
    final int firstId = bloc.state.records.first.id!;

    bloc.add(HistoryRecordDeleteRequested(firstId));
    await _pumpHistoryEvents();

    expect(bloc.state.records.length, 2);
    expect(bloc.state.records.any((SubtitleHistoryRecord r) => r.id == firstId), false);
  });

  test('HistoryExportRequested tạo báo cáo đối chứng và HistoryClearAllRequested xóa sạch', () async {
    bloc.add(const HistoryLoadRequested());
    await _pumpHistoryEvents();

    bloc.add(const HistoryExportRequested());
    await _pumpHistoryEvents();

    expect(bloc.state.exportedReport, contains('BÁO CÁO LỊCH SỬ PHỤ ĐỀ SONG NGỮ'));
    expect(bloc.state.exportedReport, contains('Offline ML Kit: 2 câu'));
    expect(bloc.state.exportedReport, contains('Cloud REST API: 1 câu'));

    bloc.add(const HistoryClearAllRequested());
    await _pumpHistoryEvents();
    expect(bloc.state.records, isEmpty);
  });
}

Future<void> _seedSampleRecords(HistoryRepositoryImpl repository) async {
  await repository.saveRecord(
    const SubtitleHistoryRecord(
      sourceText: 'Hello Meta Quest 3',
      translatedText: 'Xin chào Meta Quest 3',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.offlineMlKit,
      translationLatencyMs: 20,
      createdAtMs: 1000,
    ),
  );
  await repository.saveRecord(
    const SubtitleHistoryRecord(
      sourceText: 'Bilingual translation works fast',
      translatedText: 'Dịch song ngữ hoạt động nhanh',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.offlineMlKit,
      translationLatencyMs: 40,
      createdAtMs: 2000,
    ),
  );
  await repository.saveRecord(
    const SubtitleHistoryRecord(
      sourceText: 'Cloud comparison sample',
      translatedText: 'Mẫu đối chứng đám mây',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.cloudRestApi,
      translationLatencyMs: 180,
      createdAtMs: 3000,
    ),
  );
}

Future<void> _pumpHistoryEvents() async {
  await Future<void>.delayed(const Duration(milliseconds: 25));
}
