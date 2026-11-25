import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Mô hình ánh xạ bản ghi lịch sử phụ đề với bảng SQLite và JSON.
class HistoryRecordModel extends SubtitleHistoryRecord {
  /// Tên cột khóa chính trong bảng lịch sử SQLite.
  static const String columnId = 'id';

  /// Tên cột lưu văn bản gốc.
  static const String columnSourceText = 'source_text';

  /// Tên cột lưu văn bản đã dịch.
  static const String columnTranslatedText = 'translated_text';

  /// Tên cột lưu chiều dịch song ngữ.
  static const String columnDirection = 'direction';

  /// Tên cột lưu chế độ bộ dịch đã sử dụng.
  static const String columnEngineMode = 'engine_mode';

  /// Tên cột lưu độ trễ xử lý dịch tính bằng mili-giây.
  static const String columnLatencyMs = 'latency_ms';

  /// Tên cột lưu dấu thời gian tạo bản ghi tính bằng mili-giây Unix.
  static const String columnCreatedAtMs = 'created_at_ms';

  const HistoryRecordModel({
    super.id,
    required super.sourceText,
    required super.translatedText,
    required super.direction,
    super.engineMode = TranslationEngineMode.offlineMlKit,
    required super.translationLatencyMs,
    required super.createdAtMs,
  });

  /// Chuyển đổi thực thể tầng Domain sang mô hình tầng Data.
  factory HistoryRecordModel.fromEntity(SubtitleHistoryRecord entity) {
    return HistoryRecordModel(
      id: entity.id,
      sourceText: entity.sourceText,
      translatedText: entity.translatedText,
      direction: entity.direction,
      engineMode: entity.engineMode,
      translationLatencyMs: entity.translationLatencyMs,
      createdAtMs: entity.createdAtMs,
    );
  }

  /// Tạo bản sao mô hình ở dạng thực thể thuần tầng Domain.
  SubtitleHistoryRecord toEntity() {
    return SubtitleHistoryRecord(
      id: id,
      sourceText: sourceText,
      translatedText: translatedText,
      direction: direction,
      engineMode: engineMode,
      translationLatencyMs: translationLatencyMs,
      createdAtMs: createdAtMs,
    );
  }

  /// Giải mã bản ghi từ một hàng dữ liệu đọc ra từ SQLite.
  factory HistoryRecordModel.fromSqlMap(Map<String, Object?> map) =>
      _fromRawMap(map);

  /// Giải mã bản ghi từ đối tượng JSON.
  factory HistoryRecordModel.fromJson(Map<String, dynamic> json) =>
      _fromRawMap(json);

  /// Chuyển đổi bản ghi sang Map dùng cho lệnh chèn hoặc cập nhật SQLite.
  Map<String, Object?> toSqlMap({bool includeId = false}) {
    final Map<String, Object?> map = <String, Object?>{
      columnSourceText: sourceText,
      columnTranslatedText: translatedText,
      columnDirection: direction.name,
      columnEngineMode: engineMode.wireValue,
      columnLatencyMs: translationLatencyMs,
      columnCreatedAtMs: createdAtMs,
    };
    if (includeId && id != null) {
      map[columnId] = id;
    }
    return map;
  }

  /// Chuyển đổi bản ghi sang đối tượng JSON đầy đủ các trường.
  Map<String, dynamic> toJson() => toSqlMap(includeId: true);

  /// Giải mã dữ liệu từ Map chung phục vụ cả SQLite và JSON.
  static HistoryRecordModel _fromRawMap(Map<String, Object?> map) {
    final Object? rawId = map[columnId];
    if (rawId != null && rawId is! int) {
      throw const FormatException('Trường id của bản ghi lịch sử không hợp lệ');
    }
    return HistoryRecordModel(
      id: rawId as int?,
      sourceText: _requireString(map[columnSourceText], columnSourceText),
      translatedText: _requireString(
        map[columnTranslatedText],
        columnTranslatedText,
      ),
      direction: _parseDirection(map[columnDirection]),
      engineMode: _parseEngineMode(map[columnEngineMode]),
      translationLatencyMs: _requireInt(map[columnLatencyMs], columnLatencyMs),
      createdAtMs: _requireInt(map[columnCreatedAtMs], columnCreatedAtMs),
    );
  }

  /// Kiểm tra và lấy giá trị chuỗi bắt buộc từ Map dữ liệu.
  static String _requireString(Object? value, String fieldName) {
    if (value is! String) {
      throw FormatException('Thiếu hoặc sai kiểu trường $fieldName');
    }
    return value;
  }

  /// Kiểm tra và lấy giá trị số nguyên bắt buộc từ Map dữ liệu.
  static int _requireInt(Object? value, String fieldName) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    throw FormatException('Thiếu hoặc sai kiểu trường $fieldName');
  }

  /// Giải mã chuỗi chiều dịch song ngữ từ cơ sở dữ liệu hoặc JSON.
  static LanguageDirection _parseDirection(Object? raw) {
    if (raw is! String) {
      throw const FormatException('Trường direction không hợp lệ');
    }
    if (raw == LanguageDirection.enToVi.name || raw == 'en_to_vi') {
      return LanguageDirection.enToVi;
    }
    if (raw == LanguageDirection.viToEn.name || raw == 'vi_to_en') {
      return LanguageDirection.viToEn;
    }
    throw const FormatException('Giá trị direction không được hỗ trợ');
  }

  /// Giải mã chuỗi chế độ bộ dịch từ cơ sở dữ liệu hoặc JSON.
  static TranslationEngineMode _parseEngineMode(Object? raw) {
    if (raw == null) {
      return TranslationEngineMode.offlineMlKit;
    }
    if (raw is! String) {
      throw const FormatException('Trường engine_mode không hợp lệ');
    }
    return TranslationEngineMode.fromWireValue(raw);
  }
}
