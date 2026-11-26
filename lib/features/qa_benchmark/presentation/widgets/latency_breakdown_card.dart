import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/pipeline_latency_breakdown.dart';

/// Thẻ hiển thị phân rã độ trễ 5 chặng xử lý và đối chiếu ngưỡng 500 ms.
class LatencyBreakdownCard extends StatelessWidget {
  /// Bảng phân rã 5 chặng của bộ dịch Offline ML Kit.
  final PipelineLatencyBreakdown offlineBreakdown;

  /// Bảng phân rã 5 chặng của bộ dịch Cloud REST API khi chạy thành công.
  final PipelineLatencyBreakdown? cloudBreakdown;

  /// Cho biết bộ dịch Offline ML Kit có ít nhất một mẫu thành công hay không.
  final bool hasOfflineSuccess;

  /// Cho biết bộ dịch Cloud REST API đã chạy đối chứng nhưng thất bại toàn bộ.
  final bool hasCloudFailed;

  /// Tổng số mẫu câu đã chạy cho Offline ML Kit.
  final int offlineSampleCount;

  /// Tổng số mẫu câu đã chạy cho Cloud REST API.
  final int cloudSampleCount;

  const LatencyBreakdownCard({
    super.key,
    required this.offlineBreakdown,
    this.cloudBreakdown,
    this.hasOfflineSuccess = true,
    this.hasCloudFailed = false,
    this.offlineSampleCount = 12,
    this.cloudSampleCount = 12,
  });

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 12), // chỉnh khoảng cách dưới tiêu đề phân rã độ trễ
          _EngineBreakdownSection(
            title: 'Offline ML Kit',
            breakdown: offlineBreakdown,
            hasFailed: !hasOfflineSuccess,
            sampleCount: offlineSampleCount,
          ),
          if (cloudBreakdown != null || hasCloudFailed) _buildCloudSection(),
        ],
      ),
    );
  }

  Widget _buildCloudSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Divider(
          height: 24, // chỉnh khoảng cách đường ngăn cách hai bảng phân rã
          color: AppColors.border,
        ),
        if (hasCloudFailed && cloudBreakdown == null)
          _EngineFailureBanner(
            title: 'Cloud REST API',
            sampleCount: cloudSampleCount,
          )
        else if (cloudBreakdown != null)
          _EngineBreakdownSection(
            title: 'Cloud REST API',
            breakdown: cloudBreakdown!,
            hasFailed: false,
            sampleCount: cloudSampleCount,
          ),
      ],
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.speed_outlined, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề
        Expanded(
          child: Text(
            'Phân rã độ trễ 5 chặng',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Khối hiển thị chi tiết 5 chặng và tổng ngân sách cho một bộ dịch.
class _EngineBreakdownSection extends StatelessWidget {
  final String title;
  final PipelineLatencyBreakdown breakdown;
  final bool hasFailed;
  final int sampleCount;

  const _EngineBreakdownSection({
    required this.title,
    required this.breakdown,
    required this.hasFailed,
    required this.sampleCount,
  });

  @override
  Widget build(BuildContext context) {
    final Color accentColor = hasFailed
        ? AppColors.error
        : (breakdown.isWithinBudget ? AppColors.secondary : AppColors.warning);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSectionHeader(accentColor),
        const SizedBox(height: 8), // chỉnh khoảng cách giữa tiêu đề bộ dịch và các chặng
        _buildStagesColumn(accentColor),
        const SizedBox(height: 8), // chỉnh khoảng cách trước dòng tổng End-to-End
        _TotalBudgetRow(
          breakdown: breakdown,
          accentColor: accentColor,
          hasFailed: hasFailed,
          sampleCount: sampleCount,
        ),
      ],
    );
  }

  Widget _buildSectionHeader(Color accentColor) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8, // chỉnh khoảng cách ngang giữa tên bộ dịch và nhãn ngân sách
        runSpacing: 6, // chỉnh khoảng cách dọc nếu xuống dòng trên màn hình hẹp
        children: <Widget>[
          Text(
            title,
            style: AppTextStyles.cardValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          _BudgetStatusBadge(
            isWithinBudget: breakdown.isWithinBudget,
            accentColor: accentColor,
            hasFailed: hasFailed,
            sampleCount: sampleCount,
          ),
        ],
      ),
    );
  }

  Widget _buildStagesColumn(Color barColor) {
    final List<({String label, int durationMs})> stages =
        <({String label, int durationMs})>[
          (label: '1. Thu âm STT', durationMs: breakdown.sttCaptureMs),
          (label: '2. Cửa sổ Throttle', durationMs: breakdown.throttleWindowMs),
          (
            label: '3. Suy luận dịch',
            durationMs: breakdown.translationInferenceMs,
          ),
          (label: '4. Gateway 1 chiều', durationMs: breakdown.networkOneWayMs),
          (label: '5. Kết xuất WebXR', durationMs: breakdown.webxrRenderMs),
        ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: stages
          .map(
            (({String label, int durationMs}) stage) => _LatencyStageRow(
              label: stage.label,
              durationMs: stage.durationMs,
              barColor: barColor,
              hasFailed: hasFailed,
            ),
          )
          .toList(growable: false),
    );
  }
}

/// Khối thông báo ngắn khi toàn bộ các mẫu của một bộ dịch đều thất bại.
class _EngineFailureBanner extends StatelessWidget {
  final String title;
  final int sampleCount;

  const _EngineFailureBanner({
    required this.title,
    required this.sampleCount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8, // chỉnh khoảng cách ngang giữa tên bộ dịch và nhãn thất bại
          runSpacing: 6, // chỉnh khoảng cách dọc nếu xuống dòng trên màn hình hẹp
          children: <Widget>[
            Text(
              title,
              style: AppTextStyles.cardValue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            _BudgetStatusBadge(
              isWithinBudget: false,
              accentColor: AppColors.error,
              hasFailed: true,
              sampleCount: sampleCount,
            ),
          ],
        ),
      ],
    );
  }
}

/// Nhãn trạng thái cho biết tổng độ trễ có đạt ngưỡng 500 ms hay thất bại.
class _BudgetStatusBadge extends StatelessWidget {
  final bool isWithinBudget;
  final Color accentColor;
  final bool hasFailed;
  final int sampleCount;

  const _BudgetStatusBadge({
    required this.isWithinBudget,
    required this.accentColor,
    required this.hasFailed,
    required this.sampleCount,
  });

  @override
  Widget build(BuildContext context) {
    final String statusText = hasFailed
        ? 'Thất bại (0/$sampleCount)'
        : (isWithinBudget ? 'Đạt <= 500 ms' : 'Vượt > 500 ms');
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8, // chỉnh vùng đệm ngang nhãn trạng thái ngân sách
        vertical: 3, // chỉnh vùng đệm dọc nhãn trạng thái ngân sách
      ),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8), // chỉnh độ bo góc nhãn trạng thái
        border: Border.all(color: accentColor),
      ),
      child: Text(
        statusText,
        style: AppTextStyles.cardLabel.copyWith(color: accentColor),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Một dòng chặng độ trễ gồm nhãn, số mili-giây và thanh tỷ lệ tiến trình.
class _LatencyStageRow extends StatelessWidget {
  final String label;
  final int durationMs;
  final Color barColor;
  final bool hasFailed;

  const _LatencyStageRow({
    required this.label,
    required this.durationMs,
    required this.barColor,
    required this.hasFailed,
  });

  @override
  Widget build(BuildContext context) {
    final double ratio = hasFailed ? 0.0 : (durationMs / 500.0).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8), // chỉnh khoảng cách giữa các dòng chặng
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildLabelRow(),
          const SizedBox(height: 4), // chỉnh khoảng cách giữa nhãn chặng và thanh tỷ lệ
          ClipRRect(
            borderRadius: BorderRadius.circular(4), // chỉnh độ bo góc thanh tỷ lệ
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6, // chỉnh độ dày thanh tỷ lệ độ trễ
              backgroundColor: AppColors.surfaceHighlight,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabelRow() {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8, // chỉnh khoảng cách ngang giữa tên chặng và giá trị ms
        runSpacing: 2, // chỉnh khoảng cách dọc nếu tên chặng xuống dòng
        children: <Widget>[
          Text(
            label,
            style: AppTextStyles.cardLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            hasFailed ? '--' : '$durationMs ms',
            style: AppTextStyles.cardLabel.copyWith(color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Dòng tổng hợp End-to-End đối chiếu trực tiếp với ngưỡng 500 ms.
class _TotalBudgetRow extends StatelessWidget {
  final PipelineLatencyBreakdown breakdown;
  final Color accentColor;
  final bool hasFailed;
  final int sampleCount;

  const _TotalBudgetRow({
    required this.breakdown,
    required this.accentColor,
    required this.hasFailed,
    required this.sampleCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10, // chỉnh vùng đệm ngang khung tổng độ trễ
        vertical: 8, // chỉnh vùng đệm dọc khung tổng độ trễ
      ),
      decoration: _buildBoxDecoration(),
      child: _buildBudgetWrap(),
    );
  }

  BoxDecoration _buildBoxDecoration() {
    return BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc khung tổng độ trễ
      border: Border.all(color: accentColor.withValues(alpha: 0.5)),
    );
  }

  Widget _buildBudgetWrap() {
    final String valueText = hasFailed
        ? 'Thất bại (0/$sampleCount)'
        : '${breakdown.totalEndToEndMs} / 500 ms';
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8, // chỉnh khoảng cách ngang giữa nhãn tổng và giá trị tổng
        runSpacing: 4, // chỉnh khoảng cách dọc khi chữ phóng to xuống dòng
        children: <Widget>[
          const Text(
            'Tổng End-to-End',
            style: AppTextStyles.cardValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            valueText,
            style: AppTextStyles.cardValue.copyWith(color: accentColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}