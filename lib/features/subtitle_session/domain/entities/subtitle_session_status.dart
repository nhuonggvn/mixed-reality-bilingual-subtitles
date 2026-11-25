import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Các giai đoạn hoạt động của phiên thu âm và dịch phụ đề.
enum SessionPhase { idle, preparingModels, listening, reconnecting, error }

/// Trạng thái tổng hợp của phiên nhận dạng giọng nói và dịch song ngữ.
class SubtitleSessionStatus extends Equatable {
  /// Giai đoạn vận hành hiện tại của phiên.
  final SessionPhase phase;

  /// Cờ báo hiệu các gói mô hình dịch ngoại tuyến đã sẵn sàng.
  final bool areModelsReady;

  /// Hướng dịch đang được chọn cho phiên.
  final LanguageDirection direction;

  /// Chế độ bộ dịch đang kích hoạt cho phiên.
  final TranslationEngineMode engineMode;

  /// Số lần hệ thống đã tự động nối lại phiên thu âm.
  final int reconnectCount;

  /// Tổng số câu hoàn chỉnh đã nhận dạng trong phiên.
  final int completedSentences;

  /// Độ trễ lần dịch gần nhất tính bằng mili-giây.
  final int? lastTranslationLatencyMs;

  /// Thông báo trạng thái vận hành bằng Tiếng Việt.
  final String? statusMessage;

  /// Thông báo lỗi chi tiết khi phiên gặp sự cố.
  final String? errorMessage;

  const SubtitleSessionStatus({
    required this.phase,
    required this.areModelsReady,
    required this.direction,
    this.engineMode = TranslationEngineMode.offlineMlKit,
    required this.reconnectCount,
    required this.completedSentences,
    this.lastTranslationLatencyMs,
    this.statusMessage,
    this.errorMessage,
  });

  /// Khởi tạo trạng thái mặc định ban đầu của phiên phụ đề.
  const SubtitleSessionStatus.initial()
    : phase = SessionPhase.idle,
      areModelsReady = false,
      direction = LanguageDirection.enToVi,
      engineMode = TranslationEngineMode.offlineMlKit,
      reconnectCount = 0,
      completedSentences = 0,
      lastTranslationLatencyMs = null,
      statusMessage = null,
      errorMessage = null;

  /// Tạo bản sao trạng thái mới với các trường cần cập nhật.
  SubtitleSessionStatus copyWith({
    SessionPhase? phase,
    bool? areModelsReady,
    LanguageDirection? direction,
    TranslationEngineMode? engineMode,
    int? reconnectCount,
    int? completedSentences,
    int? lastTranslationLatencyMs,
    String? statusMessage,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool clearStatusMessage = false,
  }) {
    return SubtitleSessionStatus(
      phase: phase ?? this.phase,
      areModelsReady: areModelsReady ?? this.areModelsReady,
      direction: direction ?? this.direction,
      engineMode: engineMode ?? this.engineMode,
      reconnectCount: reconnectCount ?? this.reconnectCount,
      completedSentences: completedSentences ?? this.completedSentences,
      lastTranslationLatencyMs:
          lastTranslationLatencyMs ?? this.lastTranslationLatencyMs,
      statusMessage: clearStatusMessage
          ? null
          : (statusMessage ?? this.statusMessage),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    phase,
    areModelsReady,
    direction,
    engineMode,
    reconnectCount,
    completedSentences,
    lastTranslationLatencyMs,
    statusMessage,
    errorMessage,
  ];
}

