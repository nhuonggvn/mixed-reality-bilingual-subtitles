import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';

/// Trường hợp sử dụng để khởi động trạm phát phụ đề MR.
class StartGatewayUseCase {
  /// Kho lưu trữ điều phối kết nối trạm phát.
  final MrGatewayRepository repository;

  const StartGatewayUseCase(this.repository);

  /// Thực thi khởi động máy chủ trên cổng cấu hình.
  Future<GatewayStatus> call({int port = AppConstants.defaultGatewayPort}) =>
      repository.startServer(port: port);
}

