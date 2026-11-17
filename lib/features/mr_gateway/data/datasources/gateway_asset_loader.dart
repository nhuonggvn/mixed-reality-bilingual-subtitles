import 'dart:io';
import 'package:flutter/services.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';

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

