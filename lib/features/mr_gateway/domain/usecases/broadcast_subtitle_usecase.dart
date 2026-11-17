import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/subtitle_packet.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';

/// Trường hợp sử dụng để phát sóng gói phụ đề song ngữ tới kính MR.
class BroadcastSubtitleUseCase {
  /// Kho lưu trữ điều phối kết nối trạm phát.
  final MrGatewayRepository repository;

  const BroadcastSubtitleUseCase(this.repository);

  /// Thực thi gửi gói phụ đề qua kênh WebSocket.
  Future<void> call(SubtitlePacket packet) =>
      repository.broadcastSubtitle(packet);
}

