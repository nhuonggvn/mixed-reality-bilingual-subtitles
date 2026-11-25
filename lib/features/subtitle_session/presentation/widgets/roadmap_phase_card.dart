import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';

/// Thẻ tóm tắt tiến độ giai đoạn hiện tại và bước tiếp theo của đồ án.
class RoadmapPhaseCard extends StatelessWidget {
  const RoadmapPhaseCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 10), // chỉnh khoảng cách dưới tiêu đề tiến độ
          const Text(
            'Giai đoạn 4 hoàn tất: Đã hoàn thiện lưu trữ lịch sử SQLite, điều khiển hiển thị WebXR từ xa và công tắc đối chứng Cloud REST API.',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: 8), // chỉnh khoảng cách giữa hai dòng mô tả tiến độ
          const Text(
            'Bước tiếp theo (Giai đoạn 5): Thực nghiệm đo đạc QA toàn hệ thống và hoàn thiện Báo cáo đồ án tốt nghiệp.',
            style: AppTextStyles.bodySecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.route_outlined, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề
        Expanded(
          child: Text(
            'Tiến độ triển khai đồ án',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
