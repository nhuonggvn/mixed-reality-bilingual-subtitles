import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';

/// Thực thể đại diện cho một cặp câu mẫu song ngữ chuẩn dùng trong đánh giá QA.
class BenchmarkSamplePair extends Equatable {
  /// Mã định danh duy nhất của mẫu câu kiểm thử.
  final String id;

  /// Câu văn bản nguồn đầu vào.
  final String sourceText;

  /// Bản dịch tham chiếu chuẩn dùng làm mốc đối chiếu BLEU và WER.
  final String referenceTranslation;

  /// Hướng dịch song ngữ của cặp câu mẫu.
  final LanguageDirection direction;

  /// Nhóm chủ đề của câu mẫu.
  final String category;

  const BenchmarkSamplePair({
    required this.id,
    required this.sourceText,
    required this.referenceTranslation,
    required this.direction,
    required this.category,
  });

  @override
  List<Object?> get props => <Object?>[
    id,
    sourceText,
    referenceTranslation,
    direction,
    category,
  ];
}