import 'package:equatable/equatable.dart';

/// Gói dữ liệu phụ đề song ngữ được phát qua kênh WebSocket tới kính MR.
class SubtitlePacket extends Equatable {
  /// Số thứ tự tăng dần để đảm bảo đồng bộ và tránh xử lý gói cũ.
  final int sequenceId;

  /// Nội dung văn bản gốc được nhận dạng từ giọng nói.
  final String sourceText;

  /// Nội dung văn bản đã dịch sang ngôn ngữ đích.
  final String translatedText;

  /// Đánh dấu đây là câu hoàn chỉnh hay bản cập nhật tạm thời.
  final bool isFinal;

  /// Dấu thời gian tạo gói tính theo mili-giây từ kỷ nguyên Unix.
  final int sentAtEpochMs;

  const SubtitlePacket({
    required this.sequenceId,
    required this.sourceText,
    required this.translatedText,
    required this.isFinal,
    required this.sentAtEpochMs,
  });

  @override
  List<Object?> get props => <Object?>[
        sequenceId,
        sourceText,
        translatedText,
        isFinal,
        sentAtEpochMs,
      ];
}

