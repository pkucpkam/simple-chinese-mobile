import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/strings.dart';
import '../../../core/audio/play_audio.dart';
import '../../../core/widgets/hanzi_text.dart';
import '../../../core/widgets/key_bindings.dart';
import '../../../core/widgets/pinyin_text.dart';
import '../../flashcard/widgets/flip_card.dart';
import '../practice_models.dart';
import 'practice_common.dart';

/// Lật thẻ: mặt trước chữ Hán, mặt sau pinyin + nghĩa; tự đánh giá nhớ/chưa.
class PracticeFlashcard extends ConsumerStatefulWidget {
  const PracticeFlashcard({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.onContinue,
  });

  final FlashQuestion question;
  final AnswerCallback onAnswer;
  final VoidCallback onContinue;

  @override
  ConsumerState<PracticeFlashcard> createState() => _PracticeFlashcardState();
}

class _PracticeFlashcardState extends ConsumerState<PracticeFlashcard> {
  bool _flipped = false;

  void _flip() {
    setState(() => _flipped = !_flipped);
    if (_flipped) playAudio(ref, context, text: widget.question.entry.word.hanzi);
  }

  void _rate(bool remembered) {
    widget.onAnswer(widget.question.entry, remembered);
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = widget.question.entry.word;
    // Nội dung căn giữa, cuộn được khi màn thấp (máy ngang, ghi chú dài).
    Widget face(List<Widget> children) => Card(
          child: SizedBox.expand(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight - 48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        );

    return KeyBindings(
      bindings: {
        LogicalKeyboardKey.space: _flip,
        LogicalKeyboardKey.enter: _flip,
        if (_flipped) answerKeys[0]: () => _rate(false),
        if (_flipped) answerKeys[1]: () => _rate(true),
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          children: [
            Expanded(
              child: FlipCard(
                flipped: _flipped,
                onTap: _flip,
                front: face([
                  HanziText(word.hanzi, size: 88),
                  const SizedBox(height: 24),
                  Text(S.tapToFlip, style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ]),
                back: face([
                  HanziText(word.hanzi, size: 64),
                  const SizedBox(height: 8),
                  PinyinText(word.pinyin, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  Text(word.meaningVi, textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  if (word.hanViet.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('${S.hanViet}: ${word.hanViet}', style: theme.textTheme.bodyMedium),
                  ],
                  if (word.note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(word.note, textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 16),
            AnimatedOpacity(
              opacity: _flipped ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_flipped,
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _rate(false),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text(S.notRemembered),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _rate(true),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text(S.remembered),
                    ),
                  ),
                ]),
              ),
            ),
            const ShortcutHint(S.practiceFlashcardShortcuts),
          ],
        ),
      ),
    );
  }
}
