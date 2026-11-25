import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/models/gateway_message_model.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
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

    test('Mã hóa và giải mã gói tin config cho cả smoothLerp và worldLocked', () {
      const SpatialDisplayConfig smoothConfig = SpatialDisplayConfig(
        mode: SpatialAnchorMode.smoothLerp,
        lerpFactor: 0.08,
        distanceMeters: 1.35,
        recenter: false,
        sentAtEpochMs: 1730000003000,
      );
      const SpatialDisplayConfig lockedConfig = SpatialDisplayConfig(
        mode: SpatialAnchorMode.worldLocked,
        lerpFactor: 0.12,
        distanceMeters: 1.5,
        recenter: true,
        fontScale: 1.3,
        verticalOffsetMeters: -0.05,
        sentAtEpochMs: 1730000004000,
      );

      _expectRoundTripConfig(smoothConfig, 'smooth_lerp', false);
      _expectRoundTripConfig(lockedConfig, 'world_locked', true);
    });

    test('Gói tin config giải mã tương thích ngược JSON cũ chỉ có 4 trường', () {
      const String legacyJson =
          '{"type":"config","sentAt":1730000005000,"mode":"smooth_lerp",'
          '"lerpFactor":0.08,"distance":1.35,"recenter":false}';
      final GatewayMessageModel decoded =
          GatewayMessageModel.fromJsonString(legacyJson);

      expect(decoded.fontScale, AppConstants.defaultFontScale);
      expect(decoded.verticalOffsetMeters, AppConstants.defaultVerticalOffsetM);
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

    test('Ném FormatException khi gói config có mode hoặc kiểu dữ liệu sai', () {
      const List<String> invalidConfigPayloads = <String>[
        '{"type":"config","sentAt":1000,"mode":"invalid_mode","lerpFactor":0.08,"distance":1.35,"recenter":false}',
        '{"type":"config","sentAt":1000,"mode":"smooth_lerp","lerpFactor":"0.08","distance":1.35,"recenter":false}',
        '{"type":"config","sentAt":1000,"mode":"world_locked","lerpFactor":0.08,"distance":1.35,"recenter":"true"}',
      ];
      for (final String payload in invalidConfigPayloads) {
        expect(
          () => GatewayMessageModel.fromJsonString(payload),
          throwsFormatException,
        );
      }
    });
  });
}

/// Kiểm tra mã hóa và giải mã khứ hồi một cấu hình hiển thị không gian 3D.
void _expectRoundTripConfig(
  SpatialDisplayConfig config,
  String expectedMode,
  bool expectedRecenter,
) {
  final GatewayMessageModel model =
      GatewayMessageModel.fromDisplayConfig(config);
  final GatewayMessageModel decoded =
      GatewayMessageModel.fromJsonString(model.toJsonString());

  expect(decoded, model);
  expect(decoded.type, GatewayMessageType.config);
  expect(decoded.anchorMode, expectedMode);
  expect(decoded.lerpFactor, config.lerpFactor);
  expect(decoded.distanceMeters, config.distanceMeters);
  expect(decoded.recenter, expectedRecenter);
  expect(decoded.fontScale, config.fontScale);
  expect(decoded.verticalOffsetMeters, config.verticalOffsetMeters);
}
