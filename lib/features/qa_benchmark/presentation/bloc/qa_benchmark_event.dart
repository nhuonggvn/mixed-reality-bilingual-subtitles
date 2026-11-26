import 'package:equatable/equatable.dart';

/// Lớp cơ sở cho các sự kiện kiểm thử định lượng QA toàn hệ thống.
abstract class QaBenchmarkEvent extends Equatable {
  const QaBenchmarkEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Sự kiện yêu cầu chạy đánh giá bộ 12 câu mẫu chuẩn song ngữ.
class QaBenchmarkRunRequested extends QaBenchmarkEvent {
  const QaBenchmarkRunRequested();
}

/// Sự kiện bật hoặc tắt chế độ chạy đối chứng với Cloud REST API.
class QaBenchmarkIncludeCloudToggled extends QaBenchmarkEvent {
  const QaBenchmarkIncludeCloudToggled();
}

/// Sự kiện yêu cầu xuất báo cáo kết quả đánh giá sang định dạng Markdown.
class QaBenchmarkExportMarkdownRequested extends QaBenchmarkEvent {
  const QaBenchmarkExportMarkdownRequested();
}

/// Sự kiện đánh dấu hoàn thành hoặc bỏ đánh dấu một mốc kiểm thử độ bền 30 phút.
class QaBenchmarkEnduranceMarkToggled extends QaBenchmarkEvent {
  /// Mốc thời gian kiểm thử tính bằng phút (0, 10, 20 hoặc 30).
  final int minuteMark;

  const QaBenchmarkEnduranceMarkToggled(this.minuteMark);

  @override
  List<Object?> get props => <Object?>[minuteMark];
}