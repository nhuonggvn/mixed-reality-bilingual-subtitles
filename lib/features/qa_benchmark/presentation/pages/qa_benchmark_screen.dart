import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/core/widgets/custom_app_bar.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_bloc.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_event.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_state.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/widgets/accuracy_comparison_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/widgets/endurance_checklist_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/widgets/latency_breakdown_card.dart';

/// Màn hình thực nghiệm QA chạy 12 câu chuẩn, đối chứng Cloud và theo dõi 30 phút.
class QaBenchmarkScreen extends StatelessWidget {
  const QaBenchmarkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: <BlocListener<QaBenchmarkBloc, QaBenchmarkState>>[
        BlocListener<QaBenchmarkBloc, QaBenchmarkState>(
          listenWhen: _shouldCopyMarkdown,
          listener: _handleExportedMarkdown,
        ),
        BlocListener<QaBenchmarkBloc, QaBenchmarkState>(
          listenWhen: _shouldShowError,
          listener: _handleErrorMessage,
        ),
      ],
      child: Scaffold(
        appBar: _buildAppBar(context),
        body: _buildBody(),
      ),
    );
  }

  bool _shouldCopyMarkdown(QaBenchmarkState previous, QaBenchmarkState current) {
    return current.exportedMarkdown != null &&
        (current.exportedMarkdown != previous.exportedMarkdown ||
            current.exportNonce != previous.exportNonce);
  }

  bool _shouldShowError(QaBenchmarkState previous, QaBenchmarkState current) {
    return current.errorMessage != null &&
        (current.errorMessage != previous.errorMessage ||
            current.errorNonce != previous.errorNonce);
  }

  Future<void> _handleExportedMarkdown(
    BuildContext context,
    QaBenchmarkState state,
  ) async {
    final String? markdown = state.exportedMarkdown;
    if (markdown == null) {
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: markdown));
      if (!context.mounted) {
        return;
      }
      _showSnackBar(context, 'Đã sao chép báo cáo QA Markdown vào bảng tạm');
    } on PlatformException catch (error) {
      if (!context.mounted) {
        return;
      }
      _showSnackBar(
        context,
        'Không thể sao chép vào bảng tạm: ${error.message ?? error.code}',
      );
    }
  }

  void _handleErrorMessage(BuildContext context, QaBenchmarkState state) {
    final String? message = state.errorMessage;
    if (message == null) {
      return;
    }
    _showSnackBar(context, message);
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  CustomAppBar _buildAppBar(BuildContext context) {
    return CustomAppBar(
      title: 'Thực nghiệm QA',
      subtitle: 'Đo độ trễ 5 chặng, BLEU và WER',
      actions: <Widget>[
        IconButton(
          tooltip: 'Sao chép báo cáo Markdown',
          icon: const Icon(Icons.copy_all_outlined),
          onPressed: () => _onCopyReportPressed(context),
        ),
      ],
    );
  }

  void _onCopyReportPressed(BuildContext context) {
    final QaBenchmarkBloc bloc = context.read<QaBenchmarkBloc>();
    if (bloc.state.summary == null) {
      _showSnackBar(
        context,
        'Vui lòng chạy đánh giá trước khi sao chép báo cáo',
      );
      return;
    }
    bloc.add(const QaBenchmarkExportMarkdownRequested());
  }

  Widget _buildBody() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16), // chỉnh khoảng cách lề màn hình thực nghiệm QA
        child: BlocBuilder<QaBenchmarkBloc, QaBenchmarkState>(
          builder: _buildContentColumn,
        ),
      ),
    );
  }

  Widget _buildContentColumn(BuildContext context, QaBenchmarkState state) {
    final BenchmarkReportSummary? summary = state.summary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _BenchmarkControlCard(state: state),
        if (summary != null) _buildSummarySection(summary),
        const SizedBox(height: 14), // chỉnh khoảng cách trước thẻ kiểm thử độ bền 30 phút
        EnduranceChecklistCard(
          completedMarks: state.completedEnduranceMarks,
          onMarkToggled: (int mark) => context
              .read<QaBenchmarkBloc>()
              .add(QaBenchmarkEnduranceMarkToggled(mark)),
        ),
      ],
    );
  }

  Widget _buildSummarySection(BenchmarkReportSummary summary) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 14), // chỉnh khoảng cách giữa thẻ điều khiển và phân rã độ trễ
        LatencyBreakdownCard(
          offlineBreakdown: summary.offlineBreakdown,
          cloudBreakdown: summary.hasCloudSuccess
              ? summary.cloudBreakdown
              : null,
          hasOfflineSuccess: summary.hasOfflineSuccess,
          hasCloudFailed: summary.hasCloudEvaluated && !summary.hasCloudSuccess,
          offlineSampleCount: summary.offlineMetrics.length,
          cloudSampleCount: summary.cloudMetrics.length,
        ),
        const SizedBox(height: 14), // chỉnh khoảng cách giữa phân rã độ trễ và bảng đối chứng
        AccuracyComparisonCard(summary: summary),
      ],
    );
  }
}

/// Thẻ điều khiển bật/tắt đối chứng Cloud và kích hoạt chạy 12 câu chuẩn.
class _BenchmarkControlCard extends StatelessWidget {
  final QaBenchmarkState state;

  const _BenchmarkControlCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 6), // chỉnh khoảng cách giữa tiêu đề và công tắc đối chứng
          _buildCloudSwitch(context),
          const SizedBox(height: 10), // chỉnh khoảng cách giữa công tắc và nút chạy đánh giá
          _buildRunButton(context),
          if (state.isRunning) _buildLoadingIndicator(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.analytics_outlined, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề điều khiển
        Expanded(
          child: Text(
            'Bộ kiểm thử định lượng 12 câu chuẩn',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildCloudSwitch(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'Đối chứng Cloud REST API',
          style: AppTextStyles.cardValue,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: const Text(
          'Chạy song song Offline ML Kit và Cloud trên tập câu chuẩn',
          style: AppTextStyles.bodySecondary,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        value: state.includeCloud,
        onChanged: state.isRunning
            ? null
            : (_) => context.read<QaBenchmarkBloc>().add(
                const QaBenchmarkIncludeCloudToggled(),
              ),
      ),
    );
  }

  Widget _buildRunButton(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 14, // chỉnh vùng đệm ngang nút chạy đánh giá
          vertical: 12, // chỉnh vùng đệm dọc để nút tự giãn khi chữ phóng to
        ),
      ),
      onPressed: state.isRunning
          ? null
          : () => context.read<QaBenchmarkBloc>().add(
              const QaBenchmarkRunRequested(),
            ),
      icon: _buildButtonIcon(),
      label: Text(
        state.isRunning
            ? 'Đang chạy đánh giá 12 câu'
            : 'Chạy Đánh Giá 12 Câu Chuẩn',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildButtonIcon() {
    if (state.isRunning) {
      return const SizedBox(
        width: 18, // chỉnh chiều rộng vòng xoay khi đang chạy benchmark
        height: 18, // chỉnh chiều cao vòng xoay khi đang chạy benchmark
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return const Icon(Icons.play_arrow_rounded);
  }

  Widget _buildLoadingIndicator() {
    return const Padding(
      padding: EdgeInsets.only(top: 10), // chỉnh khoảng cách trên thanh tiến trình đang chạy
      child: LinearProgressIndicator(
        backgroundColor: AppColors.surfaceHighlight,
      ),
    );
  }
}