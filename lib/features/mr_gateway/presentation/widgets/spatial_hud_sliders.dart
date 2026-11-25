import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_event.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_state.dart';

/// Cụm thanh trượt tinh chỉnh cỡ chữ, độ cao và độ mượt HUD 3D từ xa.
class SpatialHudSliders extends StatelessWidget {
  /// Trạng thái hiện tại của khối điều khiển Gateway.
  final GatewayState state;

  /// Vô hiệu hóa tương tác khi trạm phát đang xử lý tắt.
  final bool disabled;

  const SpatialHudSliders({
    super.key,
    required this.state,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12), // chỉnh vùng đệm khung thanh trượt 3D
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc khung thanh trượt 3D
        border: Border.all(color: AppColors.border),
      ),
      child: _buildSliderColumn(context),
    );
  }

  Widget _buildSliderColumn(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Tinh chỉnh hiển thị không gian 3D từ xa',
          style: AppTextStyles.cardLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dưới tiêu đề thanh trượt 3D
        _buildFontScaleSlider(context),
        _buildVerticalOffsetSlider(context),
        _buildLerpFactorSlider(context),
        const SizedBox(height: 6), // chỉnh khoảng cách trên nút khôi phục mặc định
        _buildResetButton(context),
      ],
    );
  }

  Widget _buildFontScaleSlider(BuildContext context) {
    final int percent = (state.fontScale * 100).round();
    return _TuningSliderRow(
      label: 'Cỡ chữ & Bảng 3D',
      valueText: '$percent%',
      value: state.fontScale,
      min: AppConstants.minFontScale,
      max: AppConstants.maxFontScale,
      divisions: 14,
      disabled: disabled,
      onChanged: (double value) => context.read<GatewayBloc>().add(
        GatewaySpatialTuningChanged(fontScale: value),
      ),
    );
  }

  Widget _buildVerticalOffsetSlider(BuildContext context) {
    return _TuningSliderRow(
      label: 'Độ cao tầm nhìn',
      valueText: '${state.verticalOffsetMeters.toStringAsFixed(2)} m',
      value: state.verticalOffsetMeters,
      min: AppConstants.minVerticalOffsetM,
      max: AppConstants.maxVerticalOffsetM,
      divisions: 12,
      disabled: disabled,
      onChanged: (double value) => context.read<GatewayBloc>().add(
        GatewaySpatialTuningChanged(verticalOffsetMeters: value),
      ),
    );
  }

  Widget _buildLerpFactorSlider(BuildContext context) {
    return _TuningSliderRow(
      label: 'Độ mượt bám đầu LERP',
      valueText: state.lerpFactor.toStringAsFixed(2),
      value: state.lerpFactor,
      min: AppConstants.minLerpFactor,
      max: AppConstants.maxLerpFactor,
      divisions: 22,
      disabled: disabled,
      onChanged: (double value) => context.read<GatewayBloc>().add(
        GatewaySpatialTuningChanged(lerpFactor: value),
      ),
    );
  }

  Widget _buildResetButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: disabled
          ? null
          : () => context.read<GatewayBloc>().add(
              const GatewaySpatialTuningResetRequested(),
            ),
      icon: const Icon(Icons.restart_alt_rounded),
      label: const Text('Khôi Phục Cỡ Chữ & Vị Trí Mặc Định'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 12, // chỉnh lề ngang bên trong nút khôi phục 3D
          vertical: 10, // chỉnh lề dọc bên trong nút khôi phục 3D
        ),
      ),
    );
  }
}

/// Hàng thanh trượt đơn lẻ chống tràn chữ ở màn hình hẹp 320dp cỡ chữ 1.6x.
class _TuningSliderRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final bool disabled;
  final ValueChanged<double> onChanged;

  const _TuningSliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.disabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final double clampedValue = value.clamp(min, max).toDouble();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildLabelRow(),
        Slider(
          value: clampedValue,
          min: min,
          max: max,
          divisions: divisions,
          activeColor: AppColors.primary,
          onChanged: disabled ? null : onChanged,
        ),
      ],
    );
  }

  Widget _buildLabelRow() {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodySecondary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8), // chỉnh khoảng cách giữa nhãn và giá trị thanh trượt
        Text(
          valueText,
          style: AppTextStyles.cardLabel.copyWith(color: AppColors.primary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
