import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/models/history_record_model.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  group('HistoryLocalDataSource với InMemoryHistoryDatabaseDriver', () {
    test('Thực hiện CRUD và tìm kiếm từ khóa theo thời gian mới nhất', () async {
      final HistoryLocalDataSource dataSource = HistoryLocalDataSource(
        driver: InMemoryHistoryDatabaseDriver(),
      );
      final HistoryRecordModel first = await dataSource.insertRecord(
        _sampleModel('Hello world', 'Xin chào thế giới', 1000),
      );
      final HistoryRecordModel second = await dataSource.insertRecord(
        _sampleModel('Mixed reality glass', 'Kính thực tế hỗn hợp', 2000),
      );

      final List<HistoryRecordModel> all = await dataSource.fetchRecords();
      expect(all.length, 2);
      expect(all.first.id, second.id);

      final List<HistoryRecordModel> searched = await dataSource.fetchRecords(
        query: 'kính',
      );
      expect(searched.length, 1);
      expect(searched.first.id, second.id);

      await dataSource.deleteRecord(first.id!);
      expect((await dataSource.fetchRecords()).length, 1);

      await dataSource.clearAllRecords();
      expect(await dataSource.fetchRecords(), isEmpty);
      await dataSource.dispose();
    });
  });

  group('SqfliteHistoryDatabaseDriver kiểm chứng lệnh SQL và fallback', () {
    test('Gọi đúng bảng và câu lệnh SQL qua Database giả lập', () async {
      final _FakeSqlDatabase fakeDb = _FakeSqlDatabase();
      final SqfliteHistoryDatabaseDriver driver = SqfliteHistoryDatabaseDriver(
        databaseOpener: () async => fakeDb,
      );

      final int id = await driver.insertRow(<String, Object?>{
        HistoryRecordModel.columnSourceText: 'Test',
      });
      await driver.queryRows(query: 'Test');
      await driver.deleteById(id);
      await driver.deleteAll();
      await driver.close();

      expect(id, 1);
      expect(fakeDb.insertedTables, <String>[AppConstants.historyTableName]);
      expect(fakeDb.lastWhereClause, contains('LIKE'));
      expect(fakeDb.lastWhereArgs, <Object?>['%Test%', '%Test%']);
      expect(fakeDb.deletedIds, <int>[1]);
      expect(fakeDb.deletedAllCount, 1);
      expect(fakeDb.closed, true);
    });

    test('Tự động chuyển sang InMemory khi thiếu plugin SQLite', () async {
      final SqfliteHistoryDatabaseDriver driver = SqfliteHistoryDatabaseDriver(
        databaseOpener: () async => throw MissingPluginException('no sqflite'),
      );
      final int id = await driver.insertRow(<String, Object?>{
        HistoryRecordModel.columnSourceText: 'Fallback',
        HistoryRecordModel.columnTranslatedText: 'Dự phòng',
        HistoryRecordModel.columnDirection: 'enToVi',
        HistoryRecordModel.columnEngineMode: 'offline_mlkit',
        HistoryRecordModel.columnLatencyMs: 25,
        HistoryRecordModel.columnCreatedAtMs: 3000,
      });
      final List<Map<String, Object?>> rows = await driver.queryRows();
      expect(id, 1);
      expect(rows.length, 1);
      await driver.close();
    });
  });
}

HistoryRecordModel _sampleModel(String source, String translated, int timeMs) {
  return HistoryRecordModel(
    sourceText: source,
    translatedText: translated,
    direction: LanguageDirection.enToVi,
    engineMode: TranslationEngineMode.offlineMlKit,
    translationLatencyMs: 28,
    createdAtMs: timeMs,
  );
}

/// Đối tượng Database giả lập ghi nhận toàn bộ truy vấn SQL để kiểm chứng.
class _FakeSqlDatabase implements Database {
  final List<String> insertedTables = <String>[];
  final List<int> deletedIds = <int>[];
  String? lastWhereClause;
  List<Object?>? lastWhereArgs;
  int deletedAllCount = 0;
  bool closed = false;

  @override
  bool get isOpen => !closed;

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    insertedTables.add(table);
    return 1;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    lastWhereClause = where;
    lastWhereArgs = whereArgs;
    return <Map<String, Object?>>[];
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    if (where != null && whereArgs != null && whereArgs.isNotEmpty) {
      deletedIds.add(whereArgs.first! as int);
      return 1;
    }
    deletedAllCount++;
    return 1;
  }

  @override
  Future<void> close() async {
    closed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
