import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/error/failures.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/entities/subtitle_history_record.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/usecases/clear_history_records_usecase.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/usecases/delete_history_record_usecase.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/usecases/export_history_records_usecase.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/usecases/get_history_records_usecase.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_event.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_state.dart';

/// Khối quản lý trạng thái lịch sử hội thoại và số liệu đối chứng độ trễ.
class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  final HistoryRepository _repository;
  final GetHistoryRecordsUseCase _getRecordsUseCase;
  final DeleteHistoryRecordUseCase _deleteRecordUseCase;
  final ClearHistoryRecordsUseCase _clearAllUseCase;
  final ExportHistoryRecordsUseCase _exportRecordsUseCase;
  StreamSubscription<List<SubtitleHistoryRecord>>? _recordsSubscription;

  HistoryBloc({
    required HistoryRepository repository,
    GetHistoryRecordsUseCase? getRecordsUseCase,
    DeleteHistoryRecordUseCase? deleteRecordUseCase,
    ClearHistoryRecordsUseCase? clearAllUseCase,
    ExportHistoryRecordsUseCase? exportRecordsUseCase,
  }) : _repository = repository,
       _getRecordsUseCase =
           getRecordsUseCase ?? GetHistoryRecordsUseCase(repository),
       _deleteRecordUseCase =
           deleteRecordUseCase ?? DeleteHistoryRecordUseCase(repository),
       _clearAllUseCase =
           clearAllUseCase ?? ClearHistoryRecordsUseCase(repository),
       _exportRecordsUseCase =
           exportRecordsUseCase ?? ExportHistoryRecordsUseCase(repository),
       super(const HistoryState.initial()) {
    _registerEventHandlers();
    _subscribeRecordsStream();
  }

  /// Đăng ký toàn bộ hàm xử lý cho các sự kiện quản lý lịch sử.
  void _registerEventHandlers() {
    on<HistoryLoadRequested>(_onLoadRequested);
    on<HistorySearchQueryChanged>(_onSearchQueryChanged);
    on<HistoryRecordDeleteRequested>(_onDeleteRequested);
    on<HistoryClearAllRequested>(_onClearAllRequested);
    on<HistoryExportRequested>(_onExportRequested);
    on<HistoryRecordsStreamUpdated>(_onStreamUpdated);
  }

  /// Lắng nghe luồng thay đổi danh sách bản ghi từ kho lưu trữ SQLite.
  void _subscribeRecordsStream() {
    _recordsSubscription = _repository.watchRecords().listen(
      (List<SubtitleHistoryRecord> records) =>
          add(HistoryRecordsStreamUpdated(records)),
    );
  }

  /// Tải danh sách bản ghi theo từ khóa tìm kiếm được yêu cầu.
  Future<void> _onLoadRequested(
    HistoryLoadRequested event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(
      status: HistoryViewStatus.loading,
      searchQuery: event.query,
      clearError: true,
    ));
    await _loadRecordsWithQuery(emit, event.query);
  }

  /// Tải lại danh sách khi người dùng thay đổi từ khóa tìm kiếm.
  Future<void> _onSearchQueryChanged(
    HistorySearchQueryChanged event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(searchQuery: event.query, clearError: true));
    await _loadRecordsWithQuery(emit, event.query);
  }

  /// Xóa một bản ghi lịch sử cụ thể và tải lại danh sách theo bộ lọc hiện hành.
  Future<void> _onDeleteRequested(
    HistoryRecordDeleteRequested event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      await _deleteRecordUseCase(event.id);
      final List<SubtitleHistoryRecord> refreshed = await _getRecordsUseCase(
        query: state.searchQuery,
      );
      emit(state.copyWith(
        status: HistoryViewStatus.loaded,
        records: refreshed,
        feedbackMessage: 'Đã xóa bản ghi lịch sử',
        clearError: true,
      ));
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi xóa bản ghi lịch sử: $error');
    }
  }

  /// Xóa toàn bộ các bản ghi lịch sử đang lưu trong cơ sở dữ liệu.
  Future<void> _onClearAllRequested(
    HistoryClearAllRequested event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      await _clearAllUseCase();
      emit(state.copyWith(
        status: HistoryViewStatus.loaded,
        records: const <SubtitleHistoryRecord>[],
        feedbackMessage: 'Đã xóa toàn bộ lịch sử hội thoại',
        clearError: true,
      ));
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi xóa toàn bộ lịch sử: $error');
    }
  }

  /// Tạo báo cáo đối chứng độ trễ và danh sách câu dịch theo bộ lọc hiện tại.
  Future<void> _onExportRequested(
    HistoryExportRequested event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      final String report = await _exportRecordsUseCase(
        query: state.searchQuery,
      );
      emit(state.copyWith(
        exportedReport: report,
        feedbackMessage: 'Đã tạo báo cáo sẵn sàng sao chép',
        clearError: true,
      ));
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi xuất báo cáo lịch sử: $error');
    }
  }

  /// Đồng bộ dữ liệu mới từ luồng hoặc lọc lại nếu đang có từ khóa tìm kiếm.
  Future<void> _onStreamUpdated(
    HistoryRecordsStreamUpdated event,
    Emitter<HistoryState> emit,
  ) async {
    if (state.searchQuery.trim().isNotEmpty) {
      await _loadRecordsWithQuery(emit, state.searchQuery);
      return;
    }
    emit(state.copyWith(
      status: HistoryViewStatus.loaded,
      records: event.records,
      clearError: true,
    ));
  }

  /// Truy vấn kho lưu trữ theo từ khóa và phát kết quả lên giao diện.
  Future<void> _loadRecordsWithQuery(
    Emitter<HistoryState> emit,
    String query,
  ) async {
    try {
      final List<SubtitleHistoryRecord> records = await _getRecordsUseCase(
        query: query,
      );
      emit(state.copyWith(
        status: HistoryViewStatus.loaded,
        records: records,
        searchQuery: query,
        clearError: true,
      ));
    } on Failure catch (failure) {
      _emitFailure(emit, failure.message);
    } catch (error) {
      _emitFailure(emit, 'Lỗi tải lịch sử hội thoại: $error');
    }
  }

  void _emitFailure(Emitter<HistoryState> emit, String message) {
    emit(state.copyWith(
      status: HistoryViewStatus.failure,
      errorMessage: message,
      feedbackMessage: message,
    ));
  }

  @override
  Future<void> close() async {
    await _recordsSubscription?.cancel();
    await _repository.dispose();
    return super.close();
  }
}
