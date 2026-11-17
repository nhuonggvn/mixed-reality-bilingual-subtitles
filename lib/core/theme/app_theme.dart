import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';

/// Cấu hình giao diện Material 3 nền tối cho toàn bộ ứng dụng.
class AppTheme {
  const AppTheme._();

  /// Giao diện tối mặc định giúp giảm mỏi mắt khi sử dụng cùng kính thực tế hỗn hợp.
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: AppColors.background,
        onSecondary: AppColors.background,
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }
}
