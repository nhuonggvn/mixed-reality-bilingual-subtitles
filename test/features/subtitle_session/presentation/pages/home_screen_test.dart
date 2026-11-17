import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/pages/home_screen.dart';

void main() {
  testWidgets('HomeScreen hiển thị đầy đủ các thẻ thiết bị, điều khiển và xem trước', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    await _pumpHomeScreen(tester, repository: fakeRepo);

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.processingDeviceName), findsOneWidget);
    expect(find.text(AppConstants.displayDeviceName), findsOneWidget);
    expect(find.text('Trạm phát Gateway HTTPS / WSS'), findsOneWidget);
    expect(find.text('Khung xem trước phụ đề song ngữ'), findsOneWidget);
    expect(find.text('Tiến độ triển khai đồ án'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen không tràn giao diện ở màn hình 320dp và cỡ chữ 1.6x khi tắt', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cài đặt phóng to chữ của hệ thống
    );

    expect(find.text(AppConstants.processingDeviceName), findsOneWidget);
    expect(find.text(AppConstants.displayDeviceName), findsOneWidget);
    expect(find.text('Bật Trạm Phát HTTPS / WSS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bật trạm phát trên màn hình 320dp cỡ chữ 1.6x hiện đủ 3 nút và không tràn', (
    WidgetTester tester,
  ) async {
    final _FakeHomeGatewayRepository fakeRepo = _FakeHomeGatewayRepository();
    await _pumpHomeScreen(
      tester,
      repository: fakeRepo,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cài đặt phóng to chữ của hệ thống
    );

    final Finder startButton = find.text('Bật Trạm Phát HTTPS / WSS');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('Gửi Phụ Đề Thử Sang Kính'), findsOneWidget);
    expect(find.text('Đo Độ Trễ Ping RTT'), findsOneWidget);
    expect(find.text('Tắt Trạm Phát'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Hàm hỗ trợ dựng HomeScreen với kho lưu trữ giả lập và tỷ lệ chữ tùy chỉnh.
Future<void> _pumpHomeScreen(
  WidgetTester tester, {
  required MrGatewayRepository repository,
  Size? surfaceSize,
  double textScaleFactor = 1.0,
}) async {
  if (surfaceSize != null) {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScaleFactor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: HomeScreen(gatewayRepository: repository),
    ),
  );
  await tester.pumpAndSettle();
}

/// Kho lưu trữ giả lập gọn nhẹ giúp kiểm thử HomeScreen không mở cổng mạng thật.
class _FakeHomeGatewayRepository implements MrGatewayRepository {
  final StreamController<GatewayStatus> _controller =
      StreamController<GatewayStatus>.broadcast();
  GatewayStatus _status = const GatewayStatus.initial();

  @override
  Stream<GatewayStatus> watchStatus() => _controller.stream;

  @override
  GatewayStatus get currentStatus => _status;

  @override
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  }) async {
    _status = GatewayStatus(
      isRunning: true,
      hostIp: '192.168.43.1',
      port: port,
      connectedClients: 0,
    );
    _controller.add(_status);
    return _status;
  }

  @override
  Future<void> stopServer() async {
    _status = _status.copyWith(isRunning: false, connectedClients: 0);
    _controller.add(_status);
  }

  @override
  Future<void> broadcastSubtitle(SubtitlePacket packet) async {}

  @override
  Future<int?> measurePingRtt() async => 12;

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
