import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'speech_engine.dart';

SpeechEngine createSpeechEngine() => BrowserSpeechEngine();

/// Dùng thẳng Web Speech API. Bản web của flutter_tts bỏ qua lệnh đọc nếu câu
/// trước chưa báo dừng xong, nên bấm nghe lại liên tục sẽ bị mất tiếng.
class BrowserSpeechEngine implements SpeechEngine {
  static const _rate = 0.8; // 1.0 là tốc độ thường; chậm lại cho người mới học.
  static const _voiceTimeout = Duration(seconds: 6);
  static const _pollInterval = Duration(milliseconds: 100);

  web.SpeechSynthesis get _synth => web.window.speechSynthesis;
  web.SpeechSynthesisVoice? _voice;

  /// Giữ tham chiếu: Chrome có thể dọn utterance đang đọc giữa chừng.
  web.SpeechSynthesisUtterance? _current;

  web.SpeechSynthesisVoice? _findVoice() {
    final chinese = _synth
        .getVoices()
        .toDart
        .where((v) => v.lang.toLowerCase().replaceAll('_', '-').startsWith('zh-cn'))
        .toList();
    if (chinese.isEmpty) return null;
    // Giọng "Natural" (Edge) và "Google" (Chrome) rõ thanh điệu hơn giọng cũ.
    return chinese.firstWhere(
      (v) => v.name.contains('Natural') || v.name.contains('Google'),
      orElse: () => chinese.first,
    );
  }

  /// Trình duyệt nạp danh sách giọng bất đồng bộ, lần hỏi đầu thường rỗng
  /// (web/index.html đã hỏi trước lúc mở trang để rút ngắn thời gian đợi).
  Future<web.SpeechSynthesisVoice?> _waitForVoice() async {
    final deadline = DateTime.now().add(_voiceTimeout);
    var voice = _findVoice();
    while (voice == null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(_pollInterval);
      voice = _findVoice();
    }
    return voice;
  }

  @override
  Future<bool> speak(String text, {double speed = 1}) async {
    final voice = _voice ??= await _waitForVoice();
    if (voice == null) return false;
    _synth.cancel();
    final utterance = web.SpeechSynthesisUtterance(text)
      ..voice = voice
      ..lang = voice.lang
      ..rate = _rate * speed;
    _current = utterance;
    _synth.speak(_current!);
    return true;
  }

  @override
  Future<void> stop() async => _synth.cancel();
}
