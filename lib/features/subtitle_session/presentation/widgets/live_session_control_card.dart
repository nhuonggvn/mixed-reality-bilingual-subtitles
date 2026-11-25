import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_event.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_state.dart';

/// Thẻ điều khiển phiên thu âm trực tiếp và dịch máy song ngữ ngoại tuyến.
class LiveSessionControlCard extends StatelessWidget {
  const LiveSessionControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: BlocBuilder<SubtitleSessionBloc, SubtitleSessionState>(
        builder: (BuildContext context, SubtitleSessionState state) {
          return _LiveSessionCardBody(state: state);
        },
      ),
    );
  }
}

/// Phần thân thẻ điều khiển tách riêng để giữ hàm dựng ngắn gọn, tối ưu.
class _LiveSessionCardBody extends StatelessWidget {
  final SubtitleSessionState state;

  const _LiveSessionCardBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final SubtitleSessionStatus status = state.sessionStatus;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _LiveSessionHeader(phase: status.phase),
        const SizedBox(height: 12), // chỉnh khoảng cách dưới tiêu đề phiên dịch
        _LiveSessionStatusBox(state: state),
        const SizedBox(height: 12), // chỉnh khoảng cách dưới hộp trạng thái phiên
        _LiveSessionMetricsRow(status: status),
        const SizedBox(height: 14), // chỉnh khoảng cách trên cụm nút điều khiển phiên
        _LiveSessionActionButtons(status: status),
      ],
    );
  }
}

/// Tiêu đề khu vực điều khiển phiên dịch giọng nói thời gian thực.
class _LiveSessionHeader extends StatelessWidget {
  final SessionPhase phase;

  const _LiveSessionHeader({required this.phase});

  @override
  Widget build(BuildContext context) {
    final bool isActive =
        phase == SessionPhase.listening || phase == SessionPhase.reconnecting;
    final Color iconColor = isActive ? AppColors.secondary : AppColors.primary;
    return Row(
      children: <Widget>[
        Icon(Icons.mic_none_rounded, size: 20, color: iconColor),
        const SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng micro và tiêu đề
        const Expanded(
          child: Text(
            'Phiên dịch giọng nói thời gian thực',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Hộp hiển thị trạng thái phiên thu âm, gói ngôn ngữ và thông báo phản hồi.
class _LiveSessionStatusBox extends StatelessWidget {
  final SubtitleSessionState state;

  const _LiveSessionStatusBox({required this.state});

  @override
  Widget build(BuildContext context) {
    final SubtitleSessionStatus status = state.sessionStatus;
    final String? detailMessage = status.errorMessage ?? state.feedbackMessage;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12), // chỉnh vùng đệm hộp trạng thái phiên thu âm
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc hộp trạng thái phiên
        border: Border.all(color: AppColors.border),
      ),
      child: _buildStatusContent(status, detailMessage),
    );
  }

  Widget _buildStatusContent(
    SubtitleSessionStatus status,
    String? detailMessage,
  ) {
    final bool isCloud =
        status.engineMode == TranslationEngineMode.cloudRestApi;
    final String modelText = isCloud
        ? 'Chế độ đối chứng: Dịch qua Cloud REST API'
        : (status.areModelsReady
              ? 'Đã sẵn sàng Offline'
              : 'Chưa kiểm tra gói ngôn ngữ');
    final Color modelColor = isCloud
        ? AppColors.primary
        : (status.areModelsReady ? AppColors.secondary : AppColors.warning);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _resolvePhaseLabel(status.phase),
          style: AppTextStyles.cardValue.copyWith(
            color: _resolvePhaseColor(status.phase),
          ),
        ),
        const SizedBox(height: 6), // chỉnh khoảng cách giữa trạng thái phiên và gói ngôn ngữ
        Text(modelText, style: AppTextStyles.bodySecondary.copyWith(color: modelColor)),
        if (detailMessage != null) _buildDetailText(status, detailMessage),
      ],
    );
  }

  Widget _buildDetailText(SubtitleSessionStatus status, String detailMessage) {
    final bool isError =
        status.phase == SessionPhase.error || status.errorMessage != null;
    return Padding(
      padding: const EdgeInsets.only(top: 6), // chỉnh khoảng cách trên thông báo chi tiết
      child: Text(
        detailMessage,
        style: AppTextStyles.bodySecondary.copyWith(
          color: isError ? AppColors.error : AppColors.textSecondary,
        ),
      ),
    );
  }

  String _resolvePhaseLabel(SessionPhase phase) {
    switch (phase) {
      case SessionPhase.idle:
        return 'Đang tắt';
      case SessionPhase.preparingModels:
        return 'Đang tải gói dịch Offline';
      case SessionPhase.listening:
        return 'Đang nghe trực tiếp';
      case SessionPhase.reconnecting:
        return 'Đang tự động nối phiên';
      case SessionPhase.error:
        return 'Lỗi phiên thu âm';
    }
  }

  Color _resolvePhaseColor(SessionPhase phase) {
    switch (phase) {
      case SessionPhase.idle:
        return AppColors.textPrimary;
      case SessionPhase.preparingModels:
      case SessionPhase.reconnecting:
        return AppColors.warning;
      case SessionPhase.listening:
        return AppColors.secondary;
      case SessionPhase.error:
        return AppColors.error;
    }
  }
}

/// Hàng hiển thị song song số câu đã chốt và độ trễ dịch ML Kit.
class _LiveSessionMetricsRow extends StatelessWidget {
  final SubtitleSessionStatus status;

  const _LiveSessionMetricsRow({required this.status});

  @override
  Widget build(BuildContext context) {
    final String latencyText = status.lastTranslationLatencyMs != null
        ? '${status.lastTranslationLatencyMs} ms'
        : 'Chưa đo';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _LiveSessionMetricBox(
              label: 'Số câu đã chốt',
              value: '${status.completedSentences} câu',
            ),
          ),
          const SizedBox(width: 10), // chỉnh khoảng cách ngang giữa hai ô thông số dịch
          Expanded(
            child: _LiveSessionMetricBox(
              label: 'Tốc độ dịch ML Kit',
              value: latencyText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ô thông số đơn lẻ đồng bộ chiều cao bên trong hàng thông số phiên dịch.
class _LiveSessionMetricBox extends StatelessWidget {
  final String label;
  final String value;

  const _LiveSessionMetricBox({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12), // chỉnh vùng đệm bên trong ô thông số phiên dịch
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc ô thông số phiên dịch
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
            style: AppTextStyles.cardValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Cụm 3 nút điều khiển xếp dọc giúp chống tràn ngang trên màn hình hẹp.
class _LiveSessionActionButtons extends StatelessWidget {
  final SubtitleSessionStatus status;

  const _LiveSessionActionButtons({required this.status});

  @override
  Widget build(BuildContext context) {
    final bool isPreparing = status.phase == SessionPhase.preparingModels;
    final bool isActive =
        status.phase == SessionPhase.listening ||
        status.phase == SessionPhase.reconnecting;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildPrimaryToggleButton(context, isPreparing, isActive),
        const SizedBox(height: 8), // chỉnh khoảng cách dọc giữa nút chính và cụm nút cấu hình
        _buildConfigButtons(context, isPreparing),
      ],
    );
  }

  Widget _buildConfigButtons(BuildContext context, bool isPreparing) {
    final IconData engineIcon =
        status.engineMode == TranslationEngineMode.offlineMlKit
        ? Icons.offline_bolt_outlined
        : Icons.cloud_sync_outlined;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSecondaryButton(
          context,
          disabled: isPreparing,
          icon: engineIcon,
          label: 'Bộ Dịch: ${status.engineMode.displayLabel}',
          event: const SubtitleEngineModeToggled(),
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dọc giữa nút bộ dịch và nút đảo chiều
        _buildSecondaryButton(
          context,
          disabled: isPreparing,
          icon: Icons.swap_horiz_rounded,
          label: 'Đảo Chiều: ${status.direction.displayLabel}',
          event: const SubtitleDirectionToggled(),
        ),
        const SizedBox(height: 8), // chỉnh khoảng cách dọc giữa nút đảo chiều và nút tải gói
        _buildSecondaryButton(
          context,
          disabled: isPreparing,
          icon: Icons.download_for_offline_outlined,
          label: 'Kiểm Tra / Tải Gói Dịch Offline',
          event: const SubtitleModelsCheckRequested(),
        ),
      ],
    );
  }

  Widget _buildPrimaryToggleButton(
    BuildContext context,
    bool isPreparing,
    bool isActive,
  ) {
    final IconData icon = isActive
        ? Icons.stop_circle_outlined
        : Icons.mic_rounded;
    final String label = isActive
        ? 'Dừng Phiên Dịch Giọng Nói'
        : 'Bắt Đầu Nghe & Dịch Trực Tiếp';
    final SubtitleSessionEvent event = isActive
        ? const SubtitleSessionStopRequested()
        : const SubtitleSessionStartRequested();
    return ElevatedButton.icon(
      onPressed: isPreparing
          ? null
          : () => context.read<SubtitleSessionBloc>().add(event),
      icon: Icon(icon),
      label: Text(label),
      style: _primaryButtonStyle(),
    );
  }

  Widget _buildSecondaryButton(
    BuildContext context, {
    required bool disabled,
    required IconData icon,
    required String label,
    required SubtitleSessionEvent event,
  }) {
    return OutlinedButton.icon(
      onPressed: disabled
          ? null
          : () => context.read<SubtitleSessionBloc>().add(event),
      icon: Icon(icon),
      label: Text(label),
      style: _secondaryButtonStyle(),
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, // chỉnh lề ngang bên trong nút bật tắt phiên dịch
        vertical: 12, // chỉnh lề dọc bên trong nút bật tắt phiên dịch
      ),
    );
  }

  ButtonStyle _secondaryButtonStyle() {
    return OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, // chỉnh lề ngang bên trong nút phụ phiên dịch
        vertical: 12, // chỉnh lề dọc bên trong nút phụ phiên dịch
      ),
    );
  }
}
