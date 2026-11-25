import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_state.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/pages/history_screen.dart';

/// Thẻ tóm tắt số câu đã lưu và độ trễ trung bình giữa Offline và Cloud.
class HistorySummaryCard extends StatelessWidget {
  const HistorySummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    if (!_hasHistoryBloc(context)) {
      return _buildCard(context, const HistoryState.initial(), canOpen: false);
    }
    return BlocBuilder<HistoryBloc, HistoryState>(
      builder: (BuildContext context, HistoryState state) {
        return _buildCard(context, state, canOpen: true);
      },
    );
  }

  bool _hasHistoryBloc(BuildContext context) {
    try {
      BlocProvider.of<HistoryBloc>(context, listen: false);
      return true;
    } on Object {
      return false;
    }
  }

  Widget _buildCard(
    BuildContext context,
    HistoryState state, {
    required bool canOpen,
  }) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 10), // chỉnh khoảng cách dưới tiêu đề thẻ lịch sử
          Text(
            'Đã lưu ${state.records.length} câu hội thoại vào SQLite',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: 10), // chỉnh khoảng cách trên hàng đối chứng độ trễ
          _LatencyComparisonRow(state: state),
          const SizedBox(height: 12), // chỉnh khoảng cách trên nút mở màn hình lịch sử
          _buildOpenHistoryButton(context, canOpen),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.history_edu_outlined, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề lịch sử
        Expanded(
          child: Text(
            'Lịch sử hội thoại & Đối chứng độ trễ',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildOpenHistoryButton(BuildContext context, bool canOpen) {
    return OutlinedButton.icon(
      onPressed: canOpen ? () => _openHistoryScreen(context) : null,
      icon: const Icon(Icons.list_alt_rounded),
      label: const Text('Mở Lịch Sử & Xuất Báo Cáo'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 14, // chỉnh lề ngang bên trong nút mở lịch sử
          vertical: 12, // chỉnh lề dọc bên trong nút mở lịch sử
        ),
      ),
    );
  }

  void _openHistoryScreen(BuildContext context) {
    final HistoryBloc historyBloc = context.read<HistoryBloc>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<HistoryBloc>.value(
          value: historyBloc,
          child: const HistoryScreen(),
        ),
      ),
    );
  }
}

/// Hàng 2 cột đồng bộ chiều cao đối chứng độ trễ trung bình Offline và Cloud.
class _LatencyComparisonRow extends StatelessWidget {
  final HistoryState state;

  const _LatencyComparisonRow({required this.state});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _SummaryMetricBox(
              label: 'TB Offline (${state.offlineCount})',
              value: _formatLatency(state.offlineAverageLatencyMs),
              valueColor: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 10), // chỉnh khoảng cách ngang giữa hai cột đối chứng độ trễ
          Expanded(
            child: _SummaryMetricBox(
              label: 'TB Cloud (${state.cloudCount})',
              value: _formatLatency(state.cloudAverageLatencyMs),
              valueColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatLatency(double? avgMs) {
    if (avgMs == null) {
      return 'Chưa có';
    }
    return '${avgMs.toStringAsFixed(1)} ms';
  }
}

/// Ô thông số độ trễ trung bình không đặt chiều cao cố định để chống tràn.
class _SummaryMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _SummaryMetricBox({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12), // chỉnh vùng đệm bên trong ô thống kê độ trễ
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc ô thống kê độ trễ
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
          const SizedBox(height: 6), // chỉnh khoảng cách giữa nhãn và giá trị độ trễ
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
