import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_event.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_state.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/widgets/spatial_hud_sliders.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/widgets/spatial_mode_selector.dart';

/// Thẻ điều khiển trạm phát HTTPS / WSS và hiển thị thông số kết nối kính.
class GatewayControlCard extends StatelessWidget {
  const GatewayControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: BlocBuilder<GatewayBloc, GatewayState>(
        builder: (BuildContext context, GatewayState state) {
          return _GatewayCardBody(state: state);
        },
      ),
    );
  }
}

/// Phần thân thẻ điều khiển tách riêng để mỗi hàm dựng ngắn gọn, tối ưu.
class _GatewayCardBody extends StatelessWidget {
  final GatewayState state;

  const _GatewayCardBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final GatewayStatus status = state.gatewayStatus;
    final String? feedback = state.actionFeedback ?? status.errorMessage;
    final bool isError =
        state.operationState == GatewayOperationState.failure ||
            status.errorMessage != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _GatewayHeader(isRunning: status.isRunning),
        const SizedBox(height: 12), // chỉnh khoảng cách dưới tiêu đề trạm phát
        _GatewayUrlBox(status: status),
        const SizedBox(height: 12), // chỉnh khoảng cách dưới khung đường dẫn kính
        _GatewayMetricsRow(status: status),
        if (feedback != null)
          Padding(
            padding: const EdgeInsets.only(top: 10), // chỉnh khoảng cách trên thông báo
            child: _GatewayFeedbackText(message: feedback, isError: isError),
          ),
        const SizedBox(height: 14), // chỉnh khoảng cách trên cụm nút điều khiển
        _GatewayActionButtons(state: state),
      ],
    );
  }
}

/// Tiêu đề thẻ điều khiển kèm biểu tượng trạng thái phát sóng.
class _GatewayHeader extends StatelessWidget {
  final bool isRunning;

  const _GatewayHeader({required this.isRunning});

  @override
  Widget build(BuildContext context) {
    final Color iconColor =
        isRunning ? AppColors.secondary : AppColors.primary;
    return Row(
      children: <Widget>[
        Icon(Icons.wifi_tethering, size: 20, color: iconColor),
        const SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề
        const Expanded(
          child: Text(
            'Trạm phát Gateway HTTPS / WSS',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Khung hiển thị đường dẫn truy cập HTTPS để kính Meta Quest 3 mở trang WebXR.
class _GatewayUrlBox extends StatelessWidget {
  final GatewayStatus status;

  const _GatewayUrlBox({required this.status});

  @override
  Widget build(BuildContext context) {
    final String displayText = status.isRunning
        ? status.httpsUrl
        : 'Bật trạm phát để tạo đường dẫn HTTPS và WebSocket cho kính';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12), // chỉnh vùng đệm khung đường dẫn kết nối
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc khung đường dẫn
        border: Border.all(color: AppColors.border),
      ),
      child: _buildUrlContent(displayText),
    );
  }

  Widget _buildUrlContent(String displayText) {
    final List<String> extraUrls = status.isRunning
        ? status.allHttpsUrls
            .where((String url) => url != status.httpsUrl)
            .toList(growable: false)
        : const <String>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Địa chỉ truy cập trên trình duyệt kính',
          style: AppTextStyles.cardLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4), // chỉnh khoảng cách giữa nhãn và đường dẫn URL
        Text(
          displayText,
          style: status.isRunning
              ? AppTextStyles.cardValue.copyWith(color: AppColors.primary)
              : AppTextStyles.bodySecondary,
        ),
        if (extraUrls.isNotEmpty) _buildExtraUrlsText(extraUrls),
      ],
    );
  }

  Widget _buildExtraUrlsText(List<String> extraUrls) {
    return Padding(
      padding: const EdgeInsets.only(top: 6), // chỉnh khoảng cách trên danh sách địa chỉ dự phòng
      child: Text(
        'Địa chỉ mạng LAN khác: ${extraUrls.join(', ')}',
        style: AppTextStyles.bodySecondary,
      ),
    );
  }
}

/// Hàng hiển thị song song số thiết bị kết nối và độ trễ đo được.
class _GatewayMetricsRow extends StatelessWidget {
  final GatewayStatus status;

  const _GatewayMetricsRow({required this.status});

  @override
  Widget build(BuildContext context) {
    final String rttValue = status.lastRttMs != null
        ? '${status.lastRttMs} ms / ${status.oneWayLatencyMs} ms'
        : 'Chưa đo';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _GatewayMetricBox(
              label: 'Thiết bị kết nối',
              value: '${status.connectedClients} thiết bị',
              valueColor: status.connectedClients > 0
                  ? AppColors.secondary
                  : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 10), // chỉnh khoảng cách ngang giữa hai ô thông số
          Expanded(
            child: _GatewayMetricBox(
              label: 'Độ trễ RTT / 1 chiều',
              value: rttValue,
              valueColor: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ô thông số đơn lẻ tự đồng bộ chiều cao bên trong hàng thông số.
class _GatewayMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _GatewayMetricBox({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12), // chỉnh vùng đệm bên trong ô thông số
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc ô thông số
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.cardLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6), // chỉnh khoảng cách giữa nhãn và giá trị thông số
          Text(
            value,
            style: AppTextStyles.cardValue.copyWith(color: valueColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Dòng văn bản hiển thị kết quả thao tác hoặc cảnh báo lỗi gần nhất.
class _GatewayFeedbackText extends StatelessWidget {
  final String message;
  final bool isError;

  const _GatewayFeedbackText({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: AppTextStyles.bodySecondary.copyWith(
        color: isError ? AppColors.error : AppColors.secondary,
      ),
    );
  }
}

/// Cụm nút điều khiển xếp dọc giúp tránh tràn ngang ở màn hình hẹp 320dp.
class _GatewayActionButtons extends StatelessWidget {
  final GatewayState state;

  const _GatewayActionButtons({required this.state});

  @override
  Widget build(BuildContext context) {
    final bool isRunning = state.gatewayStatus.isRunning;
    final bool isStarting =
        state.operationState == GatewayOperationState.starting;
    final bool isStopping =
        state.operationState == GatewayOperationState.stopping;
    if (!isRunning) {
      return _buildStartColumn(context, isStarting);
    }
    return _buildRunningColumn(context, isStopping);
  }

  Widget _buildStartColumn(BuildContext context, bool isStarting) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ElevatedButton.icon(
          onPressed: isStarting
              ? null
              : () => context
                  .read<GatewayBloc>()
                  .add(const GatewayStartRequested()),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Bật Trạm Phát HTTPS / WSS'),
          style: _primaryButtonStyle(),
        ),
      ],
    );
  }

  Widget _buildRunningColumn(BuildContext context, bool isStopping) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SpatialModeSelector(
          activeMode: state.anchorMode,
          disabled: isStopping,
        ),
        const SizedBox(height: 12), // chỉnh khoảng cách giữa cụm chọn chế độ và thanh trượt HUD
        SpatialHudSliders(state: state, disabled: isStopping),
        const SizedBox(height: 12), // chỉnh khoảng cách dưới thanh trượt điều chỉnh 3D
        _buildPrimaryAction(
          context,
          disabled: isStopping,
          icon: Icons.subtitles_outlined,
          label: 'Gửi Phụ Đề Thử Sang Kính',
          event: const GatewayDemoSubtitleSent(),
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dọc giữa nút gửi thử và cụm nút phụ
        _buildServerSecondaryActions(context, isStopping),
      ],
    );
  }

  Widget _buildServerSecondaryActions(BuildContext context, bool isStopping) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSecondaryAction(
          context,
          disabled: isStopping,
          icon: Icons.speed_outlined,
          label: 'Đo Độ Trễ Ping RTT',
          event: const GatewayPingRequested(),
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dọc giữa nút đo ping và nút tắt trạm phát
        _buildSecondaryAction(
          context,
          disabled: isStopping,
          icon: Icons.stop_circle_outlined,
          label: 'Tắt Trạm Phát',
          event: const GatewayStopRequested(),
        ),
      ],
    );
  }

  Widget _buildPrimaryAction(
    BuildContext context, {
    required bool disabled,
    required IconData icon,
    required String label,
    required GatewayEvent event,
  }) {
    return ElevatedButton.icon(
      onPressed: disabled ? null : () => context.read<GatewayBloc>().add(event),
      icon: Icon(icon),
      label: Text(label),
      style: _primaryButtonStyle(),
    );
  }

  Widget _buildSecondaryAction(
    BuildContext context, {
    required bool disabled,
    required IconData icon,
    required String label,
    required GatewayEvent event,
  }) {
    return OutlinedButton.icon(
      onPressed: disabled ? null : () => context.read<GatewayBloc>().add(event),
      icon: Icon(icon),
      label: Text(label),
      style: _secondaryButtonStyle(),
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, // chỉnh lề ngang bên trong nút chính
        vertical: 12, // chỉnh lề dọc bên trong nút chính
      ),
    );
  }

  ButtonStyle _secondaryButtonStyle() {
    return OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, // chỉnh lề ngang bên trong nút phụ
        vertical: 12, // chỉnh lề dọc bên trong nút phụ
      ),
    );
  }
}
