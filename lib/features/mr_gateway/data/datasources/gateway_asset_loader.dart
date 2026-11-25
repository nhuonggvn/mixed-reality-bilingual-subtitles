import 'dart:io';
import 'package:flutter/services.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';

/// Tập hợp toàn bộ mã nguồn HTML và JS tĩnh phục vụ giao diện WebXR và kiểm thử.
class WebXrBundleAssets {
  /// Mã HTML giao diện WebXR Passthrough và 3D Preview.
  final String indexHtml;

  /// Mã JS điều khiển vị trí và chế độ neo không gian 3D.
  final String poseControllerJs;

  /// Mã JS dựng khung hình WebGL và WebXR Passthrough.
  final String spatialRendererJs;

  /// Mã JS điều phối kết nối WebSocket và tương tác người dùng.
  final String webXrAppJs;

  /// Mã HTML trang kiểm tra kết nối phiên bản cũ.
  final String legacyTestHtml;

  /// Mã JS trang kiểm tra kết nối phiên bản cũ.
  final String legacyTestJs;

  const WebXrBundleAssets({
    required this.indexHtml,
    required this.poseControllerJs,
    required this.spatialRendererJs,
    required this.webXrAppJs,
    required this.legacyTestHtml,
    required this.legacyTestJs,
  });
}

/// Bộ nạp chứng chỉ bảo mật và tài nguyên trang web tĩnh cho trạm phát Gateway.
class GatewayAssetLoader {
  /// Cờ chọn đọc trực tiếp từ hệ thống tệp khi chạy kiểm thử đơn vị.
  final bool _useFileSystem;

  /// Khởi tạo bộ nạp chuẩn sử dụng Flutter AssetBundle.
  const GatewayAssetLoader() : _useFileSystem = false;

  /// Khởi tạo bộ nạp đọc trực tiếp từ ổ đĩa phục vụ Unit Test.
  const GatewayAssetLoader.fileSystem() : _useFileSystem = true;

  /// Nạp cặp chứng chỉ X.509 và khóa riêng tư RSA vào SecurityContext.
  Future<SecurityContext> loadSecurityContext() async {
    final Uint8List certBytes = await _loadBytes(AppConstants.certFilePath);
    final Uint8List keyBytes =
        await _loadBytes(AppConstants.privateKeyFilePath);
    final SecurityContext context = SecurityContext();
    context.useCertificateChainBytes(certBytes);
    context.usePrivateKeyBytes(keyBytes);
    return context;
  }

  /// Nạp toàn bộ 6 tệp giao diện WebXR và trang kiểm thử vào bộ nhớ đệm.
  Future<WebXrBundleAssets> loadWebXrBundle() async {
    final List<String> files = await Future.wait<String>(<Future<String>>[
      _loadString(AppConstants.webXrIndexHtmlPath),
      _loadString(AppConstants.webXrPoseJsPath),
      _loadString(AppConstants.webXrRendererJsPath),
      _loadString(AppConstants.webXrAppJsPath),
      loadTestHtml(),
      loadTestJs(),
    ]);
    return WebXrBundleAssets(
      indexHtml: files[0],
      poseControllerJs: files[1],
      spatialRendererJs: files[2],
      webXrAppJs: files[3],
      legacyTestHtml: files[4],
      legacyTestJs: files[5],
    );
  }

  /// Nạp nội dung trang HTML kiểm tra kết nối WebSocket và WebXR.
  Future<String> loadTestHtml() =>
      _loadString(AppConstants.gatewayTestHtmlPath);

  /// Nạp mã nguồn JavaScript điều khiển trang kiểm tra kết nối.
  Future<String> loadTestJs() => _loadString(AppConstants.gatewayTestJsPath);

  /// Đọc dữ liệu nhị phân từ AssetBundle hoặc hệ thống tệp.
  Future<Uint8List> _loadBytes(String path) async {
    if (_useFileSystem) {
      return File(path).readAsBytes();
    }
    final ByteData data = await rootBundle.load(path);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Đọc nội dung văn bản UTF-8 từ AssetBundle hoặc hệ thống tệp.
  Future<String> _loadString(String path) async {
    if (_useFileSystem) {
      return File(path).readAsString();
    }
    return rootBundle.loadString(path);
  }
}

