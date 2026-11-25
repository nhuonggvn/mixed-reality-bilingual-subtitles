import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/history/data/models/history_record_model.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

void main() {
  group('HistoryRecordModel ánh xạ hai chiều', () {
    test('Ánh xạ khứ hồi SubtitleHistoryRecord <-> SQLite Map <-> JSON', () {
      const SubtitleHistoryRecord entity = SubtitleHistoryRecord(
        id: 12,
        sourceText: 'Testing bilingual subtitle storage',
        translatedText: 'Kiểm thử lưu trữ phụ đề song ngữ',
        direction: LanguageDirection.enToVi,
        engineMode: TranslationEngineMode.cloudRestApi,
        translationLatencyMs: 145,
        createdAtMs: 1731000000000,
      );
      final HistoryRecordModel model = HistoryRecordModel.fromEntity(entity);
      final Map<String, Object?> sqlNoId = model.toSqlMap(includeId: false);
      expect(sqlNoId.containsKey(HistoryRecordModel.columnId), false);

      final HistoryRecordModel fromSql = HistoryRecordModel.fromSqlMap(
        model.toSqlMap(includeId: true),
      );
      final HistoryRecordModel fromJson = HistoryRecordModel.fromJson(
        model.toJson(),
      );
      expect(fromSql.toEntity(), entity);
      expect(fromJson.toEntity(), entity);
    });

    test('Ném FormatException khi dữ liệu thiếu trường hoặc sai kiểu', () {
      const List<Map<String, dynamic>> invalidMaps = <Map<String, dynamic>>[
        <String, dynamic>{'id': 'abc', 'source_text': 'Hi'},
        <String, dynamic>{
          'source_text': 'Hi',
          'translated_text': 'Chào',
          'direction': 'invalid_dir',
          'latency_ms': 20,
          'created_at_ms': 1000,
        },
        <String, dynamic>{
          'source_text': 'Hi',
          'translated_text': 'Chào',
          'direction': 'enToVi',
          'engine_mode': 'unknown_engine',
          'latency_ms': 20,
          'created_at_ms': 1000,
        },
        <String, dynamic>{
          'source_text': 'Hi',
          'translated_text': 'Chào',
          'direction': 'enToVi',
          'latency_ms': '20',
          'created_at_ms': 1000,
        },
      ];
      for (final Map<String, dynamic> map in invalidMaps) {
        expect(() => HistoryRecordModel.fromJson(map), throwsFormatException);
      }
    });
  });
}
