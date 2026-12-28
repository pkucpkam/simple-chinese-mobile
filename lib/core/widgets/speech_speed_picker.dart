import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/speech_speed.dart';

/// Chọn tốc độ đọc. [onChanged] thường dùng để đọc lại câu ở tốc độ mới.
class SpeechSpeedPicker extends ConsumerWidget {
  const SpeechSpeedPicker({super.key, this.onChanged});

  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(speechSpeedControllerProvider);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        for (final speed in SpeechSpeed.values)
          ChoiceChip(
            label: Text(speed.label),
            selected: speed == selected,
            onSelected: (_) {
              ref.read(speechSpeedControllerProvider.notifier).select(speed);
              onChanged?.call();
            },
          ),
      ],
    );
  }
}
