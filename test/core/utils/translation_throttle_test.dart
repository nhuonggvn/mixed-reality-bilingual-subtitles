import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/utils/translation_throttle.dart';

void main() {
  test('Phát ngay lập tức lần gọi đầu tiên theo cơ chế Leading edge', () {
    final DateTime now = DateTime(2026, 1, 1, 12, 0, 0);
    final TranslationThrottle throttle = TranslationThrottle(
      interval: const Duration(milliseconds: 150), // chu kỳ điều tiết chuẩn 150ms
      clock: () => now,
    );
    addTearDown(throttle.dispose);

    final List<(String, bool)> dispatched = <(String, bool)>[];
    throttle.schedule(
      text: 'Hello',
      isFinal: false,
      onInvoke: (String text, bool isFinal) => dispatched.add((text, isFinal)),
    );

    expect(dispatched, <(String, bool)>[('Hello', false)]);
  });

  test('Gộp các lần gọi trong 150ms và phát chuỗi mới nhất khi hết thời gian chờ', () async {
    DateTime now = DateTime(2026, 1, 1, 12, 0, 0);
    final TranslationThrottle throttle = TranslationThrottle(
      interval: const Duration(milliseconds: 150), // chu kỳ điều tiết chuẩn 150ms
      clock: () => now,
    );
    addTearDown(throttle.dispose);

    final List<(String, bool)> dispatched = <(String, bool)>[];
    void record(String text, bool isFinal) => dispatched.add((text, isFinal));

    throttle.schedule(text: 'Hello', isFinal: false, onInvoke: record);
    now = now.add(const Duration(milliseconds: 40));
    throttle.schedule(text: 'Hello my', isFinal: false, onInvoke: record);
    now = now.add(const Duration(milliseconds: 20));
    throttle.schedule(text: 'Hello my friend', isFinal: false, onInvoke: record);

    expect(dispatched.length, 1);
    await Future<void>.delayed(const Duration(milliseconds: 170));
    expect(dispatched, <(String, bool)>[
      ('Hello', false),
      ('Hello my friend', false),
    ]);
  });

  test('Bỏ qua chuỗi trùng lặp với lần vừa phát gần nhất', () async {
    DateTime now = DateTime(2026, 1, 1, 12, 0, 0);
    final TranslationThrottle throttle = TranslationThrottle(
      interval: const Duration(milliseconds: 150), // chu kỳ điều tiết chuẩn 150ms
      clock: () => now,
    );
    addTearDown(throttle.dispose);

    final List<(String, bool)> dispatched = <(String, bool)>[];
    void record(String text, bool isFinal) => dispatched.add((text, isFinal));

    throttle.schedule(text: 'Good morning', isFinal: false, onInvoke: record);
    throttle.schedule(text: 'Good morning', isFinal: false, onInvoke: record);
    now = now.add(const Duration(milliseconds: 200));
    throttle.schedule(text: 'Good morning', isFinal: false, onInvoke: record);
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(dispatched.length, 1);
  });

  test('Câu chốt isFinal hủy timer chờ và phát ngay lập tức', () async {
    DateTime now = DateTime(2026, 1, 1, 12, 0, 0);
    final TranslationThrottle throttle = TranslationThrottle(
      interval: const Duration(milliseconds: 150), // chu kỳ điều tiết chuẩn 150ms
      clock: () => now,
    );
    addTearDown(throttle.dispose);

    final List<(String, bool)> dispatched = <(String, bool)>[];
    void record(String text, bool isFinal) => dispatched.add((text, isFinal));

    throttle.schedule(text: 'Hi', isFinal: false, onInvoke: record);
    now = now.add(const Duration(milliseconds: 30));
    throttle.schedule(text: 'Hi there', isFinal: false, onInvoke: record);
    throttle.schedule(text: 'Hi there everyone', isFinal: true, onInvoke: record);

    expect(dispatched, <(String, bool)>[
      ('Hi', false),
      ('Hi there everyone', true),
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 170));
    expect(dispatched.length, 2);
  });
}
