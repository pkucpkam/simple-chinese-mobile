import 'speech_engine_io.dart' if (dart.library.js_interop) 'speech_engine_web.dart' as platform;

/// Đọc tiếng Trung (zh-CN) bằng giọng của hệ điều hành / trình duyệt.
abstract interface class SpeechEngine {
  factory SpeechEngine.platform() => platform.createSpeechEngine();

  /// Trả về false khi máy không có giọng tiếng Trung.
  Future<bool> speak(String text);
  Future<void> stop();
}
