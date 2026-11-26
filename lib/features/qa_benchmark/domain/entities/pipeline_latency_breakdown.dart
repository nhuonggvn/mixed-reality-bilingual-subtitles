import 'package:equatable/equatable.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Thực thể phân rã độ trễ 5 chặng trong pipeline phụ đề song ngữ thời gian thực.
class PipelineLatencyBreakdown extends Equatable {
  /// Thời gian thu âm và nhận dạng giọng nói STT tính bằng mili-giây.
  final int sttCaptureMs;

  /// Thời gian gom nhịp cửa sổ điều tiết Throttle tính bằng mili-giây.
  final int throttleWindowMs;

  /// Thời gian suy luận dịch thuật trung bình tính bằng mili-giây.
  final int translationInferenceMs;

  /// Độ trễ truyền mạng một chiều qua MR Gateway tính bằng mili-giây.
  final int networkOneWayMs;

  /// Thời gian kết xuất khung hình phụ đề trên WebXR tính bằng mili-giây.
  final int webxrRenderMs;

  /// Chế độ bộ dịch tương ứng với bảng phân rã này.
  final TranslationEngineMode engineMode;

  const PipelineLatencyBreakdown({
    required this.sttCaptureMs,
    required this.throttleWindowMs,
    required this.translationInferenceMs,
    required this.networkOneWayMs,
    required this.webxrRenderMs,
    required this.engineMode,
  });

  /// Tổng độ trễ đầu cuối qua cả 5 chặng tính bằng mili-giây.
  int get totalEndToEndMs =>
      sttCaptureMs +
      throttleWindowMs +
      translationInferenceMs +
      networkOneWayMs +
      webxrRenderMs;

  /// Kiểm tra tổng độ trễ có nằm trong ngân sách 500 ms hay không.
  bool get isWithinBudget => totalEndToEndMs <= 500;

  @override
  List<Object?> get props => <Object?>[
    sttCaptureMs,
    throttleWindowMs,
    translationInferenceMs,
    networkOneWayMs,
    webxrRenderMs,
    engineMode,
  ];
}