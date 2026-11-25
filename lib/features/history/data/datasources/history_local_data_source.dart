import 'dart:async';

import 'package:flutter/services.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/history/data/models/history_record_model.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Giao diện trừu tượng thao tác cơ sở dữ liệu lịch sử phục vụ kiểm thử.
abstract class HistoryDatabaseDriver {
  /// Chèn một dòng mới vào bảng lịch sử và trả về khóa chính tự tăng.
  Future<int> insertRow(Map<String, Object?> values);

  /// Truy vấn danh sách dòng theo từ khóa tìm kiếm, sắp xếp mới nhất trước.
  Future<List<Map<String, Object?>>> queryRows({String query = ''});

  /// Xóa một dòng theo khóa chính và trả về số dòng đã bị xóa.
  Future<int> deleteById(int id);

  /// Xóa toàn bộ dữ liệu trong bảng lịch sử và trả về số dòng đã xóa.
  Future<int> deleteAll();

  /// Đóng kết nối cơ sở dữ liệu hoặc giải phóng bộ đệm tạm.
  Future<void> close();
}

/// Bộ đệm bộ nhớ tạm dùng dự phòng khi môi trường test không có plugin SQLite.
class InMemoryHistoryDatabaseDriver implements HistoryDatabaseDriver {
  final List<Map<String, Object?>> _rows = <Map<String, Object?>>[];
  int _nextId = 1;

  @override
  Future<int> insertRow(Map<String, Object?> values) async {
    final int id = _nextId++;
    final Map<String, Object?> row = Map<String, Object?>.from(values);
    row[HistoryRecordModel.columnId] = id;
    _rows.add(row);
    return id;
  }

  @override
  Future<List<Map<String, Object?>>> queryRows({String query = ''}) async {
    final String keyword = query.trim().toLowerCase();
    final List<Map<String, Object?>> filtered = _rows
        .where((Map<String, Object?> row) => _matchesKeyword(row, keyword))
        .map((Map<String, Object?> row) => Map<String, Object?>.from(row))
        .toList();
    filtered.sort(_compareRowsDesc);
    return filtered;
  }

  @override
  Future<int> deleteById(int id) async {
    final int before = _rows.length;
    _rows.removeWhere(
      (Map<String, Object?> row) => row[HistoryRecordModel.columnId] == id,
    );
    return before - _rows.length;
  }

  @override
  Future<int> deleteAll() async {
    final int count = _rows.length;
    _rows.clear();
    return count;
  }

  @override
  Future<void> close() async {
    _rows.clear();
  }

  /// Kiểm tra bản ghi có khớp từ khóa trên câu gốc hoặc bản dịch hay không.
  bool _matchesKeyword(Map<String, Object?> row, String keyword) {
    if (keyword.isEmpty) {
      return true;
    }
    final String source =
        (row[HistoryRecordModel.columnSourceText] as String? ?? '')
            .toLowerCase();
    final String translated =
        (row[HistoryRecordModel.columnTranslatedText] as String? ?? '')
            .toLowerCase();
    return source.contains(keyword) || translated.contains(keyword);
  }

  /// Sắp xếp bản ghi theo thời gian tạo giảm dần, ưu tiên id lớn hơn nếu trùng.
  int _compareRowsDesc(Map<String, Object?> a, Map<String, Object?> b) {
    final int timeA = a[HistoryRecordModel.columnCreatedAtMs] as int? ?? 0;
    final int timeB = b[HistoryRecordModel.columnCreatedAtMs] as int? ?? 0;
    if (timeB != timeA) {
      return timeB.compareTo(timeA);
    }
    final int idA = a[HistoryRecordModel.columnId] as int? ?? 0;
    final int idB = b[HistoryRecordModel.columnId] as int? ?? 0;
    return idB.compareTo(idA);
  }
}

/// Trình điều khiển SQLite chính thức sử dụng thư viện sqflite.
class SqfliteHistoryDatabaseDriver implements HistoryDatabaseDriver {
  final Future<Database> Function()? databaseOpener;
  Database? _database;
  InMemoryHistoryDatabaseDriver? _fallbackDriver;

  SqfliteHistoryDatabaseDriver({this.databaseOpener});

  @override
  Future<int> insertRow(Map<String, Object?> values) {
    return _runWithFallback<int>(
      (Database db) => db.insert(AppConstants.historyTableName, values),
      (HistoryDatabaseDriver fallback) => fallback.insertRow(values),
    );
  }

  @override
  Future<List<Map<String, Object?>>> queryRows({String query = ''}) {
    return _runWithFallback<List<Map<String, Object?>>>(
      (Database db) => _querySqlite(db, query),
      (HistoryDatabaseDriver fallback) => fallback.queryRows(query: query),
    );
  }

  @override
  Future<int> deleteById(int id) {
    return _runWithFallback<int>(
      (Database db) => db.delete(
        AppConstants.historyTableName,
        where: '${HistoryRecordModel.columnId} = ?',
        whereArgs: <Object?>[id],
      ),
      (HistoryDatabaseDriver fallback) => fallback.deleteById(id),
    );
  }

  @override
  Future<int> deleteAll() {
    return _runWithFallback<int>(
      (Database db) => db.delete(AppConstants.historyTableName),
      (HistoryDatabaseDriver fallback) => fallback.deleteAll(),
    );
  }

  @override
  Future<void> close() async {
    final InMemoryHistoryDatabaseDriver? fallback = _fallbackDriver;
    if (fallback != null) {
      await fallback.close();
      return;
    }
    final Database? db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// Thực thi thao tác SQLite hoặc tự chuyển sang bộ nhớ tạm nếu thiếu plugin.
  Future<T> _runWithFallback<T>(
    Future<T> Function(Database db) dbAction,
    Future<T> Function(HistoryDatabaseDriver fallback) fallbackAction,
  ) async {
    final InMemoryHistoryDatabaseDriver? existingFallback = _fallbackDriver;
    if (existingFallback != null) {
      return fallbackAction(existingFallback);
    }
    try {
      final Database db = await _ensureDatabase();
      return await dbAction(db);
    } on MissingPluginException {
      return fallbackAction(_activateFallback());
    } on StateError {
      return fallbackAction(_activateFallback());
    }
  }

  /// Mở hoặc trả về thực thể Database đã mở sẵn.
  Future<Database> _ensureDatabase() async {
    final Database? existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final Future<Database> Function()? opener = databaseOpener;
    final Database opened = opener != null
        ? await opener()
        : await _openDefaultDatabase();
    _database = opened;
    return opened;
  }

  /// Mở tệp cơ sở dữ liệu SQLite chuẩn trên bộ nhớ ứng dụng.
  Future<Database> _openDefaultDatabase() async {
    final String databasesDir = await getDatabasesPath();
    final String dbPath = p.join(databasesDir, AppConstants.historyDatabaseName);
    return openDatabase(dbPath, version: 1, onCreate: _createSchema);
  }

  /// Khởi tạo bảng lịch sử và chỉ mục thời gian khi tạo mới cơ sở dữ liệu.
  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${AppConstants.historyTableName} (
        ${HistoryRecordModel.columnId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${HistoryRecordModel.columnSourceText} TEXT NOT NULL,
        ${HistoryRecordModel.columnTranslatedText} TEXT NOT NULL,
        ${HistoryRecordModel.columnDirection} TEXT NOT NULL,
        ${HistoryRecordModel.columnEngineMode} TEXT NOT NULL,
        ${HistoryRecordModel.columnLatencyMs} INTEGER NOT NULL,
        ${HistoryRecordModel.columnCreatedAtMs} INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_history_created_at
      ON ${AppConstants.historyTableName} (${HistoryRecordModel.columnCreatedAtMs} DESC)
    ''');
  }

  /// Truy vấn bảng lịch sử SQLite theo từ khóa LIKE hoặc lấy toàn bộ.
  Future<List<Map<String, Object?>>> _querySqlite(Database db, String query) {
    final String trimmed = query.trim();
    const String orderBy =
        '${HistoryRecordModel.columnCreatedAtMs} DESC, '
        '${HistoryRecordModel.columnId} DESC';
    if (trimmed.isEmpty) {
      return db.query(AppConstants.historyTableName, orderBy: orderBy);
    }
    final String pattern = '%$trimmed%';
    return db.query(
      AppConstants.historyTableName,
      where:
          '${HistoryRecordModel.columnSourceText} LIKE ? OR '
          '${HistoryRecordModel.columnTranslatedText} LIKE ?',
      whereArgs: <Object?>[pattern, pattern],
      orderBy: orderBy,
    );
  }

  /// Khởi tạo bộ đệm bộ nhớ tạm khi môi trường chạy không hỗ trợ SQLite native.
  HistoryDatabaseDriver _activateFallback() {
    return _fallbackDriver ??= InMemoryHistoryDatabaseDriver();
  }
}

/// Nguồn dữ liệu cục bộ quản lý đọc ghi các bản ghi lịch sử phụ đề.
class HistoryLocalDataSource {
  final HistoryDatabaseDriver _driver;

  HistoryLocalDataSource({HistoryDatabaseDriver? driver})
    : _driver = driver ?? SqfliteHistoryDatabaseDriver();

  /// Chèn bản ghi mới và trả về mô hình đã gắn mã định danh từ cơ sở dữ liệu.
  Future<HistoryRecordModel> insertRecord(HistoryRecordModel record) async {
    try {
      final int insertedId = await _driver.insertRow(
        record.toSqlMap(includeId: false),
      );
      return HistoryRecordModel.fromEntity(record.copyWith(id: insertedId));
    } on StorageFailure {
      rethrow;
    } catch (error) {
      throw StorageFailure('Lỗi lưu bản ghi lịch sử: $error');
    }
  }

  /// Truy vấn danh sách bản ghi lịch sử khớp từ khóa tìm kiếm.
  Future<List<HistoryRecordModel>> fetchRecords({String query = ''}) async {
    try {
      final List<Map<String, Object?>> rows = await _driver.queryRows(
        query: query,
      );
      return rows.map(HistoryRecordModel.fromSqlMap).toList();
    } on StorageFailure {
      rethrow;
    } catch (error) {
      throw StorageFailure('Lỗi đọc danh sách lịch sử: $error');
    }
  }

  /// Xóa một bản ghi lịch sử theo mã định danh.
  Future<void> deleteRecord(int id) async {
    try {
      await _driver.deleteById(id);
    } on StorageFailure {
      rethrow;
    } catch (error) {
      throw StorageFailure('Lỗi xóa bản ghi lịch sử: $error');
    }
  }

  /// Xóa toàn bộ các bản ghi lịch sử hiện có.
  Future<void> clearAllRecords() async {
    try {
      await _driver.deleteAll();
    } on StorageFailure {
      rethrow;
    } catch (error) {
      throw StorageFailure('Lỗi xóa toàn bộ lịch sử: $error');
    }
  }

  /// Đóng kết nối cơ sở dữ liệu khi giải phóng kho lưu trữ.
  Future<void> dispose() async {
    try {
      await _driver.close();
    } on StorageFailure {
      rethrow;
    } catch (error) {
      throw StorageFailure('Lỗi đóng cơ sở dữ liệu lịch sử: $error');
    }
  }
}
