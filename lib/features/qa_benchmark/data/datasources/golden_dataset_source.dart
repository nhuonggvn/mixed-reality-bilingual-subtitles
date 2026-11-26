import 'package:mr_bilingual_subtitle/features/qa_benchmark/domain/entities/benchmark_sample_pair.dart';
import 'package:mr_bilingual_subtitle/features/subtitle_session/domain/entities/language_direction.dart';

/// Nguồn dữ liệu cung cấp bộ 12 cặp câu mẫu song ngữ chuẩn cho kiểm thử QA.
class GoldenDatasetSource {
  const GoldenDatasetSource();

  static const List<BenchmarkSamplePair> _samples = <BenchmarkSamplePair>[
    BenchmarkSamplePair(
      id: 'en_vi_01',
      sourceText: 'The mixed reality headset renders bilingual subtitles in real time.',
      referenceTranslation: 'Kính thực tế hỗn hợp hiển thị phụ đề song ngữ theo thời gian thực.',
      direction: LanguageDirection.enToVi,
      category: 'Thực tế hỗn hợp',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_02',
      sourceText: 'Please keep end to end latency under five hundred milliseconds.',
      referenceTranslation: 'Vui lòng giữ độ trễ đầu cuối dưới năm trăm mili giây.',
      direction: LanguageDirection.enToVi,
      category: 'Thực tế hỗn hợp',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_03',
      sourceText: 'The WebXR gateway streams subtitle packets over a secure socket.',
      referenceTranslation: 'Cổng WebXR truyền các gói phụ đề qua kết nối bảo mật.',
      direction: LanguageDirection.enToVi,
      category: 'Thực tế hỗn hợp',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_04',
      sourceText: 'Clean architecture separates domain logic from framework dependencies.',
      referenceTranslation: 'Kiến trúc sạch tách biệt logic nghiệp vụ khỏi các thư viện khung.',
      direction: LanguageDirection.enToVi,
      category: 'Kỹ thuật phần mềm',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_05',
      sourceText: 'Offline translation models run directly on the mobile device.',
      referenceTranslation: 'Các mô hình dịch ngoại tuyến chạy trực tiếp trên thiết bị di động.',
      direction: LanguageDirection.enToVi,
      category: 'Kỹ thuật phần mềm',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_06',
      sourceText: 'Automated tests verify every state transition before release.',
      referenceTranslation: 'Kiểm thử tự động xác minh mọi chuyển đổi trạng thái trước khi phát hành.',
      direction: LanguageDirection.enToVi,
      category: 'Kỹ thuật phần mềm',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_07',
      sourceText: 'Good morning everyone, thank you for joining the presentation today.',
      referenceTranslation: 'Chào buổi sáng mọi người, cảm ơn đã tham gia buổi thuyết trình hôm nay.',
      direction: LanguageDirection.enToVi,
      category: 'Hội thoại thường nhật',
    ),
    BenchmarkSamplePair(
      id: 'en_vi_08',
      sourceText: 'Could you speak a little slower so I can read the screen clearly?',
      referenceTranslation: 'Bạn có thể nói chậm hơn một chút để tôi đọc màn hình rõ hơn không?',
      direction: LanguageDirection.enToVi,
      category: 'Hội thoại thường nhật',
    ),
    BenchmarkSamplePair(
      id: 'vi_en_01',
      sourceText: 'Hệ thống đang kết nối với kính thực tế hỗn hợp qua mạng nội bộ.',
      referenceTranslation: 'The system is connecting to the mixed reality headset over the local network.',
      direction: LanguageDirection.viToEn,
      category: 'Thực tế hỗn hợp',
    ),
    BenchmarkSamplePair(
      id: 'vi_en_02',
      sourceText: 'Chúng ta cần tối ưu bộ nhớ để ứng dụng hoạt động ổn định.',
      referenceTranslation: 'We need to optimize memory so the application runs stably.',
      direction: LanguageDirection.viToEn,
      category: 'Kỹ thuật phần mềm',
    ),
    BenchmarkSamplePair(
      id: 'vi_en_03',
      sourceText: 'Bản dịch ngoại tuyến vẫn hoạt động khi thiết bị mất kết nối mạng.',
      referenceTranslation: 'Offline translation still works when the device loses network connection.',
      direction: LanguageDirection.viToEn,
      category: 'Kỹ thuật phần mềm',
    ),
    BenchmarkSamplePair(
      id: 'vi_en_04',
      sourceText: 'Xin chào, rất vui được làm việc cùng bạn trong dự án này.',
      referenceTranslation: 'Hello, it is great to work with you on this project.',
      direction: LanguageDirection.viToEn,
      category: 'Hội thoại thường nhật',
    ),
  ];

  /// Trả về toàn bộ danh sách 12 cặp câu mẫu song ngữ chuẩn.
  List<BenchmarkSamplePair> getSamples() => _samples;
}