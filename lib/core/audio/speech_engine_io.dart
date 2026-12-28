import 'package:flutter_tts/flutter_tts.dart';

import 'speech_engine.dart';

SpeechEngine createSpeechEngine() => TtsSpeechEngine();

class TtsSpeechEngine implements SpeechEngine {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  static const _baseRate = 0.4; // Chậm hơn mặc định cho người mới học.

  Future<void> _init() async {
    if (_ready) return;
    await _tts.setLanguage('zh-CN');
    // Không chờ đọc xong, để nút bấm phản hồi ngay và bấm lại thì ngắt câu cũ.
    await _tts.awaitSpeakCompletion(false);
  }

  @override
  Future<bool> speak(String text, {double speed = 1}) async {
    await _init();
    // Android trả về false/0 khi không có engine hoặc thiếu gói giọng zh-CN.
    if (await _tts.isLanguageAvailable('zh-CN') != true) return false;
    _ready = true;
    await _tts.setSpeechRate(_baseRate * speed);
    return await _tts.speak(text) == 1;
  }

  @override
  Future<void> stop() async {
    if (_ready) await _tts.stop();
  }
}
