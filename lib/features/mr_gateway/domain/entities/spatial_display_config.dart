import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';

/// Chế độ neo bảng phụ đề trong không gian thực tế hỗn hợp 3D.
enum SpatialAnchorMode {
  smoothLerp,
  worldLocked;

  /// Chuyển chế độ neo thành chuỗi định danh truyền qua gói tin WebSocket.
  String get wireValue =>
      this == SpatialAnchorMode.worldLocked ? 'world_locked' : 'smooth_lerp';

  /// Phân giải chuỗi định danh từ WebSocket về giá trị enum tương ứng.
  static SpatialAnchorMode fromWireValue(String value) {
    if (value == 'world_locked') {
      return SpatialAnchorMode.worldLocked;
    }
    if (value == 'smooth_lerp') {
      return SpatialAnchorMode.smoothLerp;
    }
    throw const FormatException('Chế độ neo không gian không hợp lệ');
  }
}

/// Thực thể cấu hình hiển thị không gian 3D gửi từ điện thoại sang kính.
class SpatialDisplayConfig extends Equatable {
  /// Chế độ bám mượt theo hướng nhìn hoặc ghim cố định trong phòng.
  final SpatialAnchorMode mode;

  /// Hệ số nội suy LERP điều khiển độ mượt bám theo góc quay đầu.
  final double lerpFactor;

  /// Khoảng cách đặt bảng phụ đề trước mắt người đeo tính bằng mét.
  final double distanceMeters;

  /// Yêu cầu đặt lại bảng phụ đề ngay trước hướng nhìn hiện tại.
  final bool recenter;

  /// Tỷ lệ phóng chữ hiển thị trên bảng phụ đề 3D.
  final double fontScale;

  /// Độ lệch theo trục dọc so với tầm mắt tính bằng mét.
  final double verticalOffsetMeters;

  /// Dấu thời gian tạo gói cấu hình tính theo mili-giây Unix.
  final int sentAtEpochMs;

  const SpatialDisplayConfig({
    this.mode = SpatialAnchorMode.smoothLerp,
    this.lerpFactor = AppConstants.defaultLerpFactor,
    this.distanceMeters = AppConstants.defaultSubtitleDistanceM,
    this.recenter = false,
    this.fontScale = AppConstants.defaultFontScale,
    this.verticalOffsetMeters = AppConstants.defaultVerticalOffsetM,
    required this.sentAtEpochMs,
  });

  /// Tạo bản sao cấu hình với các trường cần thay đổi.
  SpatialDisplayConfig copyWith({
    SpatialAnchorMode? mode,
    double? lerpFactor,
    double? distanceMeters,
    bool? recenter,
    double? fontScale,
    double? verticalOffsetMeters,
    int? sentAtEpochMs,
  }) {
    return SpatialDisplayConfig(
      mode: mode ?? this.mode,
      lerpFactor: lerpFactor ?? this.lerpFactor,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      recenter: recenter ?? this.recenter,
      fontScale: fontScale ?? this.fontScale,
      verticalOffsetMeters: verticalOffsetMeters ?? this.verticalOffsetMeters,
      sentAtEpochMs: sentAtEpochMs ?? this.sentAtEpochMs,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        mode,
        lerpFactor,
        distanceMeters,
        recenter,
        fontScale,
        verticalOffsetMeters,
        sentAtEpochMs,
      ];
}

