import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';

/// Thanh công cụ dùng chung cho toàn bộ các màn hình nhằm đồng bộ vị trí nút bấm.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Tiêu đề chính hiển thị trên thanh công cụ.
  final String title;

  /// Phụ đề tùy chọn hiển thị ngay dưới tiêu đề chính.
  final String? subtitle;

  /// Nút điều hướng bên trái thanh công cụ.
  final Widget? leading;

  /// Danh sách các nút thao tác nằm bên phải thanh công cụ.
  final List<Widget>? actions;

  const CustomAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
  });

  @override
  Size get preferredSize => Size.fromHeight(
    subtitle == null
        ? kToolbarHeight
        : 76, // chỉnh chiều cao thanh công cụ khi có phụ đề
  );

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: preferredSize.height,
      backgroundColor: AppColors.surface,
      leading: leading,
      actions: actions,
      title: _buildTitleContent(),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1), // chỉnh độ dày đường kẻ phân cách đáy
        child: Divider(height: 1, thickness: 1, color: AppColors.border),
      ),
    );
  }

  Widget _buildTitleContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: AppTextStyles.appBarTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (subtitle != null) _buildSubtitleText(subtitle!),
      ],
    );
  }

  Widget _buildSubtitleText(String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 2), // chỉnh khoảng cách giữa tiêu đề và phụ đề
      child: Text(
        value,
        style: AppTextStyles.appBarSubtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
