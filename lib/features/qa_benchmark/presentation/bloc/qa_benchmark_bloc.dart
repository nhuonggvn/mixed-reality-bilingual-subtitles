import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_report_summary.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/repositories/qa_benchmark_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/run_qa_benchmark_usecase.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_event.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_state.dart';

/// Khối quản lý trạng thái chạy đánh giá QA, đối chứng Cloud và xuất báo cáo.
class QaBenchmarkBloc extends Bloc<QaBenchmarkEvent, QaBenchmarkState> {
  static const Set<int> _validEnduranceMarks = <int>{0, 10, 20, 30};

  final RunQaBenchmarkUseCase _runQaBenchmarkUseCase;
  final MrGatewayRepository gatewayRepository;
  final HistoryRepository historyRepository;

  QaBenchmarkBloc({
    RunQaBenchmarkUseCase? runQaBenchmarkUseCase,
    QaBenchmarkRepository? benchmarkRepository,
    required this.gatewayRepository,
    required this.historyRepository,
  }) : assert(
         runQaBenchmarkUseCase != null || benchmarkRepository != null,
         'Phải cung cấp RunQaBenchmarkUseCase hoặc QaBenchmarkRepository',
       ),
       _runQaBenchmarkUseCase =
           runQaBenchmarkUseCase ?? RunQaBenchmarkUseCase(benchmarkRepository!),
       super(const QaBenchmarkState.initial()) {
    on<QaBenchmarkRunRequested>(_onRunRequested);
    on<QaBenchmarkIncludeCloudToggled>(_onIncludeCloudToggled);
    on<QaBenchmarkExportMarkdownRequested>(_onExportMarkdownRequested);
    on<QaBenchmarkEnduranceMarkToggled>(_onEnduranceMarkToggled);
  }

  /// Chạy đánh giá toàn bộ tập 12 câu chuẩn kèm số liệu Gateway và SQLite.
  Future<void> _onRunRequested(
    QaBenchmarkRunRequested event,
    Emitter<QaBenchmarkState> emit,
  ) async {
    if (state.isRunning) {
      return;
    }
    emit(state.copyWith(isRunning: true, clearError: true, clearExportedMarkdown: true));
    try {
      final int? gatewayMs = gatewayRepository.currentStatus.oneWayLatencyMs;
      final List<SubtitleHistoryRecord> history = await _loadHistorySafely();
      final BenchmarkReportSummary summary = await _runQaBenchmarkUseCase(
        includeCloud: state.includeCloud,
        measuredGatewayOneWayMs: gatewayMs,
        historyRecords: history,
      );
      if (isClosed || emit.isDone) {
        return;
      }
      _emitRunSuccess(summary, emit);
    } catch (error) {
      if (isClosed || emit.isDone) {
        return;
      }
      emit(state.copyWith(
        isRunning: false,
        errorMessage: 'Lỗi khi chạy đánh giá QA: $error',
        errorNonce: state.errorNonce + 1,
      ));
    }
  }

  /// Phát trạng thái hoàn tất benchmark kèm cảnh báo nếu toàn bộ mẫu Cloud thất bại.
  void _emitRunSuccess(
    BenchmarkReportSummary summary,
    Emitter<QaBenchmarkState> emit,
  ) {
    if (summary.hasCloudEvaluated && !summary.hasCloudSuccess) {
      emit(state.copyWith(
        isRunning: false,
        summary: summary,
        errorMessage:
            'Đối chứng Cloud thất bại (0/${summary.cloudMetrics.length} mẫu). Vui lòng kiểm tra Internet.',
        errorNonce: state.errorNonce + 1,
      ));
      return;
    }
    emit(state.copyWith(isRunning: false, summary: summary, clearError: true));
  }

  /// Đọc danh sách lịch sử SQLite an toàn, trả về rỗng nếu có lỗi truy vấn.
  Future<List<SubtitleHistoryRecord>> _loadHistorySafely() async {
    try {
      return await historyRepository.getRecords();
    } on Object {
      return const <SubtitleHistoryRecord>[];
    }
  }

  /// Đổi trạng thái bật hoặc tắt đối chứng Cloud REST API.
  void _onIncludeCloudToggled(
    QaBenchmarkIncludeCloudToggled event,
    Emitter<QaBenchmarkState> emit,
  ) {
    if (state.isRunning) {
      return;
    }
    emit(state.copyWith(includeCloud: !state.includeCloud, clearError: true));
  }

  /// Xuất báo cáo kết quả đánh giá hiện tại sang chuỗi Markdown Tiếng Việt.
  void _onExportMarkdownRequested(
    QaBenchmarkExportMarkdownRequested event,
    Emitter<QaBenchmarkState> emit,
  ) {
    final BenchmarkReportSummary? currentSummary = state.summary;
    if (currentSummary == null) {
      return;
    }
    try {
      final String markdown = _runQaBenchmarkUseCase.exportMarkdownReport(
        currentSummary,
      );
      emit(state.copyWith(
        exportedMarkdown: markdown,
        exportNonce: state.exportNonce + 1,
        clearError: true,
      ));
    } catch (error) {
      emit(state.copyWith(
        errorMessage: 'Lỗi xuất báo cáo Markdown: $error',
        errorNonce: state.errorNonce + 1,
      ));
    }
  }

  /// Đánh dấu hoặc bỏ đánh dấu một mốc kiểm thử độ bền theo phút.
  void _onEnduranceMarkToggled(
    QaBenchmarkEnduranceMarkToggled event,
    Emitter<QaBenchmarkState> emit,
  ) {
    if (!_validEnduranceMarks.contains(event.minuteMark)) {
      return;
    }
    final Set<int> updatedMarks = Set<int>.from(state.completedEnduranceMarks);
    if (!updatedMarks.add(event.minuteMark)) {
      updatedMarks.remove(event.minuteMark);
    }
    emit(state.copyWith(completedEnduranceMarks: updatedMarks));
  }
}