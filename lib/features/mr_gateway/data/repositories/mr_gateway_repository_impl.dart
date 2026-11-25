import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/datasources/mr_gateway_data_source.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';

/// Triển khai kho lưu trữ trạm phát Gateway kết nối tầng Domain và DataSource.
class MrGatewayRepositoryImpl implements MrGatewayRepository {
  final MrGatewayDataSource _dataSource;

  const MrGatewayRepositoryImpl(this._dataSource);

  /// Khởi tạo triển khai mặc định với đầy đủ phụ thuộc nội bộ.
  factory MrGatewayRepositoryImpl.createDefault() {
    return MrGatewayRepositoryImpl(MrGatewayDataSource());
  }

  @override
  Stream<GatewayStatus> watchStatus() => _dataSource.watchStatus();

  @override
  GatewayStatus get currentStatus => _dataSource.currentStatus;

  @override
  Future<GatewayStatus> startServer({
    int port = AppConstants.defaultGatewayPort,
  }) async {
    try {
      return await _dataSource.startServer(port: port);
    } on ServerGatewayFailure {
      rethrow;
    } catch (error) {
      throw ServerGatewayFailure('Lỗi khởi động trạm phát Gateway: $error');
    }
  }

  @override
  Future<void> stopServer() async {
    try {
      await _dataSource.stopServer();
    } on ServerGatewayFailure {
      rethrow;
    } catch (error) {
      throw ServerGatewayFailure('Lỗi dừng trạm phát Gateway: $error');
    }
  }

  @override
  Future<void> broadcastSubtitle(SubtitlePacket packet) async {
    try {
      await _dataSource.broadcastSubtitle(packet);
    } on ServerGatewayFailure {
      rethrow;
    } catch (error) {
      throw ServerGatewayFailure('Lỗi phát gói phụ đề qua Gateway: $error');
    }
  }

  @override
  Future<void> broadcastDisplayConfig(SpatialDisplayConfig config) async {
    try {
      await _dataSource.broadcastDisplayConfig(config);
    } on ServerGatewayFailure {
      rethrow;
    } catch (error) {
      throw ServerGatewayFailure(
        'Lỗi phát cấu hình không gian 3D qua Gateway: $error',
      );
    }
  }

  @override
  Future<int?> measurePingRtt() async {
    try {
      return await _dataSource.measurePingRtt();
    } on ServerGatewayFailure {
      rethrow;
    } catch (error) {
      throw ServerGatewayFailure('Lỗi đo độ trễ kết nối Gateway: $error');
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _dataSource.dispose();
    } on ServerGatewayFailure {
      rethrow;
    } catch (error) {
      throw ServerGatewayFailure('Lỗi giải phóng tài nguyên Gateway: $error');
    }
  }
}

