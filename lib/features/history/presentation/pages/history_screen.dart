import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/custom_app_bar.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_event.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_state.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/widgets/history_record_tile.dart';

/// Màn hình xem lại, tìm kiếm, xóa và xuất báo cáo lịch sử phụ đề SQLite.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<HistoryBloc, HistoryState>(
      listenWhen: _shouldCopyExportedReport,
      listener: _handleExportedReport,
      child: Scaffold(
        appBar: _buildAppBar(context),
        body: _buildBody(context),
      ),
    );
  }

  bool _shouldCopyExportedReport(HistoryState previous, HistoryState current) {
    return current.exportedReport != null &&
        current.exportedReport != previous.exportedReport;
  }

  Future<void> _handleExportedReport(
    BuildContext context,
    HistoryState state,
  ) async {
    final String? report = state.exportedReport;
    if (report == null) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: report));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép báo cáo lịch sử vào bảng tạm'),
      ),
    );
  }

  CustomAppBar _buildAppBar(BuildContext context) {
    return CustomAppBar(
      title: 'Lịch sử hội thoại',
      subtitle: 'Lưu trữ SQLite và đối chứng độ trễ',
      actions: <Widget>[
        IconButton(
          tooltip: 'Sao chép báo cáo',
          icon: const Icon(Icons.copy_all_outlined),
          onPressed: () => context
              .read<HistoryBloc>()
              .add(const HistoryExportRequested()),
        ),
        IconButton(
          tooltip: 'Xóa tất cả',
          icon: const Icon(Icons.delete_sweep_outlined),
          onPressed: () => _confirmClearAll(context),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(14), // chỉnh lề xung quanh màn hình lịch sử
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildSearchField(context),
            const SizedBox(height: 10), // chỉnh khoảng cách giữa ô tìm kiếm và hàng thống kê
            BlocBuilder<HistoryBloc, HistoryState>(
              builder: _buildStatsAndList,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      onChanged: (String value) => context
          .read<HistoryBloc>()
          .add(HistorySearchQueryChanged(value)),
      decoration: InputDecoration(
        hintText: 'Nhập từ khóa câu gốc hoặc bản dịch',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // chỉnh độ bo góc ô tìm kiếm lịch sử
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // chỉnh độ bo góc viền ô tìm kiếm
          borderSide: const BorderSide(color: AppColors.border),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12, // chỉnh vùng đệm ngang bên trong ô tìm kiếm
          vertical: 10, // chỉnh vùng đệm dọc bên trong ô tìm kiếm
        ),
      ),
    );
  }

  Widget _buildStatsAndList(BuildContext context, HistoryState state) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _HistoryStatsRow(state: state),
          const SizedBox(height: 10), // chỉnh khoảng cách giữa hàng thống kê và danh sách
          Expanded(child: _buildRecordsContent(context, state)),
        ],
      ),
    );
  }

  Widget _buildRecordsContent(BuildContext context, HistoryState state) {
    if (state.status == HistoryViewStatus.loading && state.records.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == HistoryViewStatus.failure && state.records.isEmpty) {
      return _buildMessageState(
        state.errorMessage ?? 'Không thể tải dữ liệu lịch sử',
      );
    }
    if (state.records.isEmpty) {
      return _buildMessageState('Chưa có câu hội thoại nào được lưu.');
    }
    return _buildRecordsList(context, state.records);
  }

  Widget _buildMessageState(String message) {
    return Center(
      child: Text(
        message,
        style: AppTextStyles.bodySecondary,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildRecordsList(
    BuildContext context,
    List<SubtitleHistoryRecord> records,
  ) {
    return ListView.separated(
      itemCount: records.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: 10), // chỉnh khoảng cách dọc giữa các thẻ bản ghi
      itemBuilder: (BuildContext itemContext, int index) {
        final SubtitleHistoryRecord record = records[index];
        return HistoryRecordTile(
          record: record,
          onDelete: record.id == null
              ? null
              : () => context
                    .read<HistoryBloc>()
                    .add(HistoryRecordDeleteRequested(record.id!)),
        );
      },
    );
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final HistoryBloc bloc = context.read<HistoryBloc>();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => _buildConfirmDialog(dialogContext),
    );
    if (confirmed == true) {
      bloc.add(const HistoryClearAllRequested());
    }
  }

  AlertDialog _buildConfirmDialog(BuildContext dialogContext) {
    return AlertDialog(
      title: const Text('Xóa toàn bộ lịch sử'),
      content: const Text(
        'Bạn có chắc muốn xóa sạch tất cả các câu hội thoại đã lưu trong SQLite không?',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Xác nhận xóa'),
        ),
      ],
    );
  }
}

/// Hàng thống kê 2 cột đồng bộ chiều cao hiển thị số lượng và độ trễ TB.
class _HistoryStatsRow extends StatelessWidget {
  final HistoryState state;

  const _HistoryStatsRow({required this.state});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _HistoryStatBox(
              label: 'TB Offline (${state.offlineCount})',
              value: _formatAvg(state.offlineAverageLatencyMs),
              valueColor: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 10), // chỉnh khoảng cách ngang giữa hai ô thống kê lịch sử
          Expanded(
            child: _HistoryStatBox(
              label: 'TB Cloud (${state.cloudCount})',
              value: _formatAvg(state.cloudAverageLatencyMs),
              valueColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatAvg(double? value) =>
      value == null ? 'Chưa có' : '${value.toStringAsFixed(1)} ms';
}

/// Ô thống kê đơn lẻ tự giãn theo chiều cao nội dung chữ.
class _HistoryStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _HistoryStatBox({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10), // chỉnh vùng đệm bên trong ô thống kê màn hình lịch sử
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc ô thống kê lịch sử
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
          const SizedBox(height: 4), // chỉnh khoảng cách giữa nhãn và giá trị thống kê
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
