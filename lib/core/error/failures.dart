import 'package:equatable/equatable.dart';

/// Lớp cơ sở đại diện cho các lỗi nghiệp vụ ở tầng Domain và Data.
abstract class Failure extends Equatable {
  /// Thông báo mô tả nguyên nhân lỗi bằng Tiếng Việt để hiển thị cho người dùng.
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => <Object?>[message];
}

/// Lỗi phát sinh khi khởi tạo hoặc truyền tin qua trạm phát HTTPS/WebSocket.
class ServerGatewayFailure extends Failure {
  const ServerGatewayFailure(super.message);
}

/// Lỗi phát sinh trong quá trình thu âm và nhận dạng giọng nói.
class SpeechRecognitionFailure extends Failure {
  const SpeechRecognitionFailure(super.message);
}

/// Lỗi phát sinh trong quá trình dịch thuật văn bản song ngữ.
class TranslationFailure extends Failure {
  const TranslationFailure(super.message);
}

/// Lỗi phát sinh khi đọc hoặc ghi lịch sử hội thoại xuống cơ sở dữ liệu cục bộ.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}
