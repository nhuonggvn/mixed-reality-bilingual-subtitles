import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mr_bilingual_subtitle/core/constants/app_constants.dart';
import 'package:mr_bilingual_subtitle/core/widgets/custom_app_bar.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/data/repositories/mr_gateway_repository_impl.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/domain/repositories/mr_gateway_repository.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/bloc/gateway_bloc.dart';
import 'package:mr_bilingual_subtitle/features/mr_gateway/presentation/widgets/gateway_control_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/bilingual_preview_card.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/device_status_row.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/presentation/widgets/roadmap_phase_card.dart';

/// Màn hình điều khiển trung tâm hiển thị trạng thái kết nối và phụ đề song ngữ.
class HomeScreen extends StatelessWidget {
  /// Kho lưu trữ trạm phát tùy chọn phục vụ tiêm phụ thuộc khi kiểm thử giao diện.
  final MrGatewayRepository? gatewayRepository;

  const HomeScreen({super.key, this.gatewayRepository});

  @override
  Widget build(BuildContext context) {
    final Widget scaffold = Scaffold(
      appBar: CustomAppBar(
        title: AppConstants.appName,
        subtitle: 'Trung tâm điều khiển và đồng bộ kính',
        actions: <Widget>[
          IconButton(
            tooltip: 'Thông tin kiến trúc',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showPhaseNotice(context),
          ),
        ],
      ),
      body: _buildScrollBody(),
    );
    if (_hasGatewayBloc(context)) {
      return scaffold;
    }
    return BlocProvider<GatewayBloc>(
      create: (_) => GatewayBloc(
        repository: gatewayRepository ?? MrGatewayRepositoryImpl.createDefault(),
      ),
      child: scaffold,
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
            SizedBox(height: 14), // chỉnh khoảng cách giữa thẻ trạm phát và khung xem trước
            BilingualPreviewCard(),
            SizedBox(height: 14), // chỉnh khoảng cách giữa khung xem trước và thẻ lộ trình
            RoadmapPhaseCard(),
          ],
        ),
      ),
    );
  }

  void _showPhaseNotice(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kiến trúc Giai đoạn 1: Trạm phát HTTPS / WSS kết hợp WebXR.'),
      ),
    );
  }
}
