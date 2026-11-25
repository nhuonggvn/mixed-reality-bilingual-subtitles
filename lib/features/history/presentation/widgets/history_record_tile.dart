import 'package:flutter/material.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_colors.dart';
import 'package:mr_bilingual_subtitle/core/theme/app_text_styles.dart';
import 'package:mr_bilingual_subtitle/core/widgets/base_info_card.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Thẻ hiển thị chi tiết một bản ghi lịch sử phụ đề song ngữ đã lưu.
class HistoryRecordTile extends StatelessWidget {
  /// Dữ liệu bản ghi lịch sử cần hiển thị.
  final SubtitleHistoryRecord record;

  /// Hàm xử lý khi người dùng bấm nút xóa bản ghi.
  final VoidCallback? onDelete;

  const HistoryRecordTile({
    super.key,
    required this.record,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return BaseInfoCard(
      padding: const EdgeInsets.all(14), // chỉnh vùng đệm bên trong thẻ bản ghi lịch sử
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildTopRow(),
          const SizedBox(height: 8), // chỉnh khoảng cách giữa hàng nhãn và câu gốc
          Text(record.sourceText, style: AppTextStyles.subtitleOriginal),
          const SizedBox(height: 6), // chỉnh khoảng cách giữa câu gốc và bản dịch
          Text(record.translatedText, style: AppTextStyles.subtitleTranslated),
        ],
      ),
    );
  }

  Widget _buildTopRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: _buildMetadataWrap()),
        IconButton(
          onPressed: onDelete,
          tooltip: 'Xóa bản ghi',
          icon: const Icon(Icons.delete_outline, color: AppColors.error),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  Widget _buildMetadataWrap() {
    final bool isOffline =
        record.engineMode == TranslationEngineMode.offlineMlKit;
    final Color modeColor = isOffline ? AppColors.secondary : AppColors.primary;
    return Wrap(
      spacing: 8, // chỉnh khoảng cách ngang giữa các nhãn thông tin bản ghi
      runSpacing: 6, // chỉnh khoảng cách dọc khi nhãn xuống dòng ở màn hình hẹp
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        _buildBadge(record.engineMode.shortBadge, modeColor),
        _buildBadge(record.direction.displayLabel, AppColors.textSecondary),
        _buildBadge('${record.translationLatencyMs} ms', AppColors.warning),
        Text(
          _formatTimestamp(record.createdAtMs),
          style: AppTextStyles.cardLabel,
        ),
      ],
    );
  }

  Widget _buildBadge(String label, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8, // chỉnh vùng đệm ngang nhãn thông tin bản ghi
        vertical: 3, // chỉnh vùng đệm dọc nhãn thông tin bản ghi
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8), // chỉnh độ bo góc nhãn thông tin
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: AppTextStyles.cardLabel.copyWith(color: textColor),
      ),
    );
  }

  String _formatTimestamp(int epochMs) {
    final DateTime time = DateTime.fromMillisecondsSinceEpoch(epochMs);
    final String hour = _twoDigits(time.hour);
    final String minute = _twoDigits(time.minute);
    final String second = _twoDigits(time.second);
    final String day = _twoDigits(time.day);
    final String month = _twoDigits(time.month);
    return '$hour:$minute:$second $day/$month';
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
