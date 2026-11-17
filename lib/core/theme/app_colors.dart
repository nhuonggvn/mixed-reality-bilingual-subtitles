import 'package:flutter/material.dart';

/// Bảng màu tối chuẩn hóa cho ứng dụng điều khiển thực tế hỗn hợp.
class AppColors {
  const AppColors._();

  // Nhóm màu nền chính của ứng dụng.
  static const Color background = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color surfaceHighlight = Color(0xFF334155);

  // Nhóm màu nhấn và trạng thái hoạt động.
  static const Color primary = Color(0xFF38BDF8);
  static const Color secondary = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFF87171);

  // Nhóm màu chữ và đường viền thẻ thông tin.
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color border = Color(0xFF334155);
}
