import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/models/gateway_message_model.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';

void main() {
  group('GatewayMessageModel mã hóa và giải mã chuẩn', () {
    test('Mã hóa và giải mã gói tin subtitle giữ nguyên toàn bộ dữ liệu', () {
      const SubtitlePacket packet = SubtitlePacket(
        sequenceId: 7,
        sourceText: 'Good morning everyone',
        translatedText: 'Chào buổi sáng mọi người',
        isFinal: true,
        sentAtEpochMs: 1730000000000,
      );
      final GatewayMessageModel model =
          GatewayMessageModel.fromSubtitlePacket(packet);
      final GatewayMessageModel decoded =
          GatewayMessageModel.fromJsonString(model.toJsonString());

      expect(decoded, model);
      expect(decoded.type, GatewayMessageType.subtitle);
      expect(decoded.sequenceId, 7);
      expect(decoded.sourceText, 'Good morning everyone');
      expect(decoded.translatedText, 'Chào buổi sáng mọi người');
      expect(decoded.isFinal, true);
    });

    test('Mã hóa và giải mã gói tin ping và pong khớp pingId và sentAt', () {
      final GatewayMessageModel ping = GatewayMessageModel.ping(
        pingId: 'ping_1',
        sentAtEpochMs: 1730000001234,
      );
      final GatewayMessageModel pong = GatewayMessageModel.pong(
        pingId: 'ping_1',
        sentAtEpochMs: 1730000001234,
      );

      final GatewayMessageModel decodedPing =
          GatewayMessageModel.fromJsonString(ping.toJsonString());
      final GatewayMessageModel decodedPong =
          GatewayMessageModel.fromJsonString(pong.toJsonString());

      expect(decodedPing, ping);
      expect(decodedPong, pong);
    });
  });

  group('GatewayMessageModel kiểm tra dữ liệu lỗi', () {
    test('Ném FormatException với chuỗi JSON lỗi cú pháp hoặc không phải Map', () {
      expect(
        () => GatewayMessageModel.fromJsonString('{invalid json'),
        throwsFormatException,
      );
      expect(
        () => GatewayMessageModel.fromJsonString('[1, 2, 3]'),
        throwsFormatException,
      );
    });

    test('Ném FormatException khi thiếu trường hoặc sai kiểu dữ liệu subtitle', () {
      const List<String> invalidPayloads = <String>[
        '{"type":"subtitle","sentAt":1000,"seq":1,"sourceText":"Hi","isFinal":true}',
        '{"type":"subtitle","sentAt":"1000","seq":1,"sourceText":"Hi","translatedText":"Chào","isFinal":true}',
        '{"type":"subtitle","sentAt":1000,"seq":"1","sourceText":"Hi","translatedText":"Chào","isFinal":true}',
        '{"type":"subtitle","sentAt":1000,"seq":1,"sourceText":"Hi","translatedText":"Chào","isFinal":"true"}',
      ];
      for (final String payload in invalidPayloads) {
        expect(
          () => GatewayMessageModel.fromJsonString(payload),
          throwsFormatException,
        );
      }
    });

    test('Ném FormatException khi type không hợp lệ hoặc pingId rỗng', () {
      const List<String> invalidControlPayloads = <String>[
        '{"type":"unknown","sentAt":1000,"pingId":"1"}',
        '{"type":"ping","sentAt":1000,"pingId":""}',
        '{"type":"pong","sentAt":1000,"pingId":123}',
      ];
      for (final String payload in invalidControlPayloads) {
        expect(
          () => GatewayMessageModel.fromJsonString(payload),
          throwsFormatException,
        );
      }
    });
  });
}
