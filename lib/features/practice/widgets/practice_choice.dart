import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/strings.dart';
import '../../../core/audio/play_audio.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/key_bindings.dart';
import '../../../core/widgets/pinyin_text.dart';
import '../../review/exercises/answer_feedback.dart';
import '../practice_models.dart';
import 'practice_common.dart';

/// Trắc nghiệm giữa 2 mặt bất kỳ của từ (Hán / pinyin / nghĩa / âm thanh).
class PracticeChoice extends ConsumerStatefulWidget {
  const PracticeChoice({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.onContinue,
  });

  final ChoiceQuestion question;
  final AnswerCallback onAnswer;
  final VoidCallback onContinue;

  @override
  ConsumerState<PracticeChoice> createState() => _PracticeChoiceState();
}

class _PracticeChoiceState extends ConsumerState<PracticeChoice> {
  int? _picked;
  bool _audioFailed = false;

  ChoiceQuestion get q => widget.question;
  bool get _correct => _picked == q.correctIndex;

  String get _instruction => switch ((q.prompt, q.answerFace)) {
        (Face.audio, _) => S.listenChooseHanzi,
        (_, Face.meaning) => S.chooseMeaning,
        (_, Face.pinyin) => S.choosePinyin,
        _ => S.chooseHanzi,
      };

  void _pick(int i) {
    if (_picked != null) return;
    setState(() => _picked = i);
    final ok = i == q.correctIndex;
    ok ? Haptics.correct() : Haptics.wrong();
    widget.onAnswer(q.entry, ok);
    // Đề không phải âm thanh: phát âm sau khi trả lời để củng cố.
    if (q.prompt != Face.audio) playAudio(ref, context, text: q.entry.word.hanzi);
  }

  @override
  Widget build(BuildContext context) {
    final word = q.entry.word;
    return KeyBindings(
      bindings: {
        for (var i = 0; i < q.options.length && i < answerKeys.length; i++)
          answerKeys[i]: () => _pick(i),
        LogicalKeyboardKey.keyR: () => playAudio(ref, context, text: word.hanzi),
      },
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                PracticeInstruction(_instruction),
                const SizedBox(height: 24),
                Center(child: _prompt(context)),
                const SizedBox(height: 32),
                for (final (i, option) in q.options.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _Option(
                      face: q.answerFace,
                      value: option,
                      status: _statusOf(i),
                      onTap: () => _pick(i),
                    ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.05),
                  ),
                const ShortcutHint(S.choiceShortcuts),
              ],
            ),
          ),
          if (_picked != null)
            PracticeFeedback(correct: _correct, word: word, onContinue: widget.onContinue),
        ],
      ),
    );
  }

  Widget _prompt(BuildContext context) {
    final word = q.entry.word;
    final theme = Theme.of(context);
    if (q.prompt == Face.audio) {
      return Column(children: [
        SpeakButton(text: word.hanzi, onUnavailable: () {
          if (mounted) setState(() => _audioFailed = true);
        }),
        // Máy không đọc được → hiện pinyin để bài vẫn làm được.
        if (_audioFailed || _picked != null) ...[
          const SizedBox(height: 12),
          PinyinText(word.pinyin, style: theme.textTheme.titleLarge),
        ],
      ]);
    }
    final value = switch (q.prompt) {
      Face.pinyin => word.pinyin,
      Face.meaning => word.meaningVi,
      _ => word.hanzi,
    };
    return FaceText(q.prompt, value, large: true);
  }

  _Status _statusOf(int i) {
    if (_picked == null) return _Status.idle;
    if (i == q.correctIndex) return _Status.correct;
    if (i == _picked) return _Status.wrong;
    return _Status.dimmed;
  }
}

enum _Status { idle, correct, wrong, dimmed }

class _Option extends StatelessWidget {
  const _Option({
    required this.face,
    required this.value,
    required this.status,
    required this.onTap,
  });

  final Face face;
  final String value;
  final _Status status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (status) {
      _Status.correct => kCorrectColor,
      _Status.wrong => theme.colorScheme.error,
      _ => theme.colorScheme.outlineVariant,
    };
    final marked = status == _Status.correct || status == _Status.wrong;
    return AnimatedOpacity(
      opacity: status == _Status.dimmed ? 0.45 : 1,
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: marked ? color.withValues(alpha: 0.12) : theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: color, width: status == _Status.idle ? 1 : 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: status == _Status.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: FaceText(face, value),
          ),
        ),
      ),
    );
  }
}
