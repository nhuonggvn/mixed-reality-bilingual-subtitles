import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/entities/gateway_status.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_state.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_state.dart';

/// Hàng hiển thị song song trạng thái của thiết bị xử lý và kính thực tế hỗn hợp.
class DeviceStatusRow extends StatelessWidget {
  const DeviceStatusRow({super.key});

  @override
  Widget build(BuildContext context) {
    if (!_hasGatewayBloc(context)) {
      return _buildWithSession(context, const GatewayStatus.initial());
    }
    return BlocBuilder<GatewayBloc, GatewayState>(
      builder: (BuildContext context, GatewayState state) {
        return _buildWithSession(context, state.gatewayStatus);
      },
    );
  }

  Widget _buildWithSession(BuildContext context, GatewayStatus gatewayStatus) {
    if (!_hasSubtitleSessionBloc(context)) {
      return _buildRow(gatewayStatus, const SubtitleSessionStatus.initial());
    }
    return BlocBuilder<SubtitleSessionBloc, SubtitleSessionState>(
      builder: (BuildContext context, SubtitleSessionState sessionState) {
        return _buildRow(gatewayStatus, sessionState.sessionStatus);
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

  /// Kiểm tra cây widget phía trên đã cung cấp SubtitleSessionBloc hay chưa.
  bool _hasSubtitleSessionBloc(BuildContext context) {
    try {
      BlocProvider.of<SubtitleSessionBloc>(context, listen: false);
      return true;
    } on Object {
      return false;
    }
  }

  Widget _buildRow(
    GatewayStatus gatewayStatus,
    SubtitleSessionStatus sessionStatus,
  ) {
    final String phoneStatusText = _resolvePhoneStatusText(sessionStatus);
    final String questStatusText = _resolveQuestStatusText(gatewayStatus);
    final Color questStatusColor = _resolveQuestStatusColor(gatewayStatus);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _DeviceStatusCard(
              roleLabel: 'Thiết bị xử lý',
              deviceName: AppConstants.processingDeviceName,
              statusText: phoneStatusText,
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

  String _resolvePhoneStatusText(SubtitleSessionStatus sessionStatus) {
    final bool isListening =
        sessionStatus.phase == SessionPhase.listening ||
        sessionStatus.phase == SessionPhase.reconnecting;
    final bool isOffline =
        sessionStatus.engineMode == TranslationEngineMode.offlineMlKit;
    if (isListening) {
      return isOffline
          ? 'Đang thu âm & dịch Offline'
          : 'Đang thu âm & dịch Cloud';
    }
    return isOffline ? 'Sẵn sàng xử lý Offline' : 'Sẵn sàng dịch Cloud API';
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
        const SizedBox(width: 6), // chỉnh khoảng cách giữa biểu tượng và nhãn
        Expanded(
          child: Text(
            roleLabel,
            style: AppTextStyles.cardLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
