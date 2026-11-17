import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/gateway_asset_loader.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/local_ip_resolver.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/mr_gateway_data_source.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/models/gateway_message_model.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';

void main() {
  late MrGatewayDataSource dataSource;
  final List<HttpClient> openedClients = <HttpClient>[];
  final List<WebSocket> openedSockets = <WebSocket>[];

  setUp(() {
    HttpOverrides.global = null;
    dataSource = MrGatewayDataSource(
      assetLoader: const GatewayAssetLoader.fileSystem(),
      ipResolver: LocalIpResolver(
        entriesProvider: () async => const <NetworkAddressEntry>[],
      ),
    );
  });

  tearDown(() async {
    for (final WebSocket socket in openedSockets) {
      await socket.close();
    }
    openedSockets.clear();
    for (final HttpClient client in openedClients) {
      client.close(force: true);
    }
    openedClients.clear();
    await dataSource.dispose();
  });

  test('Mở cổng HTTPS, phục vụ GET / và GET /health, dừng và mở lại thành công', () async {
    final GatewayStatus started = await dataSource.startServer(port: 0);
    expect(started.isRunning, true);
    expect(started.port, greaterThan(0));

    final HttpClient client = _createSelfSignedHttpClient(openedClients);
    final _HttpTestResponse rootResponse =
        await _getHttps(client, started.port, '/');
    final _HttpTestResponse healthResponse =
        await _getHttps(client, started.port, '/health');

    expect(rootResponse.statusCode, HttpStatus.ok);
    expect(rootResponse.body.contains('<html'), true);
    expect(healthResponse.statusCode, HttpStatus.ok);
    expect(healthResponse.body.contains('"status":"ok"'), true);

    await dataSource.stopServer();
    expect(dataSource.currentStatus.isRunning, false);

    final GatewayStatus restarted = await dataSource.startServer(port: 0);
    expect(restarted.isRunning, true);
  });

  test('Kết nối WSS, tăng connectedClients và phát sóng gói phụ đề song ngữ', () async {
    final GatewayStatus started = await dataSource.startServer(port: 0);
    final HttpClient client = _createSelfSignedHttpClient(openedClients);
    final WebSocket socket = await _connectWebSocket(
      client,
      started.port,
      openedSockets,
    );
    await _waitForClientCount(dataSource, 1);

    final Completer<String> receivedPayload = Completer<String>();
    socket.listen((dynamic data) {
      if (data is String && data.contains('"type":"subtitle"') && !receivedPayload.isCompleted) {
        receivedPayload.complete(data);
      }
    });

    const SubtitlePacket packet = SubtitlePacket(
      sequenceId: 1,
      sourceText: 'Hello Meta Quest',
      translatedText: 'Xin chào Meta Quest',
      isFinal: true,
      sentAtEpochMs: 1730000002000,
    );
    await dataSource.broadcastSubtitle(packet);

    final String rawJson =
        await receivedPayload.future.timeout(const Duration(seconds: 3));
    final GatewayMessageModel decoded =
        GatewayMessageModel.fromJsonString(rawJson);
    expect(decoded.sourceText, 'Hello Meta Quest');
    expect(decoded.translatedText, 'Xin chào Meta Quest');
    expect(decoded.sequenceId, 1);
  });

  test('Đo measurePingRtt khi client phản hồi pong trả về RTT hợp lệ', () async {
    final GatewayStatus started = await dataSource.startServer(port: 0);
    final HttpClient client = _createSelfSignedHttpClient(openedClients);
    final WebSocket socket = await _connectWebSocket(
      client,
      started.port,
      openedSockets,
    );
    await _waitForClientCount(dataSource, 1);

    socket.listen((dynamic data) {
      if (data is! String) {
        return;
      }
      final GatewayMessageModel incoming =
          GatewayMessageModel.fromJsonString(data);
      if (incoming.type == GatewayMessageType.ping) {
        final String pong = GatewayMessageModel.pong(
          pingId: incoming.pingId ?? '0',
          sentAtEpochMs: incoming.sentAtEpochMs,
        ).toJsonString();
        socket.add(pong);
      }
    });

    final int? rtt = await dataSource.measurePingRtt();
    expect(rtt, isNotNull);
    expect(rtt!, greaterThanOrEqualTo(0));
    expect(dataSource.currentStatus.lastRttMs, rtt);
  });

  test('Chịu tải chuỗi JSON rác và giảm connectedClients về 0 khi client đóng', () async {
    final GatewayStatus started = await dataSource.startServer(port: 0);
    final HttpClient client = _createSelfSignedHttpClient(openedClients);
    final WebSocket socket = await _connectWebSocket(
      client,
      started.port,
      openedSockets,
    );
    await _waitForClientCount(dataSource, 1);

    socket.add('{not_valid_json_at_all');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(dataSource.currentStatus.isRunning, true);
    expect(dataSource.currentStatus.connectedClients, 1);

    await socket.close();
    await _waitForClientCount(dataSource, 0);
    expect(dataSource.currentStatus.connectedClients, 0);
  });
}

/// Tạo HttpClient bỏ qua lỗi chứng chỉ tự ký khi kiểm thử cục bộ.
HttpClient _createSelfSignedHttpClient(List<HttpClient> registry) {
  final HttpClient client = HttpClient();
  client.badCertificateCallback =
      (X509Certificate cert, String host, int port) => true;
  registry.add(client);
  return client;
}

/// Mở kết nối WebSocket bảo mật tới máy chủ cục bộ đang chạy.
Future<WebSocket> _connectWebSocket(
  HttpClient client,
  int port,
  List<WebSocket> registry,
) async {
  final WebSocket socket = await WebSocket.connect(
    'wss://127.0.0.1:$port/ws',
    customClient: client,
  );
  registry.add(socket);
  return socket;
}

/// Gửi yêu cầu HTTPS GET và thu nhận mã trạng thái cùng nội dung phản hồi.
Future<_HttpTestResponse> _getHttps(
  HttpClient client,
  int port,
  String path,
) async {
  final HttpClientRequest request =
      await client.getUrl(Uri.parse('https://127.0.0.1:$port$path'));
  final HttpClientResponse response = await request.close();
  final String body = await utf8.decodeStream(response);
  return _HttpTestResponse(statusCode: response.statusCode, body: body);
}

/// Đợi cho tới khi số lượng client kết nối đạt giá trị kỳ vọng.
Future<void> _waitForClientCount(
  MrGatewayDataSource dataSource,
  int expectedCount,
) async {
  if (dataSource.currentStatus.connectedClients == expectedCount) {
    return;
  }
  await dataSource
      .watchStatus()
      .firstWhere(
        (GatewayStatus status) => status.connectedClients == expectedCount,
      )
      .timeout(const Duration(seconds: 3));
}

/// Kết quả phản hồi HTTP gọn nhẹ dùng trong bài kiểm thử.
class _HttpTestResponse {
  final int statusCode;
  final String body;

  const _HttpTestResponse({
    required this.statusCode,
    required this.body,
  });
}
