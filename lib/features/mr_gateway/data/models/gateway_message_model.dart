import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';

/// Phân loại thông điệp trao đổi qua kênh WebSocket giữa điện thoại và kính.
enum GatewayMessageType { subtitle, ping, pong }

/// Mô hình tuần tự hóa gói tin JSON truyền qua trạm phát Gateway.
class GatewayMessageModel extends Equatable {
  /// Loại thông điệp (phụ đề, ping hoặc pong).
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

  const GatewayMessageModel({
    required this.type,
    required this.sentAtEpochMs,
    this.sequenceId,
    this.sourceText,
    this.translatedText,
    this.isFinal,
    this.pingId,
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
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Gói tin JSON Gateway không hợp lệ');
    }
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
      ];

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
}

