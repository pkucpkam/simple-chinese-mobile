import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Đường dẫn file ghi âm trong thư mục tạm (xoá bản ghi cũ).
Future<String> prepareTakePath() async {
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, 'pronunciation_take.m4a'));
  if (await file.exists()) await file.delete();
  return file.path;
}

/// Nạp bản ghi vào [player]; false nếu không có bản ghi.
Future<bool> loadTake(AudioPlayer player, String path) async {
  if (!await File(path).exists()) return false;
  await player.setFilePath(path);
  return true;
}
