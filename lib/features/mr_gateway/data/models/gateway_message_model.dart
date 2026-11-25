import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';

/// Phân loại thông điệp trao đổi qua kênh WebSocket giữa điện thoại và kính.
enum GatewayMessageType { subtitle, ping, pong, config }

/// Mô hình tuần tự hóa gói tin JSON truyền qua trạm phát Gateway.
class GatewayMessageModel extends Equatable {
  /// Loại thông điệp (phụ đề, ping, pong hoặc cấu hình không gian).
  final GatewayMessageType type;

  /// Dấu thời gian gửi tính theo mili-giây từ kỷ nguyên Unix.
  final int sentAtEpochMs;

  /// Số thứ tự của gói phụ đề.
  final int? sequenceId;

  /// Nội dung văn bản gốc chưa dịch.
  final String? sourceText;

  /// Nội dung văn bản đã dịch song ngữ.
  final String? translatedText;

  /// Cho biết câu phụ đề đã chốt hay còn đang nhận dạng.
  final bool? isFinal;

  /// Mã định danh dùng để đối chiếu cặp gói tin ping và pong.
  final String? pingId;

  /// Chế độ neo không gian 3D truyền qua chuỗi định danh.
  final String? anchorMode;

  /// Hệ số bám mượt LERP cho chế độ bám hướng nhìn.
  final double? lerpFactor;

  /// Khoảng cách từ mắt người đeo tới bảng phụ đề tính bằng mét.
  final double? distanceMeters;

  /// Cờ yêu cầu đặt lại bảng phụ đề về ngay trước hướng nhìn hiện tại.
  final bool? recenter;

  /// Tỷ lệ phóng chữ hiển thị trên bảng phụ đề 3D.
  final double? fontScale;

  /// Độ lệch theo trục dọc so với tầm mắt tính bằng mét.
  final double? verticalOffsetMeters;

  const GatewayMessageModel({
    required this.type,
    required this.sentAtEpochMs,
    this.sequenceId,
    this.sourceText,
    this.translatedText,
    this.isFinal,
    this.pingId,
    this.anchorMode,
    this.lerpFactor,
    this.distanceMeters,
    this.recenter,
    this.fontScale,
    this.verticalOffsetMeters,
  });

  /// Khởi tạo mô hình thông điệp phụ đề từ thực thể tầng Domain.
  factory GatewayMessageModel.fromSubtitlePacket(SubtitlePacket packet) {
    return GatewayMessageModel(
      type: GatewayMessageType.subtitle,
      sentAtEpochMs: packet.sentAtEpochMs,
      sequenceId: packet.sequenceId,
      sourceText: packet.sourceText,
      translatedText: packet.translatedText,
      isFinal: packet.isFinal,
    );
  }

  /// Khởi tạo mô hình thông điệp cấu hình hiển thị không gian 3D.
  factory GatewayMessageModel.fromDisplayConfig(SpatialDisplayConfig config) {
    return GatewayMessageModel(
      type: GatewayMessageType.config,
      sentAtEpochMs: config.sentAtEpochMs,
      anchorMode: config.mode.wireValue,
      lerpFactor: config.lerpFactor,
      distanceMeters: config.distanceMeters,
      recenter: config.recenter,
      fontScale: config.fontScale,
      verticalOffsetMeters: config.verticalOffsetMeters,
    );
  }

  /// Khởi tạo gói tin kiểm tra nhịp tim kết nối từ máy chủ hoặc kính.
  factory GatewayMessageModel.ping({
    required String pingId,
    required int sentAtEpochMs,
  }) {
    return GatewayMessageModel(
      type: GatewayMessageType.ping,
      sentAtEpochMs: sentAtEpochMs,
      pingId: pingId,
    );
  }

  /// Khởi tạo gói tin phản hồi nhịp tim kèm dấu thời gian ban đầu.
  factory GatewayMessageModel.pong({
    required String pingId,
    required int sentAtEpochMs,
  }) {
    return GatewayMessageModel(
      type: GatewayMessageType.pong,
      sentAtEpochMs: sentAtEpochMs,
      pingId: pingId,
    );
  }

  /// Giải mã chuỗi JSON thô và kiểm tra chặt chẽ kiểu dữ liệu các trường.
  factory GatewayMessageModel.fromJsonString(String rawJson) {
    final Map<String, dynamic> decoded = _decodeJsonMap(rawJson);
    final Object? rawType = decoded['type'];
    final Object? sentAt = decoded['sentAt'];
    if (rawType is! String || sentAt is! int) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    switch (rawType) {
      case 'subtitle':
        return _parseSubtitle(decoded, sentAt);
      case 'ping':
        return _parseControl(GatewayMessageType.ping, decoded, sentAt);
      case 'pong':
        return _parseControl(GatewayMessageType.pong, decoded, sentAt);
      case 'config':
        return _parseConfig(decoded, sentAt);
      default:
        throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
  }

  /// Chuyển đổi thông điệp thành cấu trúc Map sẵn sàng mã hóa JSON.
  Map<String, dynamic> toJsonMap() {
    if (type == GatewayMessageType.subtitle) {
      return <String, dynamic>{
        'type': 'subtitle',
        'seq': sequenceId,
        'sourceText': sourceText,
        'translatedText': translatedText,
        'isFinal': isFinal,
        'sentAt': sentAtEpochMs,
      };
    }
    if (type == GatewayMessageType.config) {
      return <String, dynamic>{
        'type': 'config',
        'mode': anchorMode,
        'lerpFactor': lerpFactor,
        'distance': distanceMeters,
        'recenter': recenter,
        'fontScale': fontScale,
        'verticalOffset': verticalOffsetMeters,
        'sentAt': sentAtEpochMs,
      };
    }
    return <String, dynamic>{
      'type': type.name,
      'pingId': pingId,
      'sentAt': sentAtEpochMs,
    };
  }

  /// Mã hóa thông điệp thành chuỗi JSON chuẩn UTF-8.
  String toJsonString() => jsonEncode(toJsonMap());

  @override
  List<Object?> get props => <Object?>[
        type,
        sentAtEpochMs,
        sequenceId,
        sourceText,
        translatedText,
        isFinal,
        pingId,
        anchorMode,
        lerpFactor,
        distanceMeters,
        recenter,
        fontScale,
        verticalOffsetMeters,
      ];

  /// Giải mã chuỗi JSON thành đối tượng Map hợp lệ.
  static Map<String, dynamic> _decodeJsonMap(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    return decoded;
  }

  /// Kiểm tra và dựng gói tin phụ đề từ dữ liệu Map đã giải mã.
  static GatewayMessageModel _parseSubtitle(
    Map<String, dynamic> map,
    int sentAt,
  ) {
    final Object? seq = map['seq'];
    final Object? sourceText = map['sourceText'];
    final Object? translatedText = map['translatedText'];
    final Object? isFinal = map['isFinal'];
    if (seq is! int ||
        sourceText is! String ||
        translatedText is! String ||
        isFinal is! bool) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    return GatewayMessageModel(
      type: GatewayMessageType.subtitle,
      sentAtEpochMs: sentAt,
      sequenceId: seq,
      sourceText: sourceText,
      translatedText: translatedText,
      isFinal: isFinal,
    );
  }

  /// Kiểm tra và dựng gói tin điều khiển ping hoặc pong từ dữ liệu Map.
  static GatewayMessageModel _parseControl(
    GatewayMessageType type,
    Map<String, dynamic> map,
    int sentAt,
  ) {
    final Object? pingId = map['pingId'];
    if (pingId is! String || pingId.isEmpty) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    return GatewayMessageModel(
      type: type,
      sentAtEpochMs: sentAt,
      pingId: pingId,
    );
  }

  /// Kiểm tra và dựng gói tin cấu hình không gian từ dữ liệu Map.
  static GatewayMessageModel _parseConfig(
    Map<String, dynamic> map,
    int sentAt,
  ) {
    final Object? mode = map['mode'];
    final Object? lerp = map['lerpFactor'];
    final Object? distance = map['distance'];
    final Object? recenter = map['recenter'];
    final bool isValidMode = mode == 'smooth_lerp' || mode == 'world_locked';
    if (!isValidMode || lerp is! num || distance is! num || recenter is! bool) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    final double fontScale = _parseOptionalDouble(
      map['fontScale'],
      AppConstants.defaultFontScale,
    );
    final double verticalOffset = _parseOptionalDouble(
      map['verticalOffset'],
      AppConstants.defaultVerticalOffsetM,
    );
    return GatewayMessageModel(
      type: GatewayMessageType.config,
      sentAtEpochMs: sentAt,
      anchorMode: mode as String,
      lerpFactor: lerp.toDouble(),
      distanceMeters: distance.toDouble(),
      recenter: recenter,
      fontScale: fontScale,
      verticalOffsetMeters: verticalOffset,
    );
  }

  /// Giải mã giá trị số thực tùy chọn hoặc trả về mặc định nếu trường bằng null.
  static double _parseOptionalDouble(Object? raw, double fallback) {
    if (raw == null) {
      return fallback;
    }
    if (raw is! num) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    return raw.toDouble();
  }
}

