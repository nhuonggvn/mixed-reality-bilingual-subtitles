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

  const HomeScreen({
    super.key,
    this.gatewayRepository,
    this.subtitleSessionRepository,
    this.historyRepository,
  });

  @override
  Widget build(BuildContext context) {
    final Widget scaffold = Scaffold(
      appBar: _buildAppBar(),
      body: _buildScrollBody(),
    );
    final bool hasAllBlocs = _hasGatewayBloc(context) &&
        _hasSubtitleSessionBloc(context) &&
        _hasHistoryBloc(context);
    if (hasAllBlocs) {
      return scaffold;
    }
    return _wrapWithBlocProviders(scaffold);
  }

  CustomAppBar _buildAppBar() {
    return CustomAppBar(
      title: AppConstants.appName,
      subtitle: 'Trung tâm điều khiển và đồng bộ kính',
      actions: <Widget>[
        Builder(
          builder: (BuildContext innerContext) => IconButton(
            tooltip: 'Lịch sử hội thoại',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => _openHistoryScreen(innerContext),
          ),
        ),
        Builder(
          builder: (BuildContext innerContext) => IconButton(
            tooltip: 'Thông tin kiến trúc',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showPhaseNotice(innerContext),
          ),
        ),
      ],
    );
  }

  Widget _wrapWithBlocProviders(Widget child) {
    final MrGatewayRepository sharedGatewayRepo =
        gatewayRepository ?? MrGatewayRepositoryImpl.createDefault();
    final SubtitleSessionRepository sessionRepo =
        subtitleSessionRepository ??
        SubtitleSessionRepositoryImpl.createDefault();
    final HistoryRepository sharedHistoryRepo =
        historyRepository ?? HistoryRepositoryImpl.createDefault();
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<GatewayBloc>(
          create: (_) => GatewayBloc(repository: sharedGatewayRepo),
        ),
        BlocProvider<SubtitleSessionBloc>(
          create: (_) => SubtitleSessionBloc(
            sessionRepository: sessionRepo,
            gatewayRepository: sharedGatewayRepo,
            historyRepository: sharedHistoryRepo,
          ),
        ),
        BlocProvider<HistoryBloc>(
          create: (_) => HistoryBloc(repository: sharedHistoryRepo)
            ..add(const HistoryLoadRequested()),
        ),
      ],
      child: child,
    );
  }

  /// Kiểm tra cây widget phía trên đã cung cấp sẵn GatewayBloc hay chưa.
  bool _hasGatewayBloc(BuildContext context) {
    try {
      BlocProvider.of<GatewayBloc>(context, listen: false);
      return true;
    } on Object {
      return false;
    }
  }

  /// Kiểm tra cây widget phía trên đã cung cấp sẵn SubtitleSessionBloc hay chưa.
  bool _hasSubtitleSessionBloc(BuildContext context) {
    try {
      BlocProvider.of<SubtitleSessionBloc>(context, listen: false);
      return true;
    } on Object {
      return false;
    }
  }

  /// Kiểm tra cây widget phía trên đã cung cấp sẵn HistoryBloc hay chưa.
  bool _hasHistoryBloc(BuildContext context) {
    try {
      BlocProvider.of<HistoryBloc>(context, listen: false);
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

  void _showPhaseNotice(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Kiến trúc Clean Architecture kết hợp WebXR, SQLite và đối chứng Cloud.',
        ),
      ),
    );
  }
}
