import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/bilingual_subtitle.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_state.dart';

/// Thẻ xem trước bố cục phụ đề song ngữ sẽ hiển thị trên kính Meta Quest 3.
class BilingualPreviewCard extends StatelessWidget {
  const BilingualPreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    if (!_hasSubtitleSessionBloc(context)) {
      return _buildCard(null);
    }
    return BlocBuilder<SubtitleSessionBloc, SubtitleSessionState>(
      builder: (BuildContext context, SubtitleSessionState state) {
        return _buildCard(state.currentSubtitle);
      },
    );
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

  Widget _buildCard(BilingualSubtitle? subtitle) {
    final String badgeText = subtitle != null
        ? subtitle.direction.displayLabel
        : '${AppConstants.defaultSourceLanguage} sang ${AppConstants.defaultTargetLanguage}';
    final String originalText = subtitle?.sourceText ??
        'Hello, welcome to the real-time mixed reality translation system.';
    final String translatedText = subtitle?.translatedText ??
        'Xin chào, chào mừng đến với hệ thống dịch thuật thực tế hỗn hợp thời gian thực.';
    return BaseInfoCard(
      child: _buildCardColumn(
        badgeText: badgeText,
        originalText: originalText,
        translatedText: translatedText,
        subtitle: subtitle,
      ),
    );
  }

  Widget _buildCardColumn({
    required String badgeText,
    required String originalText,
    required String translatedText,
    required BilingualSubtitle? subtitle,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildHeader(),
        const SizedBox(height: 12), // chỉnh khoảng cách dưới tiêu đề khung xem trước
        _buildBadgeRow(badgeText, subtitle),
        const SizedBox(height: 10), // chỉnh khoảng cách giữa nhãn ngôn ngữ và văn bản gốc
        Text(originalText, style: AppTextStyles.subtitleOriginal),
        const SizedBox(height: 8), // chỉnh khoảng cách giữa văn bản gốc và bản dịch
        Text(translatedText, style: AppTextStyles.subtitleTranslated),
        if (subtitle != null) _buildSubtitleStatusLine(subtitle.isFinal),
      ],
    );
  }

  Widget _buildBadgeRow(String badgeText, BilingualSubtitle? subtitle) {
    return Wrap(
      spacing: 8, // chỉnh khoảng cách ngang giữa các nhãn chế độ
      runSpacing: 6, // chỉnh khoảng cách dọc khi xuống dòng ở màn hình hẹp
      children: <Widget>[
        _buildLanguageBadge(badgeText),
        if (subtitle != null)
          _buildLanguageBadge(subtitle.engineMode.displayLabel),
      ],
    );
  }

  Widget _buildSubtitleStatusLine(bool isFinal) {
    final String statusText = isFinal
        ? 'Trạng thái: Đã chốt câu'
        : 'Trạng thái: Đang nhận dạng trực tiếp';
    return Padding(
      padding: const EdgeInsets.only(top: 10), // chỉnh khoảng cách trên dòng trạng thái câu phụ đề
      child: Text(statusText, style: AppTextStyles.cardLabel),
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

  Widget _buildLanguageBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10, // chỉnh vùng đệm ngang nhãn cặp ngôn ngữ
        vertical: 4, // chỉnh vùng đệm dọc nhãn cặp ngôn ngữ
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceHighlight,
        borderRadius: BorderRadius.circular(8), // chỉnh độ bo góc nhãn ngôn ngữ
      ),
      child: Text(label, style: AppTextStyles.cardLabel),
    );
  }
}
