import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/history/data/datasources/history_local_data_source.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_event.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_state.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/pages/history_screen.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

void main() {
  testWidgets('HistoryScreen hiển thị danh sách, tìm kiếm và xóa bản ghi', (
    WidgetTester tester,
  ) async {
    final HistoryBloc bloc = await _createSeededHistoryBloc();
    addTearDown(bloc.close);
    await _pumpHistoryScreen(tester, bloc: bloc);

    expect(find.text('Lịch sử hội thoại'), findsOneWidget);
    expect(find.text('Hello smart glasses'), findsOneWidget);
    expect(find.text('Cloud benchmark sentence'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'glasses');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.text('Hello smart glasses'), findsOneWidget);
    expect(find.text('Cloud benchmark sentence'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('Cloud benchmark sentence'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HistoryScreen không tràn giao diện ở màn hình 320dp cỡ chữ 1.6x', (
    WidgetTester tester,
  ) async {
    final HistoryBloc bloc = await _createSeededHistoryBloc();
    addTearDown(bloc.close);
    await _pumpHistoryScreen(
      tester,
      bloc: bloc,
      surfaceSize: const Size(320, 640), // mô phỏng màn hình điện thoại nhỏ nhất
      textScaleFactor: 1.6, // mô phỏng cỡ chữ phóng đại hệ thống
    );

    expect(find.text('Cloud benchmark sentence'), findsOneWidget);
    expect(find.text('Cloud'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(find.text('Hello smart glasses'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<HistoryBloc> _createSeededHistoryBloc() async {
  final HistoryRepositoryImpl repository = HistoryRepositoryImpl(
    localDataSource: HistoryLocalDataSource(
      driver: InMemoryHistoryDatabaseDriver(),
    ),
  );
  await repository.saveRecord(
    const SubtitleHistoryRecord(
      sourceText: 'Hello smart glasses',
      translatedText: 'Xin chào kính thông minh',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.offlineMlKit,
      translationLatencyMs: 25,
      createdAtMs: 1000,
    ),
  );
  await repository.saveRecord(
    const SubtitleHistoryRecord(
      sourceText: 'Cloud benchmark sentence',
      translatedText: 'Câu đối chứng đám mây',
      direction: LanguageDirection.enToVi,
      engineMode: TranslationEngineMode.cloudRestApi,
      translationLatencyMs: 165,
      createdAtMs: 2000,
    ),
  );
  final HistoryBloc bloc = HistoryBloc(repository: repository);
  bloc.add(const HistoryLoadRequested());
  await bloc.stream.firstWhere(
    (state) => state.status == HistoryViewStatus.loaded,
  );
  return bloc;
}

Future<void> _pumpHistoryScreen(
  WidgetTester tester, {
  required HistoryBloc bloc,
  Size? surfaceSize,
  double textScaleFactor = 1.0,
}) async {
  if (surfaceSize != null) {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScaleFactor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: BlocProvider<HistoryBloc>.value(
        value: bloc,
        child: const HistoryScreen(),
      ),
    ),
  );
  await tester.pump();
}
