import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';

/// Thẻ xem trước bố cục phụ đề song ngữ sẽ hiển thị trên kính Meta Quest 3.
class BilingualPreviewCard extends StatelessWidget {
  const BilingualPreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 12), // chỉnh khoảng cách dưới tiêu đề khung xem trước
          _buildLanguageBadge(),
          const SizedBox(height: 10), // chỉnh khoảng cách giữa nhãn ngôn ngữ và văn bản gốc
          const Text(
            'Hello, welcome to the real-time mixed reality translation system.',
            style: AppTextStyles.subtitleOriginal,
          ),
          const SizedBox(height: 8), // chỉnh khoảng cách giữa văn bản gốc và bản dịch
          const Text(
            'Xin chào, chào mừng đến với hệ thống dịch thuật thực tế hỗn hợp thời gian thực.',
            style: AppTextStyles.subtitleTranslated,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: <Widget>[
        Icon(Icons.subtitles_outlined, size: 20, color: AppColors.primary),
        SizedBox(width: 8), // chỉnh khoảng cách giữa biểu tượng và tiêu đề
        Expanded(
          child: Text(
            'Khung xem trước phụ đề song ngữ',
            style: AppTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10, // chỉnh vùng đệm ngang nhãn cặp ngôn ngữ
        vertical: 4, // chỉnh vùng đệm dọc nhãn cặp ngôn ngữ
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(8), // chỉnh độ bo góc nhãn ngôn ngữ
      ),
      child: const Text(
        '${AppConstants.defaultSourceLanguage} sang ${AppConstants.defaultTargetLanguage}',
        style: AppTextStyles.cardLabel,
      ),
    );
  }
}
