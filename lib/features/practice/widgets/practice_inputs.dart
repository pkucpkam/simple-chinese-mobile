import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/strings.dart';
import '../../../core/audio/play_audio.dart';
import '../../../core/pinyin/pinyin.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/hanzi_text.dart';
import '../../../core/widgets/pinyin_text.dart';
import '../../review/exercises/answer_feedback.dart';
import '../practice_models.dart';
import 'practice_common.dart';

/// Gõ pinyin số thanh: nhìn chữ Hán, hoặc nghe rồi gõ (chính tả).
class PracticeTypePinyin extends ConsumerStatefulWidget {
  const PracticeTypePinyin({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.onContinue,
  });

  final TypePinyinQuestion question;
  final AnswerCallback onAnswer;
  final VoidCallback onContinue;

  @override
  ConsumerState<PracticeTypePinyin> createState() => _PracticeTypePinyinState();
}

class _PracticeTypePinyinState extends ConsumerState<PracticeTypePinyin> {
  final _controller = TextEditingController();
  bool? _correct;
  bool _audioFailed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_correct != null || _controller.text.trim().isEmpty) return;
    final word = widget.question.entry.word;
    final ok = numberedAnswerMatches(_controller.text, word.pinyin);
    ok ? Haptics.correct() : Haptics.wrong();
    setState(() => _correct = ok);
    widget.onAnswer(widget.question.entry, ok);
    if (!widget.question.listen) playAudio(ref, context, text: word.hanzi);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = widget.question.entry.word;
    final listen = widget.question.listen;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              PracticeInstruction(listen ? S.listenTypePinyin : S.typePinyinPrompt),
              const SizedBox(height: 24),
              if (listen) ...[
                Center(
                  child: SpeakButton(text: word.hanzi, onUnavailable: () {
                    if (mounted) setState(() => _audioFailed = true);
                  }),
                ),
                // Không phát được âm → gợi ý bằng chữ Hán + nghĩa.
                if (_audioFailed || _correct != null) ...[
                  const SizedBox(height: 12),
                  Center(child: HanziText(word.hanzi, size: 40)),
                ],
              ] else ...[
                Center(child: HanziText(word.hanzi, size: 72)),
                // Nghĩa chỉ hiện sau khi trả lời để bài kiểm tra đúng việc nhớ âm.
                AnimatedOpacity(
                  opacity: _correct == null ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: Center(
                    child: Text(word.meaningVi, style: theme.textTheme.titleMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              TextField(
                controller: _controller,
                autofocus: true,
                enabled: _correct == null,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword, // tắt gợi ý từ
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onChanged: (_) => setState(() {}),
                style: theme.textTheme.titleLarge,
                decoration: InputDecoration(
                  hintText: S.typePinyinHint,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: PinyinText(
                  numberedToMarked(_controller.text.toLowerCase()),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 24),
              if (_correct == null)
                FilledButton(onPressed: _submit, child: const Text(S.check)),
            ],
          ),
        ),
        if (_correct != null)
          PracticeFeedback(correct: _correct!, word: word, onContinue: widget.onContinue),
      ],
    );
  }
}

/// Ghép chữ Hán: nhìn nghĩa (+ pinyin), chạm các ô chữ theo đúng thứ tự.
class PracticeBuildHanzi extends ConsumerStatefulWidget {
  const PracticeBuildHanzi({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.onContinue,
  });

  final BuildHanziQuestion question;
  final AnswerCallback onAnswer;
  final VoidCallback onContinue;

  @override
  ConsumerState<PracticeBuildHanzi> createState() => _PracticeBuildHanziState();
}

class _PracticeBuildHanziState extends ConsumerState<PracticeBuildHanzi> {
  /// Chỉ số các ô đã chọn, theo thứ tự chạm.
  final _chosen = <int>[];
  bool? _correct;

  BuildHanziQuestion get q => widget.question;

  void _tapTile(int i) {
    if (_correct != null || _chosen.contains(i) || _chosen.length >= q.answer.length) return;
    Haptics.tap();
    setState(() => _chosen.add(i));
    if (_chosen.length == q.answer.length) _check();
  }

  void _undo(int slot) {
    if (_correct != null || slot >= _chosen.length) return;
    setState(() => _chosen.removeRange(slot, _chosen.length));
  }

  void _check() {
    final built = _chosen.map((i) => q.tiles[i]).join();
    final ok = built == q.entry.word.hanzi;
    ok ? Haptics.correct() : Haptics.wrong();
    setState(() => _correct = ok);
    widget.onAnswer(q.entry, ok);
    playAudio(ref, context, text: q.entry.word.hanzi);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = q.entry.word;
    final slotColor = switch (_correct) {
      true => kCorrectColor,
      false => theme.colorScheme.error,
      null => theme.colorScheme.primary,
    };
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              const PracticeInstruction(S.buildHanziPrompt),
              const SizedBox(height: 24),
              Center(child: FaceText(Face.meaning, word.meaningVi, large: true)),
              const SizedBox(height: 8),
              Center(child: PinyinText(word.pinyin, style: theme.textTheme.titleLarge)),
              const SizedBox(height: 28),
              // Các ô đáp án; chạm để bỏ chữ từ vị trí đó trở đi.
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var s = 0; s < q.answer.length; s++)
                    GestureDetector(
                      onTap: () => _undo(s),
                      child: Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: s < _chosen.length ? slotColor : theme.colorScheme.outlineVariant,
                            width: 2,
                          ),
                          color: s < _chosen.length ? slotColor.withValues(alpha: 0.08) : null,
                        ),
                        child: s < _chosen.length
                            ? HanziText(q.tiles[_chosen[s]], size: 34, serif: false)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (i, ch) in q.tiles.indexed)
                    AnimatedOpacity(
                      opacity: _chosen.contains(i) ? 0.25 : 1,
                      duration: const Duration(milliseconds: 150),
                      child: Material(
                        color: theme.cardTheme.color,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: theme.colorScheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _tapTile(i),
                          child: SizedBox(
                            width: 60,
                            height: 60,
                            child: Center(child: HanziText(ch, size: 30, serif: false)),
                          ),
                        ),
                      ),
                    ).animate().fadeIn(delay: (40 * i).ms).scale(begin: const Offset(0.9, 0.9)),
                ],
              ),
            ],
          ),
        ),
        if (_correct != null)
          PracticeFeedback(correct: _correct!, word: word, onContinue: widget.onContinue),
      ],
    );
  }
}
