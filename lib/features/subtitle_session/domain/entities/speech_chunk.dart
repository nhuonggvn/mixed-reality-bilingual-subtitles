import 'package:equatable/equatable.dart';

/// Đoạn văn bản nhận dạng giọng nói phát ra từ nguồn thu âm.
class SpeechChunk extends Equatable {
  /// Nội dung lời nói đã nhận dạng được.
  final String text;

  /// Cờ xác nhận câu nói đã chốt cuối hay mới là kết quả tạm thời.
  final bool isFinal;

  /// Dấu thời gian tạo bản ghi tính bằng mili-giây.
  final int timestampMs;

  const SpeechChunk({
    required this.text,
    required this.isFinal,
    required this.timestampMs,
  });

  @override
  List<Object?> get props => <Object?>[text, isFinal, timestampMs];
}

