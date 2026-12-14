import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/play_audio.dart';
import '../../../core/widgets/hanzi_text.dart';
import '../../../core/widgets/pinyin_text.dart';
import '../../../data/models/custom_deck.dart';
import '../../../data/srs/srs_scheduler.dart';
import '../../review/exercises/answer_feedback.dart';
import '../practice_models.dart';

/// Chấm một từ trong lượt luyện.
typedef AnswerCallback = void Function(DeckEntry entry, bool correct);

/// Tiêu đề hướng dẫn ở đầu mỗi câu.
class PracticeInstruction extends StatelessWidget {
  const PracticeInstruction(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      );
}

/// Thanh phản hồi đúng/sai, hiện lại đáp án đầy đủ.
class PracticeFeedback extends StatelessWidget {
  const PracticeFeedback({
    super.key,
    required this.correct,
    required this.word,
    required this.onContinue,
  });

  final bool correct;
  final CustomWord word;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => AnswerFeedback(
        rating: correct ? Rating.good : Rating.again,
        word: word.toWord(),
        onContinue: onContinue,
      );
}

/// Hiển thị một mặt của từ (dùng cho cả đề bài và lựa chọn).
class FaceText extends StatelessWidget {
  const FaceText(this.face, this.value, {super.key, this.large = false});

  final Face face;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (face) {
      Face.hanzi || Face.audio => HanziText(
          value,
          size: large ? 72 : 30,
          serif: large,
          textAlign: TextAlign.center,
        ),
      Face.pinyin => PinyinText(
          value,
          textAlign: TextAlign.center,
          style: large ? theme.textTheme.headlineMedium : theme.textTheme.titleLarge,
        ),
      Face.meaning => Text(
          value,
          textAlign: TextAlign.center,
          style: large
              ? theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)
              : theme.textTheme.titleMedium,
        ),
    };
  }
}

/// Nút loa lớn; tự phát khi mở nếu [autoPlay].
class SpeakButton extends ConsumerStatefulWidget {
  const SpeakButton({
    super.key,
    required this.text,
    this.autoPlay = true,
    this.size = 48,
    this.onUnavailable,
  });

  final String text;
  final bool autoPlay;
  final double size;

  /// Gọi khi máy không phát được âm (để hiện gợi ý thay thế).
  final VoidCallback? onUnavailable;

  @override
  ConsumerState<SpeakButton> createState() => _SpeakButtonState();
}

class _SpeakButtonState extends ConsumerState<SpeakButton> {
  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  Future<void> _play() async {
    final ok = await playAudio(ref, context, text: widget.text);
    if (!ok) widget.onUnavailable?.call();
  }

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
        iconSize: widget.size,
        padding: EdgeInsets.all(widget.size * 0.45),
        onPressed: _play,
        icon: const Icon(Icons.volume_up_rounded),
      );
}
