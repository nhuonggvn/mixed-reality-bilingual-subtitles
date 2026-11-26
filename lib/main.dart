import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_event.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/repositories/mr_gateway_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/repositories/qa_benchmark_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/repositories/qa_benchmark_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/run_qa_benchmark_usecase.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/repositories/subtitle_session_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/pages/home_screen.dart';

/// Điểm khởi chạy chính của ứng dụng với vùng bắt lỗi toàn cục an toàn.
void main() {
  runZonedGuarded<void>(
    _initializeAndRunApp,
    _handleUncaughtZoneError,
  );
}

void _initializeAndRunApp() {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = _handleFlutterFrameworkError;
    runApp(const MrSubtitleApp());
  } catch (error, stackTrace) {
    debugPrint('Lỗi khởi tạo ứng dụng: $error');
    debugPrint('Chi tiết ngăn xếp: $stackTrace');
  }
}

void _handleFlutterFrameworkError(FlutterErrorDetails details) {
  FlutterError.presentError(details);
  debugPrint('Lỗi giao diện Flutter: ${details.exceptionAsString()}');
}

void _handleUncaughtZoneError(Object error, StackTrace stackTrace) {
  debugPrint('Lỗi bất đồng bộ chưa được xử lý: $error');
  debugPrint('Chi tiết ngăn xếp: $stackTrace');
}

/// Widget gốc cấu hình kho lưu trữ, BLoC toàn cục và giao diện tối.
class MrSubtitleApp extends StatelessWidget {
  const MrSubtitleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: _buildRepositoryProviders(),
      child: _buildBlocProviders(),
    );
  }

  List<RepositoryProvider<dynamic>> _buildRepositoryProviders() {
    return <RepositoryProvider<dynamic>>[
      RepositoryProvider<MrGatewayRepository>(
        create: (_) => MrGatewayRepositoryImpl.createDefault(),
        dispose: (MrGatewayRepository repo) => unawaited(repo.dispose()),
      ),
      RepositoryProvider<SubtitleSessionRepository>(
        create: (_) => SubtitleSessionRepositoryImpl.createDefault(),
        dispose: (SubtitleSessionRepository repo) => unawaited(repo.dispose()),
      ),
      RepositoryProvider<HistoryRepository>(
        create: (_) => HistoryRepositoryImpl.createDefault(),
        dispose: (HistoryRepository repo) => unawaited(repo.dispose()),
      ),
      RepositoryProvider<QaBenchmarkRepository>(
        create: (_) => QaBenchmarkRepositoryImpl(
          subtitleSessionRepository:
              SubtitleSessionRepositoryImpl.createDefault(),
        ),
        dispose: _disposeQaBenchmarkRepository,
      ),
    ];
  }

  void _disposeQaBenchmarkRepository(QaBenchmarkRepository repository) {
    if (repository is QaBenchmarkRepositoryImpl) {
      unawaited(repository.subtitleSessionRepository.dispose());
    }
  }

  Widget _buildBlocProviders() {
    return MultiBlocProvider(
      providers: _buildBlocProviderList(),
      child: _buildMaterialApp(),
    );
  }

  List<BlocProvider<dynamic>> _buildBlocProviderList() {
    return <BlocProvider<dynamic>>[
      BlocProvider<GatewayBloc>(
        create: (BuildContext context) =>
            GatewayBloc(repository: context.read<MrGatewayRepository>()),
      ),
      BlocProvider<SubtitleSessionBloc>(
        create: (BuildContext context) => SubtitleSessionBloc(
          sessionRepository: context.read<SubtitleSessionRepository>(),
          gatewayRepository: context.read<MrGatewayRepository>(),
          historyRepository: context.read<HistoryRepository>(),
        ),
      ),
      BlocProvider<HistoryBloc>(
        create: (BuildContext context) =>
            HistoryBloc(repository: context.read<HistoryRepository>())
              ..add(const HistoryLoadRequested()),
      ),
      BlocProvider<QaBenchmarkBloc>(
        create: (BuildContext context) => QaBenchmarkBloc(
          runQaBenchmarkUseCase: RunQaBenchmarkUseCase(
            context.read<QaBenchmarkRepository>(),
          ),
          gatewayRepository: context.read<MrGatewayRepository>(),
          historyRepository: context.read<HistoryRepository>(),
        ),
      ),
    ];
  }

  Widget _buildMaterialApp() {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
