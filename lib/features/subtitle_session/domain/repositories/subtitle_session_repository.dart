import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/speech_chunk.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/subtitle_session_status.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/translation_engine_mode.dart';

/// Giao diện trừu tượng quản lý phiên thu âm và dịch phụ đề song ngữ.
abstract class SubtitleSessionRepository {
  /// Theo dõi luồng thay đổi trạng thái của phiên phụ đề.
  Stream<SubtitleSessionStatus> watchStatus();

  /// Theo dõi luồng văn bản nhận dạng giọng nói phát ra liên tục.
  Stream<SpeechChunk> watchSpeechChunks();

  /// Lấy trạng thái hiện tại của phiên phụ đề.
  SubtitleSessionStatus get currentStatus;

  /// Kiểm tra và tải các gói ngôn ngữ cần thiết cho dịch ngoại tuyến.
  Future<bool> prepareOfflineModels();

  /// Bắt đầu phiên thu âm và nhận dạng giọng nói theo hướng dịch đã chọn.
  Future<void> startListening({required LanguageDirection direction});

  /// Dừng phiên thu âm hiện tại.
  Future<void> stopListening();

  /// Thực hiện dịch văn bản nguồn sang ngôn ngữ đích và trả về độ trễ xử lý.
  Future<(String translatedText, int latencyMs)> translateText({
    required String sourceText,
    required LanguageDirection direction,
    TranslationEngineMode engineMode = TranslationEngineMode.offlineMlKit,
  });

  /// Giải phóng toàn bộ tài nguyên thu âm và bộ dịch.
  Future<void> dispose();
}

