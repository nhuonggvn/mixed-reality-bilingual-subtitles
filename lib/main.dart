import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_theme.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/repositories/mr_gateway_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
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

/// Widget gốc cấu hình giao diện tối và màn hình điều khiển trung tâm.
class MrSubtitleApp extends StatelessWidget {
  const MrSubtitleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: BlocProvider<GatewayBloc>(
        create: (_) => GatewayBloc(
          repository: MrGatewayRepositoryImpl.createDefault(),
        ),
        child: const HomeScreen(),
      ),
    );
  }
}
