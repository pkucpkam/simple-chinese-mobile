import 'package:just_audio/just_audio.dart';

/// Web ghi vào bộ nhớ, chỉ có URL `blob:` sau khi dừng ghi.
Future<String> prepareTakePath() async => '';

Future<bool> loadTake(AudioPlayer player, String path) async {
  if (path.isEmpty) return false;
  await player.setUrl(path);
  return true;
}
