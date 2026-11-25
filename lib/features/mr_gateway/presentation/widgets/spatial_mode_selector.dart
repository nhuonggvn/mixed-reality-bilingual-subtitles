import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/spatial_display_config.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_event.dart';

/// Cụm nút chọn chế độ neo không gian 3D và đặt lại tâm nhìn trên kính.
class SpatialModeSelector extends StatelessWidget {
  /// Chế độ neo không gian đang được kích hoạt.
  final SpatialAnchorMode activeMode;

  /// Vô hiệu hóa tương tác khi trạm phát đang dừng hoặc xử lý chuyển trạng thái.
  final bool disabled;

  const SpatialModeSelector({
    super.key,
    required this.activeMode,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Chế độ hiển thị không gian 3D trên kính',
          style: AppTextStyles.cardLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dưới tiêu đề chế độ 3D
        _buildModeButton(
          context,
          mode: SpatialAnchorMode.smoothLerp,
          icon: Icons.track_changes_outlined,
          label: 'Chế độ Bám mượt LERP',
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách giữa hai nút chế độ 3D
        _buildModeButton(
          context,
          mode: SpatialAnchorMode.worldLocked,
          icon: Icons.push_pin_outlined,
          label: 'Chế độ Ghim không gian',
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách trên nút đặt lại tâm nhìn
        _buildRecenterButton(context),
      ],
    );
  }

  /// Dựng nút chọn chế độ neo nổi bật khi đang được kích hoạt.
  Widget _buildModeButton(
    BuildContext context, {
    required SpatialAnchorMode mode,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = activeMode == mode;
    final VoidCallback? onPressed = disabled
        ? null
        : () => context.read<GatewayBloc>().add(GatewayAnchorModeChanged(mode));
    if (isSelected) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: _elevatedButtonStyle(),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: _outlinedButtonStyle(),
    );
  }

  /// Dựng nút yêu cầu đặt lại bảng phụ đề ngay trước tầm nhìn kính.
  Widget _buildRecenterButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: disabled
          ? null
          : () => context
              .read<GatewayBloc>()
              .add(const GatewayRecenterRequested()),
      icon: const Icon(Icons.center_focus_strong_outlined),
      label: const Text('Đặt Lại Tâm Nhìn Trên Kính'),
      style: _outlinedButtonStyle(),
    );
  }

  /// Tạo vùng đệm chuẩn cho nút chế độ đang chọn giúp chống cắt chữ.
  ButtonStyle _elevatedButtonStyle() {
    return ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, // chỉnh lề ngang bên trong nút chế độ đang chọn
        vertical: 12, // chỉnh lề dọc bên trong nút chế độ đang chọn
      ),
    );
  }

  /// Tạo vùng đệm chuẩn cho nút chế độ phụ và nút đặt lại tâm nhìn.
  ButtonStyle _outlinedButtonStyle() {
    return OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, // chỉnh lề ngang bên trong nút chế độ phụ
        vertical: 12, // chỉnh lề dọc bên trong nút chế độ phụ
      ),
    );
  }
}
