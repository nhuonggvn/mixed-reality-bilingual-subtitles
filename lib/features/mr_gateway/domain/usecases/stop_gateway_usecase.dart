import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';

/// Trường hợp sử dụng để dừng trạm phát phụ đề MR.
class StopGatewayUseCase {
  /// Kho lưu trữ điều phối kết nối trạm phát.
  final MrGatewayRepository repository;

  const StopGatewayUseCase(this.repository);

  /// Thực thi dừng máy chủ và đóng các kết nối hiện có.
  Future<void> call() => repository.stopServer();
}

