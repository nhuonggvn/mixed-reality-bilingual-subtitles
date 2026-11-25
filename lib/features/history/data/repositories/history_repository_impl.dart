import 'dart:async';

import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/models/history_record_model.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Triển khai kho lưu trữ lịch sử phụ đề dựa trên nguồn SQLite cục bộ.
class HistoryRepositoryImpl implements HistoryRepository {
  final HistoryLocalDataSource _localDataSource;
  final StreamController<List<SubtitleHistoryRecord>> _recordsController =
      StreamController<List<SubtitleHistoryRecord>>.broadcast();

  bool _isDisposed = false;

  HistoryRepositoryImpl({HistoryLocalDataSource? localDataSource})
    : _localDataSource = localDataSource ?? HistoryLocalDataSource();

  /// Khởi tạo kho lưu trữ với nguồn dữ liệu SQLite mặc định.
  factory HistoryRepositoryImpl.createDefault() => HistoryRepositoryImpl();

  @override
  Stream<List<SubtitleHistoryRecord>> watchRecords() =>
      _recordsController.stream;

  @override
  Future<SubtitleHistoryRecord> saveRecord(SubtitleHistoryRecord record) async {
    final HistoryRecordModel model = HistoryRecordModel.fromEntity(record);
    final HistoryRecordModel saved = await _localDataSource.insertRecord(model);
    await _emitLatestRecords();
    return saved.toEntity();
  }

  @override
  Future<List<SubtitleHistoryRecord>> getRecords({String query = ''}) async {
    final List<HistoryRecordModel> models = await _localDataSource.fetchRecords(
      query: query,
    );
    return models.map((HistoryRecordModel model) => model.toEntity()).toList();
  }

  @override
  Future<void> deleteRecord(int id) async {
    await _localDataSource.deleteRecord(id);
    await _emitLatestRecords();
  }

  @override
  Future<void> clearAllRecords() async {
    await _localDataSource.clearAllRecords();
    _emitRecordsList(const <SubtitleHistoryRecord>[]);
  }

  @override
  Future<String> exportRecordsAsReport({String query = ''}) async {
    final List<SubtitleHistoryRecord> records = await getRecords(query: query);
    final StringBuffer buffer = StringBuffer();
    _appendReportHeader(buffer, query, records);
    _appendLatencyStats(buffer, records);
    _appendRecordList(buffer, records);
    return buffer.toString();
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await _recordsController.close();
    await _localDataSource.dispose();
  }

  /// Đọc lại toàn bộ bản ghi sau thay đổi để đẩy ra luồng theo dõi.
  Future<void> _emitLatestRecords() async {
    if (_isDisposed || _recordsController.isClosed) {
      return;
    }
    try {
      final List<SubtitleHistoryRecord> records = await getRecords();
      _emitRecordsList(records);
    } on StorageFailure {
      rethrow;
    }
  }

  /// Phát danh sách bản ghi mới lên luồng broadcast nếu bộ điều phối còn mở.
  void _emitRecordsList(List<SubtitleHistoryRecord> records) {
    if (_isDisposed || _recordsController.isClosed) {
      return;
    }
    _recordsController.add(records);
  }

  /// Ghi phần tiêu đề và thông tin tổng quan vào báo cáo văn bản.
  void _appendReportHeader(
    StringBuffer buffer,
    String query,
    List<SubtitleHistoryRecord> records,
  ) {
    buffer.writeln('BÁO CÁO LỊCH SỬ PHỤ ĐỀ SONG NGỮ');
    buffer.writeln('Tổng số câu ghi nhận: ${records.length}');
    if (query.trim().isNotEmpty) {
      buffer.writeln('Từ khóa lọc: ${query.trim()}');
    }
    buffer.writeln('----------------------------------------');
  }

  /// Tính và ghi thống kê độ trễ trung bình giữa Offline ML Kit và Cloud REST.
  void _appendLatencyStats(
    StringBuffer buffer,
    List<SubtitleHistoryRecord> records,
  ) {
    final String offlineLine = _formatModeLatencyLine(
      records,
      TranslationEngineMode.offlineMlKit,
    );
    final String cloudLine = _formatModeLatencyLine(
      records,
      TranslationEngineMode.cloudRestApi,
    );
    buffer.writeln(offlineLine);
    buffer.writeln(cloudLine);
    buffer.writeln('----------------------------------------');
  }

  /// Định dạng dòng thống kê số câu và độ trễ trung bình cho một chế độ dịch.
  String _formatModeLatencyLine(
    List<SubtitleHistoryRecord> records,
    TranslationEngineMode mode,
  ) {
    final List<SubtitleHistoryRecord> matched = records
        .where((SubtitleHistoryRecord item) => item.engineMode == mode)
        .toList();
    if (matched.isEmpty) {
      return '${mode.displayLabel}: 0 câu (chưa có dữ liệu)';
    }
    final int totalMs = matched.fold<int>(
      0,
      (int sum, SubtitleHistoryRecord item) => sum + item.translationLatencyMs,
    );
    final double avgMs = totalMs / matched.length;
    return '${mode.displayLabel}: ${matched.length} câu, '
        'độ trễ trung bình ${avgMs.toStringAsFixed(1)} ms';
  }

  /// Ghi danh sách chi tiết từng bản ghi hội thoại vào nội dung báo cáo.
  void _appendRecordList(
    StringBuffer buffer,
    List<SubtitleHistoryRecord> records,
  ) {
    if (records.isEmpty) {
      buffer.writeln('Không có bản ghi lịch sử nào.');
      return;
    }
    for (int i = 0; i < records.length; i++) {
      _appendSingleRecord(buffer, i + 1, records[i]);
    }
  }

  /// Định dạng một bản ghi đơn lẻ kèm thời gian, bộ dịch và nội dung song ngữ.
  void _appendSingleRecord(
    StringBuffer buffer,
    int index,
    SubtitleHistoryRecord record,
  ) {
    final DateTime time = DateTime.fromMillisecondsSinceEpoch(
      record.createdAtMs,
    );
    buffer.writeln(
      '[$index] ${time.toIso8601String()} | ${record.direction.displayLabel} | '
      '${record.engineMode.displayLabel} (${record.translationLatencyMs} ms)',
    );
    buffer.writeln('Gốc: ${record.sourceText}');
    buffer.writeln('Dịch: ${record.translatedText}');
    buffer.writeln();
  }
}
