import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/core/widgets/custom_app_bar.dart';

void main() {
  testWidgets('CustomAppBar hiển thị đúng tiêu đề và phụ đề', (
    WidgetTester tester,
  ) async {
    await _pumpCustomAppBar(
      tester,
      title: 'Tiêu đề chính',
      subtitle: 'Mô tả phụ',
    );

    expect(find.text('Tiêu đề chính'), findsOneWidget);
    expect(find.text('Mô tả phụ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomAppBar kích hoạt sự kiện khi bấm nút hành động', (
    WidgetTester tester,
  ) async {
    var actionPressedCount = 0;
    await _pumpCustomAppBar(
      tester,
      title: 'Kiểm thử hành động',
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.info_outline),
          onPressed: () {
            actionPressedCount += 1;
          },
        ),
      ],
    );

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pump();

    expect(actionPressedCount, 1);
  });
}

/// Hàm hỗ trợ dựng widget CustomAppBar bên trong Scaffold phục vụ kiểm thử.
Future<void> _pumpCustomAppBar(
  WidgetTester tester, {
  required String title,
  String? subtitle,
  List<Widget>? actions,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        appBar: CustomAppBar(
          title: title,
          subtitle: subtitle,
          actions: actions,
        ),
        body: const SizedBox.shrink(),
      ),
    ),
  );
}
