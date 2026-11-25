import 'dart:async';
import 'dart:io';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/gateway_asset_loader.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/local_ip_resolver.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/models/gateway_message_model.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';

/// Nguồn dữ liệu vận hành máy chủ HTTPS và Secure WebSocket nội bộ trên điện thoại.
class MrGatewayDataSource {
  final GatewayAssetLoader _assetLoader;
  final LocalIpResolver _ipResolver;
  HttpServer? _server;
  final Set<WebSocket> _clients = <WebSocket>{};
  final StreamController<GatewayStatus> _statusController =
      StreamController<GatewayStatus>.broadcast();
  GatewayStatus _currentStatus = const GatewayStatus.initial();
  Timer? _heartbeatTimer;
  Completer<int?>? _pendingPingCompleter;
  int _pingCounter = 0;
  WebXrBundleAssets? _cachedWebAssets;
  SpatialDisplayConfig? _lastDisplayConfig;
  bool _isDisposed = false;

  MrGatewayDataSource({
    GatewayAssetLoader? assetLoader,
    LocalIpResolver? ipResolver,
  })  : _assetLoader = assetLoader ?? const GatewayAssetLoader(),
        _ipResolver = ipResolver ?? const LocalIpResolver();

  /// Luồng phát trạng thái hoạt động của máy chủ Gateway.
  Stream<GatewayStatus> watchStatus() => _statusController.stream;

  /// Trạng thái gần nhất của máy chủ Gateway.
  GatewayStatus get currentStatus => _currentStatus;

  /// Khởi động máy chủ HTTPS và nâng cấp kết nối WebSocket tại cổng chỉ định.
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  }) async {
    try {
      if (_server != null) {
        await stopServer();
      }
      final SecurityContext securityContext =
          await _assetLoader.loadSecurityContext();
      await _loadWebAssets();
      _server = await HttpServer.bindSecure(
        InternetAddress.anyIPv4,
        port,
        securityContext,
        shared: false,
      );
      final List<String> candidateIps =
          await _ipResolver.resolveAllCandidateIps();
      _server!.listen(_handleHttpRequest, onError: _handleServerError);
      _startHeartbeatTimer();
      _emitRunningStatus(
        hostIp: candidateIps.first,
        candidateIps: candidateIps,
        port: _server!.port,
      );
      return _currentStatus;
    } catch (error) {
      _emitErrorStatus('Không thể khởi động trạm phát HTTPS: $error');
      throw ServerGatewayFailure('Không thể khởi động trạm phát HTTPS: $error');
    }
  }

  /// Phát gói phụ đề song ngữ tới toàn bộ thiết bị kính đang mở kết nối.
  Future<void> broadcastSubtitle(SubtitlePacket packet) async {
    if (_clients.isEmpty) {
      return;
    }
    final String payload =
        GatewayMessageModel.fromSubtitlePacket(packet).toJsonString();
    _sendToAllOpenClients(payload);
  }

  /// Phát cấu hình hiển thị không gian 3D tới toàn bộ kính đang kết nối.
  Future<void> broadcastDisplayConfig(SpatialDisplayConfig config) async {
    _lastDisplayConfig = config;
    if (_clients.isEmpty) {
      return;
    }
    final String payload =
        GatewayMessageModel.fromDisplayConfig(config).toJsonString();
    _sendToAllOpenClients(payload);
  }

  /// Đo độ trễ khứ hồi RTT bằng gói tin ping và chờ phản hồi tối đa 2 giây.
  Future<int?> measurePingRtt() async {
    if (_clients.isEmpty) {
      return null;
    }
    if (_pendingPingCompleter != null && !_pendingPingCompleter!.isCompleted) {
      return _pendingPingCompleter!.future;
    }
    final Completer<int?> completer = Completer<int?>();
    _pendingPingCompleter = completer;
    _pingCounter += 1;
    final String payload = GatewayMessageModel.ping(
      pingId: 'ping_$_pingCounter',
      sentAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    ).toJsonString();
    _sendToAllOpenClients(payload);
    try {
      return await completer.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
    } finally {
      if (identical(_pendingPingCompleter, completer)) {
        _pendingPingCompleter = null;
      }
    }
  }

  /// Dừng máy chủ HTTPS, đóng toàn bộ socket và đặt lại trạng thái.
  Future<void> stopServer() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    if (_pendingPingCompleter != null && !_pendingPingCompleter!.isCompleted) {
      _pendingPingCompleter!.complete(null);
    }
    _pendingPingCompleter = null;
    await _closeAllClients();
    await _server?.close(force: true);
    _server = null;
    _emitStatus(
      _currentStatus.copyWith(
        isRunning: false,
        candidateIps: const <String>[],
        connectedClients: 0,
        clearLastRtt: true,
      ),
    );
  }

  /// Giải phóng hoàn toàn tài nguyên và đóng luồng trạng thái.
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await stopServer();
    if (!_statusController.isClosed) {
      await _statusController.close();
    }
  }

  /// Nạp trước toàn bộ tệp giao diện WebXR và trang kiểm thử vào bộ nhớ đệm.
  Future<void> _loadWebAssets() async {
    _cachedWebAssets = await _assetLoader.loadWebXrBundle();
  }

  /// Phát trạng thái đang chạy với địa chỉ IP chính, danh sách IP và cổng thực tế.
  void _emitRunningStatus({
    required String hostIp,
    required List<String> candidateIps,
    required int port,
  }) {
    _emitStatus(
      _currentStatus.copyWith(
        isRunning: true,
        hostIp: hostIp,
        candidateIps: candidateIps,
        port: port,
        connectedClients: _clients.length,
        clearErrorMessage: true,
      ),
    );
  }

  /// Cập nhật thông báo lỗi vào trạng thái trạm phát.
  void _emitErrorStatus(String message) {
    _emitStatus(
      _currentStatus.copyWith(
        isRunning: false,
        errorMessage: message,
      ),
    );
  }

  /// Lưu trạng thái mới và đẩy ra Stream nếu bộ điều phối chưa bị hủy.
  void _emitStatus(GatewayStatus nextStatus) {
    _currentStatus = nextStatus;
    if (!_isDisposed && !_statusController.isClosed) {
      _statusController.add(nextStatus);
    }
  }

  /// Xử lý sự cố phát sinh từ luồng lắng nghe của máy chủ HTTP.
  void _handleServerError(Object error, StackTrace stackTrace) {
    _emitErrorStatus('Lỗi luồng máy chủ Gateway: $error');
  }

  /// Điều hướng các yêu cầu HTTP đến đúng tuyến WebSocket hoặc tài nguyên tĩnh.
  Future<void> _handleHttpRequest(HttpRequest request) async {
    final String path = request.uri.path;
    if (path == '/ws') {
      await _handleWebSocketRoute(request);
      return;
    }
    if (path == '/health') {
      await _sendTextResponse(
        request.response,
        HttpStatus.ok,
        ContentType.json,
        '{"status":"ok","clients":${_clients.length}}',
      );
      return;
    }
    await _handleStaticRoute(request, path);
  }

  /// Kiểm tra tính hợp lệ và nâng cấp yêu cầu lên giao thức Secure WebSocket.
  Future<void> _handleWebSocketRoute(HttpRequest request) async {
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      await _upgradeWebSocket(request);
      return;
    }
    await _sendTextResponse(
      request.response,
      HttpStatus.badRequest,
      ContentType.text,
      'Yêu cầu nâng cấp WebSocket không hợp lệ',
    );
  }

  /// Phục vụ các tuyến trang web WebXR, trang kiểm tra cũ hoặc trả lỗi 404.
  Future<void> _handleStaticRoute(HttpRequest request, String path) async {
    final (ContentType, String)? matched = _resolveStaticRoute(path);
    if (matched != null) {
      await _sendTextResponse(
        request.response,
        HttpStatus.ok,
        matched.$1,
        matched.$2,
      );
      return;
    }
    await _sendTextResponse(
      request.response,
      HttpStatus.notFound,
      ContentType.text,
      'Không tìm thấy tài nguyên yêu cầu',
    );
  }

  /// Ánh xạ đường dẫn HTTP sang cặp kiểu nội dung và chuỗi tài nguyên tương ứng.
  (ContentType, String)? _resolveStaticRoute(String path) {
    final WebXrBundleAssets? assets = _cachedWebAssets;
    if (assets == null) {
      return null;
    }
    final ContentType jsType =
        ContentType('application', 'javascript', charset: 'utf-8');
    switch (path) {
      case '/':
      case '/index.html':
      case '/webxr':
        return (ContentType.html, assets.indexHtml);
      case '/mr_pose_controller.js':
        return (jsType, assets.poseControllerJs);
      case '/mr_spatial_renderer.js':
        return (jsType, assets.spatialRendererJs);
      case '/mr_webxr_app.js':
        return (jsType, assets.webXrAppJs);
      case '/test':
        return (ContentType.html, assets.legacyTestHtml);
      case '/gateway_test.js':
        return (jsType, assets.legacyTestJs);
      default:
        return null;
    }
  }

  /// Ghi phản hồi văn bản kèm mã trạng thái và đóng luồng HTTP.
  Future<void> _sendTextResponse(
    HttpResponse response,
    int statusCode,
    ContentType contentType,
    String body,
  ) async {
    response.statusCode = statusCode;
    response.headers.contentType = contentType;
    response.write(body);
    await response.close();
  }

  /// Nâng cấp kết nối thành WebSocket, lưu vào tập khách và bắt đầu lắng nghe.
  Future<void> _upgradeWebSocket(HttpRequest request) async {
    final WebSocket socket = await WebSocketTransformer.upgrade(request);
    socket.pingInterval = const Duration(seconds: 10);
    _clients.add(socket);
    _emitStatus(
      _currentStatus.copyWith(
        connectedClients: _clients.length,
        clearErrorMessage: true,
      ),
    );
    _sendInitialConfigTo(socket);
    socket.listen(
      (dynamic data) => _handleSocketData(socket, data),
      onDone: () => _removeClient(socket),
      onError: (Object _) => _removeClient(socket),
      cancelOnError: true,
    );
  }

  /// Gửi cấu hình không gian hiện hành cho kính mới kết nối với recenter bằng false.
  void _sendInitialConfigTo(WebSocket socket) {
    final SpatialDisplayConfig? config = _lastDisplayConfig;
    if (config == null) {
      return;
    }
    final SpatialDisplayConfig syncConfig = config.copyWith(recenter: false);
    final String payload =
        GatewayMessageModel.fromDisplayConfig(syncConfig).toJsonString();
    _sendToSocket(socket, payload);
  }

  /// Phân tích gói tin JSON đến từ kính để phản hồi ping hoặc ghi nhận RTT.
  void _handleSocketData(WebSocket sender, dynamic rawData) {
    if (rawData is! String) {
      return;
    }
    try {
      final GatewayMessageModel message =
          GatewayMessageModel.fromJsonString(rawData);
      if (message.type == GatewayMessageType.ping) {
        _replyPong(sender, message);
        return;
      }
      if (message.type == GatewayMessageType.pong) {
        _handlePongMessage(message);
      }
    } catch (_) {
      // Bỏ qua gói tin JSON sai định dạng từ thiết bị lạ.
    }
  }

  /// Gửi ngay gói tin pong trả lại đúng client vừa gửi ping.
  void _replyPong(WebSocket sender, GatewayMessageModel pingMessage) {
    final String pongJson = GatewayMessageModel.pong(
      pingId: pingMessage.pingId ?? '0',
      sentAtEpochMs: pingMessage.sentAtEpochMs,
    ).toJsonString();
    _sendToSocket(sender, pongJson);
  }

  /// Tính toán chỉ số RTT từ gói pong nhận được và hoàn tất tác vụ chờ đo.
  void _handlePongMessage(GatewayMessageModel message) {
    final int rawRtt =
        DateTime.now().millisecondsSinceEpoch - message.sentAtEpochMs;
    final int rtt = rawRtt < 0 ? 0 : rawRtt;
    _emitStatus(_currentStatus.copyWith(lastRttMs: rtt));
    if (_pendingPingCompleter != null && !_pendingPingCompleter!.isCompleted) {
      _pendingPingCompleter!.complete(rtt);
    }
  }

  /// Gỡ bỏ socket đã ngắt kết nối và cập nhật lại số lượng kính kết nối.
  void _removeClient(WebSocket socket) {
    if (_clients.remove(socket)) {
      socket.close().ignore();
      _emitStatus(_currentStatus.copyWith(connectedClients: _clients.length));
    }
  }

  /// Gửi chuỗi JSON tới bản sao danh sách các socket đang ở trạng thái mở.
  void _sendToAllOpenClients(String payload) {
    final List<WebSocket> snapshot = _clients.toList(growable: false);
    for (final WebSocket client in snapshot) {
      if (client.readyState == WebSocket.open) {
        _sendToSocket(client, payload);
      } else {
        _removeClient(client);
      }
    }
  }

  /// Ghi dữ liệu an toàn lên một socket và gỡ bỏ nếu gặp lỗi đường truyền.
  void _sendToSocket(WebSocket client, String payload) {
    try {
      client.add(payload);
    } catch (_) {
      _removeClient(client);
    }
  }

  /// Bật bộ đếm định kỳ kiểm tra nhịp tim kết nối khi có kính tham gia.
  void _startHeartbeatTimer() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: AppConstants.gatewayHeartbeatSeconds),
      (_) => _runHeartbeatCycle(),
    );
  }

  /// Thực thi một chu kỳ đo độ trễ nếu có client và không có phép đo đang chờ.
  void _runHeartbeatCycle() {
    if (_clients.isEmpty) {
      return;
    }
    final bool hasPendingPing =
        _pendingPingCompleter != null && !_pendingPingCompleter!.isCompleted;
    if (!hasPendingPing) {
      unawaited(measurePingRtt());
    }
  }

  /// Đóng an toàn toàn bộ kết nối WebSocket hiện có khi dừng máy chủ.
  Future<void> _closeAllClients() async {
    final List<WebSocket> snapshot = _clients.toList(growable: false);
    _clients.clear();
    for (final WebSocket client in snapshot) {
      try {
        await client.close();
      } catch (_) {
        // Bỏ qua lỗi phát sinh khi đóng kết nối client cũ.
      }
    }
  }
}

