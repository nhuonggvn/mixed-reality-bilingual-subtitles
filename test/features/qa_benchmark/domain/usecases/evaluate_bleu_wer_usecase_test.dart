import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/evaluate_bleu_wer_usecase.dart';

void main() {
  const EvaluateBleuWerUseCase useCase = EvaluateBleuWerUseCase();

  group('EvaluateBleuWerUseCase tokenize', () {
    test('Chuẩn hóa chữ thường, giữ tiếng Việt có dấu và chữ số', () {
      const String input = 'Xin chào! Độ trễ là 120ms, rất ổn định.';
      final List<String> tokens = useCase.tokenize(input);

      expect(tokens, <String>[
        'xin',
        'chào',
        'độ',
        'trễ',
        'là',
        '120ms',
        'rất',
        'ổn',
        'định',
      ]);
    });

    test('Trả về danh sách rỗng khi chuỗi chỉ chứa dấu câu hoặc khoảng trắng', () {
      expect(useCase.tokenize('   !?,.;:  '), isEmpty);
      expect(useCase.tokenize(''), isEmpty);
    });
  });

  group('EvaluateBleuWerUseCase computeWerPercent', () {
    test('Trả về 0.0 khi câu tham chiếu và câu dịch trùng khớp hoàn toàn', () {
      final double wer = useCase.computeWerPercent(
        'Kính thực tế hỗn hợp hiển thị phụ đề',
        'kính thực tế hỗn hợp hiển thị phụ đề!',
      );
      expect(wer, 0.0);
    });

    test('Tính đúng WER khi thay thế 1 từ trong câu gồm 4 từ', () {
      final double wer = useCase.computeWerPercent(
        'xin chào bạn mới',
        'xin chào bạn cũ',
      );
      expect(wer, closeTo(25.0, 0.001));
    });

    test('Xử lý an toàn khi chuỗi tham chiếu rỗng', () {
      expect(useCase.computeWerPercent('', ''), 0.0);
      expect(useCase.computeWerPercent('   ', 'xin chào'), 100.0);
    });

    test('WER vượt quá 100% khi câu dự đoán dài hơn nhiều so với câu tham chiếu', () {
      final double wer = useCase.computeWerPercent(
        'xin',
        'xin chào bạn mới rất dài',
      );
      expect(wer, greaterThan(100.0));
      expect(wer, closeTo(500.0, 0.001));
    });
  });

  group('EvaluateBleuWerUseCase computeBleuScore', () {
    test('Đạt 100.0 với câu trùng khớp hoàn toàn kể cả câu ngắn', () {
      expect(useCase.computeBleuScore('xin chào', 'xin chào'), closeTo(100.0, 0.001));
      expect(
        useCase.computeBleuScore(
          'Hệ thống hoạt động theo thời gian thực',
          'hệ thống hoạt động theo thời gian thực',
        ),
        closeTo(100.0, 0.001),
      );
    });

    test('Trả về 0.0 khi đầu vào rỗng hoặc không trùng bất kỳ unigram nào', () {
      expect(useCase.computeBleuScore('', 'xin chào'), 0.0);
      expect(useCase.computeBleuScore('xin chào', ''), 0.0);
      expect(useCase.computeBleuScore('táo cam xoài', 'bàn ghế tủ'), 0.0);
    });

    test('Không thổi phồng BLEU ở câu ngắn 1 đến 2 từ khớp một phần', () {
      final double oneToTwoScore = useCase.computeBleuScore('a', 'a b');
      final double twoWordPartial = useCase.computeBleuScore('táo cam', 'táo bưởi');

      expect(oneToTwoScore, closeTo(50.0, 0.001));
      expect(oneToTwoScore, lessThan(55.0));
      expect(twoWordPartial, closeTo(50.0, 0.001));
    });

    test('Cắt ngưỡng n-gram ngăn chuỗi lặp từ thổi phồng điểm BLEU', () {
      final double repeatedRefScore = useCase.computeBleuScore(
        'xin xin xin xin',
        'xin chào',
      );
      final double repeatedHypScore = useCase.computeBleuScore(
        'xin chào',
        'xin xin xin xin',
      );

      expect(repeatedRefScore, greaterThan(0.0));
      expect(repeatedRefScore, lessThan(25.0));
      expect(repeatedHypScore, closeTo(25.0, 0.001));
    });

    test('Làm mượt cộng 1 giúp câu ngắn khớp một phần không bị triệt tiêu về 0', () {
      final double score = useCase.computeBleuScore(
        'xin chào bạn mới',
        'xin chào người mới',
      );
      expect(score, greaterThan(0.0));
      expect(score, lessThan(100.0));
    });

    test('Áp dụng Brevity Penalty khi câu dự đoán ngắn hơn câu tham chiếu', () {
      final double shortScore = useCase.computeBleuScore(
        'kính thực tế hỗn hợp hiển thị phụ đề',
        'kính thực',
      );
      expect(shortScore, greaterThan(0.0));
      expect(shortScore, lessThan(50.0));
    });
  });
}