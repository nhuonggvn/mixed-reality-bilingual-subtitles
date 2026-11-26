import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/widgets/custom_app_bar.dart';
import 'package:mr_bilingual_subtitle/features/history/data/repositories/history_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/history/domain/repositories/history_repository.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_bloc.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/bloc/history_event.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/pages/history_screen.dart';
import 'package:mr_bilingual_subtitle/features/history/presentation/widgets/history_summary_card.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/repositories/mr_gateway_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/widgets/gateway_control_card.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/data/repositories/qa_benchmark_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/repositories/qa_benchmark_repository.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/usecases/run_qa_benchmark_usecase.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/bloc/qa_benchmark_bloc.dart';
import 'package:mr_bilingual_subtitle/features/qa_benchmark/presentation/pages/qa_benchmark_screen.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/data/repositories/subtitle_session_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/repositories/subtitle_session_repository.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/bloc/subtitle_session_bloc.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/bilingual_preview_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/device_status_row.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/live_session_control_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/roadmap_phase_card.dart';

/// Màn hình điều khiển trung tâm hiển thị trạng thái kết nối và phụ đề song ngữ.
class HomeScreen extends StatelessWidget {
  /// Kho lưu trữ trạm phát tùy chọn phục vụ tiêm phụ thuộc khi kiểm thử giao diện.
  final MrGatewayRepository? gatewayRepository;

  /// Kho lưu trữ phiên phụ đề tùy chọn phục vụ tiêm phụ thuộc khi kiểm thử.
  final SubtitleSessionRepository? subtitleSessionRepository;

  /// Kho lưu trữ lịch sử tùy chọn phục vụ tiêm phụ thuộc khi kiểm thử.
  final HistoryRepository? historyRepository;

  /// Kho lưu trữ thực nghiệm QA tùy chọn phục vụ tiêm phụ thuộc khi kiểm thử.
  final QaBenchmarkRepository? qaBenchmarkRepository;

  const HomeScreen({
    super.key,
    this.gatewayRepository,
    this.subtitleSessionRepository,
    this.historyRepository,
    this.qaBenchmarkRepository,
  });

  @override
  Widget build(BuildContext context) {
    final Widget scaffold = Scaffold(
      appBar: _buildAppBar(),
      body: _buildScrollBody(),
    );
    final bool hasAllBlocs = _hasBloc<GatewayBloc>(context) &&
        _hasBloc<SubtitleSessionBloc>(context) &&
        _hasBloc<HistoryBloc>(context) &&
        _hasBloc<QaBenchmarkBloc>(context);
    if (hasAllBlocs) {
      return scaffold;
    }
    return _HomeScreenFallbackScope(
      gatewayRepository: gatewayRepository,
      subtitleSessionRepository: subtitleSessionRepository,
      historyRepository: historyRepository,
      qaBenchmarkRepository: qaBenchmarkRepository,
      child: scaffold,
    );
  }

  CustomAppBar _buildAppBar() {
    return CustomAppBar(
      title: AppConstants.appName,
      subtitle: 'Trung tâm điều khiển và đồng bộ kính',
      actions: <Widget>[
        Builder(
          builder: (BuildContext innerContext) => IconButton(
            tooltip: 'Thực nghiệm QA',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => _openQaBenchmarkScreen(innerContext),
          ),
        ),
        Builder(
          builder: (BuildContext innerContext) => IconButton(
            tooltip: 'Lịch sử hội thoại',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => _openHistoryScreen(innerContext),
          ),
        ),
      ],
    );
  }

  /// Kiểm tra cây widget phía trên đã cung cấp sẵn BLoC kiểu T hay chưa.
  bool _hasBloc<T extends StateStreamableSource<Object?>>(BuildContext context) {
    try {
      BlocProvider.of<T>(context, listen: false);
      return true;
    } on Object {
      return false;
    }
  }

  Widget _buildScrollBody() {
    return const SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: 16, // chỉnh khoảng cách lề ngang màn hình chính
          vertical: 16, // chỉnh khoảng cách lề dọc màn hình chính
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DeviceStatusRow(),
            SizedBox(height: 14), // chỉnh khoảng cách giữa hàng thiết bị và thẻ điều khiển trạm phát
            GatewayControlCard(),
            SizedBox(height: 14), // chỉnh khoảng cách giữa thẻ trạm phát và thẻ điều khiển phiên dịch
            LiveSessionControlCard(),
            SizedBox(height: 14), // chỉnh khoảng cách giữa thẻ phiên dịch và khung xem trước
            BilingualPreviewCard(),
            SizedBox(height: 14), // chỉnh khoảng cách giữa khung xem trước và thẻ tóm tắt lịch sử
            HistorySummaryCard(),
            SizedBox(height: 14), // chỉnh khoảng cách giữa thẻ lịch sử và thẻ lộ trình
            RoadmapPhaseCard(),
          ],
        ),
      ),
    );
  }

  void _openQaBenchmarkScreen(BuildContext context) {
    final QaBenchmarkBloc qaBloc = context.read<QaBenchmarkBloc>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<QaBenchmarkBloc>.value(
          value: qaBloc,
          child: const QaBenchmarkScreen(),
        ),
      ),
    );
  }

  void _openHistoryScreen(BuildContext context) {
    final HistoryBloc historyBloc = context.read<HistoryBloc>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<HistoryBloc>.value(
          value: historyBloc,
          child: const HistoryScreen(),
        ),
      ),
    );
  }
}

/// Phạm vi dự phòng khởi tạo đúng một lần các kho lưu trữ và BLoC khi test HomeScreen độc lập.
class _HomeScreenFallbackScope extends StatefulWidget {
  final MrGatewayRepository? gatewayRepository;
  final SubtitleSessionRepository? subtitleSessionRepository;
  final HistoryRepository? historyRepository;
  final QaBenchmarkRepository? qaBenchmarkRepository;
  final Widget child;

  const _HomeScreenFallbackScope({
    required this.gatewayRepository,
    required this.subtitleSessionRepository,
    required this.historyRepository,
    required this.qaBenchmarkRepository,
    required this.child,
  });

  @override
  State<_HomeScreenFallbackScope> createState() =>
      _HomeScreenFallbackScopeState();
}

class _HomeScreenFallbackScopeState extends State<_HomeScreenFallbackScope> {
  MrGatewayRepository? _ownedGatewayRepo;
  SubtitleSessionRepository? _ownedSessionRepo;
  HistoryRepository? _ownedHistoryRepo;
  SubtitleSessionRepository? _ownedBenchmarkSessionRepo;

  late final MrGatewayRepository _gatewayRepo;
  late final SubtitleSessionRepository _sessionRepo;
  late final HistoryRepository _historyRepo;
  late final QaBenchmarkRepository _qaRepo;

  @override
  void initState() {
    super.initState();
    _initRepositories();
  }

  void _initRepositories() {
    _ownedGatewayRepo = widget.gatewayRepository == null
        ? MrGatewayRepositoryImpl.createDefault()
        : null;
    _ownedSessionRepo = widget.subtitleSessionRepository == null
        ? SubtitleSessionRepositoryImpl.createDefault()
        : null;
    _ownedHistoryRepo = widget.historyRepository == null
        ? HistoryRepositoryImpl.createDefault()
        : null;
    _ownedBenchmarkSessionRepo = widget.qaBenchmarkRepository == null
        ? SubtitleSessionRepositoryImpl.createDefault()
        : null;
    _gatewayRepo = widget.gatewayRepository ?? _ownedGatewayRepo!;
    _sessionRepo = widget.subtitleSessionRepository ?? _ownedSessionRepo!;
    _historyRepo = widget.historyRepository ?? _ownedHistoryRepo!;
    _qaRepo = widget.qaBenchmarkRepository ??
        QaBenchmarkRepositoryImpl(
          subtitleSessionRepository: _ownedBenchmarkSessionRepo!,
        );
  }

  @override
  void dispose() {
    _disposeOwnedRepositories();
    super.dispose();
  }

  void _disposeOwnedRepositories() {
    if (_ownedGatewayRepo != null) {
      unawaited(_ownedGatewayRepo!.dispose());
    }
    if (_ownedSessionRepo != null) {
      unawaited(_ownedSessionRepo!.dispose());
    }
    if (_ownedHistoryRepo != null) {
      unawaited(_ownedHistoryRepo!.dispose());
    }
    if (_ownedBenchmarkSessionRepo != null) {
      unawaited(_ownedBenchmarkSessionRepo!.dispose());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<GatewayBloc>(
          create: (_) => GatewayBloc(repository: _gatewayRepo),
        ),
        BlocProvider<SubtitleSessionBloc>(
          create: (_) => SubtitleSessionBloc(
            sessionRepository: _sessionRepo,
            gatewayRepository: _gatewayRepo,
            historyRepository: _historyRepo,
          ),
        ),
        BlocProvider<HistoryBloc>(
          create: (_) => HistoryBloc(repository: _historyRepo)
            ..add(const HistoryLoadRequested()),
        ),
        BlocProvider<QaBenchmarkBloc>(
          create: (_) => QaBenchmarkBloc(
            runQaBenchmarkUseCase: RunQaBenchmarkUseCase(_qaRepo),
            gatewayRepository: _gatewayRepo,
            historyRepository: _historyRepo,
          ),
        ),
      ],
      child: widget.child,
    );
  }
}
