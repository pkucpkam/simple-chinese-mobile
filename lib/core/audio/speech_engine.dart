import 'speech_engine_io.dart' if (dart.library.js_interop) 'speech_engine_web.dart' as platform;

/// Đọc tiếng Trung (zh-CN) bằng giọng của hệ điều hành / trình duyệt.
abstract interface class SpeechEngine {
  factory SpeechEngine.platform() => platform.createSpeechEngine();

  /// Trả về false khi máy không có giọng tiếng Trung.
  /// [speed]: 1 là tốc độ mặc định của app (đã chậm hơn người bản xứ).
  Future<bool> speak(String text, {double speed = 1});
  Future<void> stop();
}
