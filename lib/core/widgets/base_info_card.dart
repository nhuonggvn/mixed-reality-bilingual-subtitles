import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';

/// Khung thẻ chuẩn dùng chung, tự co giãn theo nội dung văn bản để chống tràn màn hình.
class BaseInfoCard extends StatelessWidget {
  /// Nội dung hiển thị bên trong khung thẻ.
  final Widget child;

  /// Vùng đệm bên trong khung thẻ.
  final EdgeInsetsGeometry padding;

  /// Màu nền khung thẻ.
  final Color backgroundColor;

  /// Màu đường viền xung quanh khung thẻ.
  final Color borderColor;

  const BaseInfoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16), // chỉnh độ rộng vùng đệm trong thẻ
    this.backgroundColor = AppColors.surface,
    this.borderColor = AppColors.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14), // chỉnh độ bo góc khung thẻ
        border: Border.all(
          color: borderColor,
          width: 1, // chỉnh độ dày đường viền thẻ
        ),
      ),
      child: child,
    );
  }
}
