import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_state.dart';

/// Hàng hiển thị song song trạng thái của thiết bị xử lý và kính thực tế hỗn hợp.
class DeviceStatusRow extends StatelessWidget {
  const DeviceStatusRow({super.key});

  @override
  Widget build(BuildContext context) {
    if (!_hasGatewayBloc(context)) {
      return _buildRow(const GatewayStatus.initial());
    }
    return BlocBuilder<GatewayBloc, GatewayState>(
      builder: (BuildContext context, GatewayState state) {
        return _buildRow(state.gatewayStatus);
      },
    );
  }

  /// Kiểm tra cây widget phía trên đã cung cấp GatewayBloc hay chưa.
  bool _hasGatewayBloc(BuildContext context) {
    try {
      BlocProvider.of<GatewayBloc>(context, listen: false);
      return true;
    } on Object {
      return false;
    }
  }

  Widget _buildRow(GatewayStatus status) {
    final String questStatusText = _resolveQuestStatusText(status);
    final Color questStatusColor = _resolveQuestStatusColor(status);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Expanded(
            child: _DeviceStatusCard(
              roleLabel: 'Thiết bị xử lý',
              deviceName: AppConstants.processingDeviceName,
              statusText: 'Sẵn sàng xử lý Offline',
              statusColor: AppColors.secondary,
              icon: Icons.smartphone,
            ),
          ),
          const SizedBox(width: 12), // chỉnh khoảng cách ngang giữa hai thẻ thiết bị
          Expanded(
            child: _DeviceStatusCard(
              roleLabel: 'Thiết bị hiển thị',
              deviceName: AppConstants.displayDeviceName,
              statusText: questStatusText,
              statusColor: questStatusColor,
              icon: Icons.vrpano_outlined,
            ),
          ),
        ],
      ),
    );
  }

  String _resolveQuestStatusText(GatewayStatus status) {
    if (status.connectedClients > 0) {
      return 'Đã kết nối (${status.connectedClients} thiết bị)';
    }
    if (status.isRunning) {
      return 'Chờ kính tại cổng ${status.port}';
    }
    return 'Chưa kết nối WebXR';
  }

  Color _resolveQuestStatusColor(GatewayStatus status) {
    if (status.connectedClients > 0) {
      return AppColors.secondary;
    }
    return AppColors.warning;
  }
}

/// Thẻ con tái sử dụng để hiển thị thông tin một thiết bị trong cặp ghép nối.
class _DeviceStatusCard extends StatelessWidget {
  final String roleLabel;
  final String deviceName;
  final String statusText;
  final Color statusColor;
  final IconData icon;

  const _DeviceStatusCard({
    required this.roleLabel,
    required this.deviceName,
    required this.statusText,
    required this.statusColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      padding: const EdgeInsets.all(14), // chỉnh vùng đệm bên trong thẻ thiết bị
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeaderRow(),
          const SizedBox(height: 8), // chỉnh khoảng cách dưới nhãn vai trò
          Text(
            deviceName,
            style: AppTextStyles.cardValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6), // chỉnh khoảng cách trên dòng trạng thái
          Text(
            statusText,
            style: AppTextStyles.bodySecondary.copyWith(color: statusColor),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: statusColor),
        const SizedBox(width: 6), // chỉnh khoảng cách giữa biểu tư