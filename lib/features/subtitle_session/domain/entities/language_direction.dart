/// Hướng dịch song ngữ được hỗ trợ trong phiên phụ đề trực tiếp.
enum LanguageDirection {
  enToVi,
  viToEn;

  /// Nhãn hiển thị hướng dịch bằng Tiếng Việt trên giao diện.
  String get displayLabel {
    switch (this) {
      case LanguageDirection.enToVi:
        return 'Tiếng Anh sang Tiếng Việt';
      case LanguageDirection.viToEn:
        return 'Tiếng Việt sang Tiếng Anh';
    }
  }

  /// Mã vùng ưu tiên cho bộ nhận dạng giọng nói.
  String get speechLocaleId {
    switch (this) {
      case LanguageDirection.enToVi:
        return 'en_US';
      case LanguageDirection.viToEn:
        return 'vi_VN';
    }
  }

  /// Tiền tố ngôn ngữ dự phòng khi thiết bị dùng biến thể vùng khác.
  String get fallbackLocalePrefix {
    switch (this) {
      case LanguageDirection.enToVi:
        return 'en';
      case LanguageDirection.viToEn:
        return 'vi';
    }
  }

  /// Mã ngôn ngữ nguồn theo chuẩn BCP-47.
  String get sourceLangCode {
    switch (this) {
      case LanguageDirection.enToVi:
        return 'en';
      case LanguageDirection.viToEn:
        return 'vi';
    }
  }

  /// Mã ngôn ngữ đích theo chuẩn BCP-47.
  String get targetLangCode {
    switch (this) {
      case LanguageDirection.enToVi:
        return 'vi';
      case LanguageDirection.viToEn:
        return 'en';
    }
  }

  /// Trả về chiều dịch ngược lại.
  LanguageDirection get reversed {
    switch (this) {
      case LanguageDirection.enToVi:
        return LanguageDirection.viToEn;
      case LanguageDirection.viToEn:
        return LanguageDirection.enToVi;
    }
  }
}

