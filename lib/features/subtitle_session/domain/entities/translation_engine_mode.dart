/// Chế độ bộ dịch được sử dụng trong phiên phụ đề song ngữ.
enum TranslationEngineMode {
  offlineMlKit,
  cloudRestApi;

  /// Nhãn hiển thị đầy đủ trên giao diện cấu hình bộ dịch.
  String get displayLabel {
    switch (this) {
      case TranslationEngineMode.offlineMlKit:
        return 'Offline ML Kit';
      case TranslationEngineMode.cloudRestApi:
        return 'Cloud REST API';
    }
  }

  /// Nhãn rút gọn hiển thị trên thẻ trạng thái hoặc thẻ lịch sử.
  String get shortBadge {
    switch (this) {
      case TranslationEngineMode.offlineMlKit:
        return 'Offline';
      case TranslationEngineMode.cloudRestApi:
        return 'Cloud';
    }
  }

  /// Chuỗi định danh dùng khi lưu trữ hoặc truyền qua giao thức dữ liệu.
  String get wireValue {
    switch (this) {
      case TranslationEngineMode.offlineMlKit:
        return 'offline_mlkit';
      case TranslationEngineMode.cloudRestApi:
        return 'cloud_rest';
    }
  }

  /// Trả về chế độ bộ dịch đối ứng còn lại.
  TranslationEngineMode get reversed {
    switch (this) {
      case TranslationEngineMode.offlineMlKit:
        return TranslationEngineMode.cloudRestApi;
      case TranslationEngineMode.cloudRestApi:
        return TranslationEngineMode.offlineMlKit;
    }
  }

  /// Phân giải chuỗi định danh thành giá trị enum tương ứng.
  static TranslationEngineMode fromWireValue(String value) {
    if (value == 'offline_mlkit') {
      return TranslationEngineMode.offlineMlKit;
    }
    if (value == 'cloud_rest') {
      return TranslationEngineMode.cloudRestApi;
    }
    throw const FormatException('Chế độ bộ dịch không hợp lệ');
  }
}
