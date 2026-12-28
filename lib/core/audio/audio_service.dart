import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'speech_engine.dart';

part 'audio_service.g.dart';

/// Phát âm: ưu tiên file audio có sẵn trong assets, nếu không có (hoặc lỗi)
/// thì đọc bằng TTS tiếng Trung (zh-CN) của hệ điều hành.
class AudioService {
  AudioService();

  final SpeechEngine _speech = SpeechEngine.platform();
  final AudioPlayer _player = AudioPlayer();
  Set<String>? _assets;

  /// Kiểm tra asset có trong bundle không (tránh ném lỗi khi file audio
  /// chưa được bổ sung — khi đó dùng TTS).
  Future<bool> _hasAsset(String path) async {
    _assets ??= (await AssetManifest.loadFromAssetBundle(rootBundle))
        .listAssets()
        .toSet();
    return _assets!.contains(path);
  }

  /// Phát [assetPath] nếu có, ngược lại đọc [text] bằng TTS.
  ///
  /// Trả về false khi không phát được (vd máy/emulator không có engine TTS
  /// hoặc chưa cài giọng tiếng Trung) để UI báo cho người dùng.
  Future<bool> play({required String text, String? assetPath, double speed = 1}) async {
    await stop();
    if (assetPath != null && assetPath.isNotEmpty && await _hasAsset(assetPath)) {
      try {
        await _player.setAsset(assetPath);
        await _player.setSpeed(speed);
        _player.play(); // Không await: play() chỉ hoàn tất khi phát xong.
        return true;
      } catch (e) {
        debugPrint('Audio asset lỗi ($assetPath), chuyển sang TTS: $e');
      }
    }
    try {
      return await _speech.speak(text, speed: speed);
    } catch (e) {
      debugPrint('TTS lỗi: $e');
      return false;
    }
  }

  Future<void> stop() async {
    await _player.stop();
    await _speech.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
    await _speech.stop();
  }
}

@Riverpod(keepAlive: true)
AudioService audioService(Ref ref) {
  final service = AudioService();
  ref.onDispose(service.dispose);
  return service;
}
