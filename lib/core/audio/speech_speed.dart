import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/strings.dart';

part 'speech_speed.g.dart';

/// Tốc độ đọc câu, so với tốc độ mặc định (vốn đã chậm) của app.
enum SpeechSpeed {
  slow(0.7, S.speedSlow),
  normal(1, S.speedNormal),
  fast(1.4, S.speedFast);

  const SpeechSpeed(this.factor, this.label);
  final double factor;
  final String label;
}

/// Tốc độ đang chọn, giữ nguyên cho tới khi tắt app.
@Riverpod(keepAlive: true)
class SpeechSpeedController extends _$SpeechSpeedController {
  @override
  SpeechSpeed build() => SpeechSpeed.normal;

  void select(SpeechSpeed speed) => state = speed;
}
