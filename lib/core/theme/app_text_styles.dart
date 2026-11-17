import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';

/// Hệ thống kiểu chữ dùng chung đảm bảo đồng bộ trên mọi màn hình.
class AppTextStyles {
  const AppTextStyles._();

  /// Kiểu chữ tiêu đề thanh công cụ phía trên.
  static const TextStyle appBarTitle = TextStyle(
    fontSize: 18, // chỉnh cỡ chữ tiêu đề thanh công cụ
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Kiểu chữ phụ đề nhỏ bên dưới tiêu đề thanh công cụ.
  static const TextStyle appBarSubtitle = TextStyle(
    fontSize: 12, // chỉnh cỡ chữ phụ đề thanh công cụ
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Kiểu chữ tiêu đề từng khu vực nội dung.
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15, // chỉnh cỡ chữ tiêu đề khu vực
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  /// Kiểu chữ nhãn phụ nằm phía trên giá trị trong thẻ thông tin.
  static const TextStyle cardLabel = TextStyle(
    fontSize: 12, // chỉnh cỡ chữ nhãn thẻ
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  /// Kiểu chữ giá trị chính trong thẻ thông tin.
  static const TextStyle cardValue = TextStyle(
    fontSize: 15, // chỉnh cỡ chữ giá trị thẻ
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Kiểu chữ dòng phụ đề gốc ngôn ngữ nguồn.
  static const TextStyle subtitleOriginal = TextStyle(
    fontSize: 16, // chỉnh cỡ chữ phụ đề ngôn ngữ gốc
    height: 1.4, // chỉnh độ giãn dòng phụ đề gốc
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Kiểu chữ dòng phụ đề đã dịch sang ngôn ngữ đích.
  static const TextStyle subtitleTranslated = TextStyle(
    fontSize: 18, // chỉnh cỡ chữ phụ đề bản dịch
    height: 1.4, // chỉnh độ giãn dòng phụ đề bản dịch
    fontWeight: FontWeight.w700,
    color: AppColors.secondary,
  );

  /// Kiểu chữ văn bản giải thích hoặc ghi chú phụ.
  static const TextStyle bodySecondary = TextStyle(
    fontSize: 13, // chỉnh cỡ chữ mô tả phụ
    height: 1.45, // chỉnh độ giãn dòng mô tả phụ
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
}
