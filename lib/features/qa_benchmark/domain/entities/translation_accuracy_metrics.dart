import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Thực thể lưu kết quả đo lường chất lượng và độ trễ dịch cho một mẫu câu.
class TranslationAccuracyMetrics extends Equatable {
  /// Mã mẫu câu kiểm thử tương ứng.
  final String sampleId;

  /// Văn bản nguồn đầu vào.
  final String sourceText;

  /// Bản dịch tham chiếu chuẩn.
  final String referenceText;

  /// Bản dịch thực tế do bộ dịch tạo ra.
  final String hypothesisText;

  /// Chế độ bộ dịch đã thực hiện dịch câu này.
  final TranslationEngineMode engineMode;

  /// Điểm BLEU-4 quy đổi theo thang từ 0 đến 100.
  final double bleuScore;

  /// Tỷ lệ lỗi từ WER tính theo phần trăm.
  final double werPercent;

  /// Độ trễ xử lý dịch tính bằng mili-giây.
  final int latencyMs;

  /// Thông báo lỗi nếu quá trình dịch mẫu câu này thất bại.
  final String? errorMessage;

  const TranslationAccuracyMetrics({
    required this.sampleId,
    required this.sourceText,
    required this.referenceText,
    required this.hypothesisText,
    required this.engineMode,
    required this.bleuScore,
    required this.werPercent,
    required this.latencyMs,
    this.errorMessage,
  });

  /// Kiểm tra mẫu câu có được dịch thành công hay không.
  bool get isSuccess =>
      (errorMessage == null || errorMessage!.isEmpty) &&
      hypothesisText.trim().isNotEmpty;

  @override
  List<Object?> get props => <Object?>[
    sampleId,
    sourceText,
    referenceText,
    hypothesisText,
    engineMode,
    bleuScore,
    werPercent,
    latencyMs,
    errorMessage,
  ];
}