import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';

/// Thẻ theo dõi 4 mốc kiểm thử độ bền 30 phút và hướng dẫn chạy script ADB.
class EnduranceChecklistCard extends StatelessWidget {
  /// Danh sách các mốc thời gian chuẩn tính bằng phút.
  static const List<int> minuteMarks = <int>[0, 10, 20, 30];

  /// Tập hợp các mốc phút đã được đánh dấu hoàn thành.
  final Set<int> completedMarks;

  /// Hàm gọi lại khi người dùng bấm chọn hoặc bỏ chọn một mốc phút.
  final ValueChanged<int> onMarkToggled;

  const EnduranceChecklistCard({
    super.key,
    required this.completedMarks,
    required this.onMarkToggled,
  });

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 8), // chỉnh khoảng cách dưới tiêu đề kiểm thử độ bền
          _buildTargetDevicesText(),
          const SizedBox(height: 10), // chỉnh khoảng cách trên nhóm chip mốc thời gian
          _buildMarkChips(),
          const SizedBox(height: 10), // chỉnh khoảng cách dưới nhóm chip mốc thời gian
          _buildProgressLabel(),
          const SizedBox(height: 10), // chỉnh khoảng cách trên hộp hướng dẫn ADB
          _buildAdbGuideBox(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.timer_outlined, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề
        Expanded(
          child: Text(
            'Kiểm thử độ bền 30 phút',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildTargetDevicesText() {
    return const Text(
      'Đánh dấu các mốc đo pin, nhiệt độ và RAM cho ${AppConstants.processingDeviceName} cùng ${AppConstants.displayDeviceName}.',
      style: AppTextStyles.bodySecondary,
    );
  }

  Widget _buildMarkChips() {
    return Wrap(
      spacing: 8, // chỉnh khoảng cách ngang giữa các chip mốc phút
      runSpacing: 8, // chỉnh khoảng cách dọc khi chip xuống dòng ở màn hình nhỏ
      children: minuteMarks
          .map(
            (int mark) => FilterChip(
              label: Text(
                '$mark phút',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: completedMarks.contains(mark),
              selectedColor: AppColors.secondary.withValues(alpha: 0.22),
              checkmarkColor: AppColors.secondary,
              onSelected: (_) => onMarkToggled(mark),
            ),
          )
          .toList(growable: false),
    );
  }

  Widget _buildProgressLabel() {
    return Text(
      'Đã hoàn thành ${completedMarks.length}/${minuteMarks.length} mốc kiểm thử',
      style: AppTextStyles.cardLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildAdbGuideBox() {
    return Container(
      padding: const EdgeInsets.all(10), // chỉnh vùng đệm khung hướng dẫn chạy script ADB
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10), // chỉnh độ bo góc khung hướng dẫn ADB
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'Chạy scripts/qa_measure_device.ps1 qua ADB để ghi nhận mức pin, nhiệt độ, điện áp và RAM ra tệp CSV tại từng mốc.',
        style: AppTextStyles.bodySecondary,
      ),
    );
  }
}