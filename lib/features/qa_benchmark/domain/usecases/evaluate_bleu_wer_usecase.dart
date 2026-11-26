import 'dart:math';

/// UseCase thuần Dart tính chỉ số BLEU-4 và WER cho bản dịch phụ đề.
class EvaluateBleuWerUseCase {
  const EvaluateBleuWerUseCase();

  /// Chuẩn hóa chữ thường, giữ chữ cái Unicode và chữ số rồi tách từ.
  List<String> tokenize(String text) {
    final String cleaned = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true), ' ')
        .trim();
    if (cleaned.isEmpty) {
      return const <String>[];
    }
    return cleaned.split(RegExp(r'\s+'));
  }

  /// Tính tỷ lệ lỗi từ WER theo công thức Levenshtein cấp độ từ.
  double computeWerPercent(String reference, String hypothesis) {
    final List<String> refWords = tokenize(reference);
    final List<String> hypWords = tokenize(hypothesis);
    if (refWords.isEmpty) {
      return hypWords.isEmpty ? 0.0 : 100.0;
    }
    final int distance = _wordEditDistance(refWords, hypWords);
    return (distance / refWords.length) * 100.0;
  }

  /// Tính điểm BLEU theo bậc n tối đa của câu với làm mượt cộng 1 cho n >= 2.
  double computeBleuScore(String reference, String hypothesis) {
    final List<String> refTokens = tokenize(reference);
    final List<String> hypTokens = tokenize(hypothesis);
    if (refTokens.isEmpty || hypTokens.isEmpty) {
      return 0.0;
    }
    final int maxOrder = max(
      1,
      min(4, min(refTokens.length, hypTokens.length)),
    );
    double logSum = 0.0;
    for (int n = 1; n <= maxOrder; n++) {
      final double precision = _computeNgramPrecision(refTokens, hypTokens, n);
      if (precision <= 0.0) {
        return 0.0;
      }
      logSum += (1.0 / maxOrder) * log(precision);
    }
    final double bp = _computeBrevityPenalty(
      refTokens.length,
      hypTokens.length,
    );
    return (bp * exp(logSum) * 100.0).clamp(0.0, 100.0);
  }

  /// Tính khoảng cách chỉnh sửa Levenshtein ở cấp độ danh sách từ.
  int _wordEditDistance(List<String> refWords, List<String> hypWords) {
    List<int> prevRow = List<int>.generate(hypWords.length + 1, (int i) => i);
    for (int i = 1; i <= refWords.length; i++) {
      final List<int> currRow = List<int>.filled(hypWords.length + 1, 0);
      currRow[0] = i;
      for (int j = 1; j <= hypWords.length; j++) {
        final int cost = refWords[i - 1] == hypWords[j - 1] ? 0 : 1;
        final int substitute = prevRow[j - 1] + cost;
        final int delete = prevRow[j] + 1;
        final int insert = currRow[j - 1] + 1;
        currRow[j] = min(substitute, min(delete, insert));
      }
      prevRow = currRow;
    }
    return prevRow[hypWords.length];
  }

  /// Tính độ chính xác cắt ngưỡng cho n-gram bậc n có làm mượt bậc 2 đến 4.
  double _computeNgramPrecision(
    List<String> refTokens,
    List<String> hypTokens,
    int n,
  ) {
    final int totalHyp = max(0, hypTokens.length - n + 1);
    if (totalHyp == 0) {
      return 0.0;
    }
    final Map<String, int> hypCounts = _extractNgramCounts(hypTokens, n);
    final Map<String, int> refCounts = _extractNgramCounts(refTokens, n);
    int clippedMatches = 0;
    for (final MapEntry<String, int> entry in hypCounts.entries) {
      final int refMatch = refCounts[entry.key] ?? 0;
      clippedMatches += min(entry.value, refMatch);
    }
    if (n == 1) {
      return clippedMatches / totalHyp;
    }
    return (clippedMatches + 1.0) / (totalHyp + 1.0);
  }

  /// Đếm tần suất xuất hiện của từng n-gram bậc n trong chuỗi từ.
  Map<String, int> _extractNgramCounts(List<String> tokens, int n) {
    final Map<String, int> counts = <String, int>{};
    if (tokens.length < n) {
      return counts;
    }
    for (int i = 0; i <= tokens.length - n; i++) {
      final String gram = tokens.sublist(i, i + n).join('\u0001');
      counts[gram] = (counts[gram] ?? 0) + 1;
    }
    return counts;
  }

  /// Tính hệ số phạt độ ngắn Brevity Penalty theo tỷ lệ tham chiếu và dự đoán.
  double _computeBrevityPenalty(int refLength, int hypLength) {
    if (hypLength > refLength) {
      return 1.0;
    }
    return exp(1.0 - (refLength / hypLength));
  }
}