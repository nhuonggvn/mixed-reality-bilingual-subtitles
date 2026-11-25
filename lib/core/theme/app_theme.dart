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
      elevatedButtonTheme: _elevatedButtonTheme(),
      outlinedButtonTheme: _outlinedButtonTheme(),
    );
  }

  /// Cấu hình giao diện cho nhóm nút hành động chính nổi bật.
  static ElevatedButtonThemeData _elevatedButtonTheme() {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc nút chính
        ),
      ),
    );
  }

  /// Cấu hình giao diện cho nhóm nút viền phụ đồng bộ bảng màu tối.
  static OutlinedButtonThemeData _outlinedButtonTheme() {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc nút phụ
        ),
      ),
    );
  }
}
