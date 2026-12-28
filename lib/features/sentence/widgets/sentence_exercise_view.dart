import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/strings.dart';
import '../../../core/audio/play_audio.dart';
import '../../../core/audio/speech_speed.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/answer_option.dart';
import '../../../core/widgets/hanzi_text.dart';
import '../../../core/widgets/key_bindings.dart';
import '../../../core/widgets/pinyin_text.dart';
import '../../../core/widgets/speech_speed_picker.dart';
import '../../../data/models/sentence.dart';
import '../../../data/srs/srs_scheduler.dart';
import '../../review/exercises/answer_feedback.dart';
import '../sentence_task.dart';

typedef SentenceResult = void Function({required bool correct, required Duration elapsed});

/// Một bài tập câu: đề bài, phần trả lời theo dạng bài, và phần chữa.
class SentenceExerciseView extends ConsumerStatefulWidget {
  const SentenceExerciseView({super.key, required this.task, required this.onDone});

  final SentenceTask task;

  /// Gọi khi bấm Tiếp tục. Chưa ghi điểm lúc chấm, vì người học có thể báo
  /// câu của mình cũng đúng.
  final SentenceResult onDone;

  @override
  ConsumerState<SentenceExerciseView> createState() => _SentenceExerciseViewState();
}

class _SentenceExerciseViewState extends ConsumerState<SentenceExerciseView> {
  final _watch = Stopwatch()..start();
  final _input = TextEditingController();

  /// Vị trí (trong `choices`) của các ô từ đã chọn, theo thứ tự.
  final List<int> _tiles = [];
  String? _picked;
  bool? _correct;
  bool _audioFailed = false;
  bool _submitted = false;

  SentenceTask get _task => widget.task;
  Sentence get _sentence => _task.sentence;
  bool get _listening => _task.item.skill == SentenceSkill.listen;
  bool get _answered => _correct != null;

  @override
  void initState() {
    super.initState();
    if (_listening) WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    if (!mounted) return;
    final speed = ref.read(speechSpeedControllerProvider).factor;
    final ok = await playAudio(ref, context, text: _sentence.hanzi, speed: speed);
    if (!ok && mounted) setState(() => _audioFailed = true);
  }

  void _grade(bool correct) {
    if (_answered) return;
    _watch.stop();
    correct ? Haptics.correct() : Haptics.wrong();
    setState(() => _correct = correct);
    if (!_listening) _play();
  }

  void _continue({bool? override}) {
    // Bấm Enter hai lần liên tiếp không được ghi điểm hai lần.
    if (_submitted) return;
    _submitted = true;
    widget.onDone(correct: override ?? _correct!, elapsed: _watch.elapsed);
  }

  void _check() {
    if (_task.exercise.usesTiles) {
      if (_tiles.isEmpty) return;
      _grade(_task.isCorrectTiles([for (final i in _tiles) _task.choices[i]]));
    } else if (_input.text.trim().isNotEmpty) {
      _grade(_task.isCorrectTyping(_input.text));
    }
  }

  void _pick(String vi) {
    if (_answered) return;
    _picked = vi;
    _grade(_task.isCorrectChoice(vi));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final choosing = _task.exercise == SentenceExercise.listenChoose;
    final page = Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              Text(_task.exercise.prompt, style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (_listening) ..._listenPrompt(theme) else Text(_sentence.vi,
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 24),
              if (choosing)
                ..._choices()
              else if (_task.exercise.usesTiles)
                ..._tileBoard(theme)
              else
                ..._typing(theme),
              if (!choosing && !_answered) ...[
                const SizedBox(height: 24),
                FilledButton(onPressed: _check, child: const Text(S.check)),
              ],
            ],
          ),
        ),
        if (_answered) _feedback(theme),
      ],
    );
    // Bài gõ: để ô nhập giữ focus, phím tắt sẽ cướp mất chữ đang gõ.
    if (_task.exercise.usesTyping) return page;
    return KeyBindings(
      bindings: {
        if (choosing)
          for (final (i, vi) in _task.choices.take(answerKeys.length).indexed)
            answerKeys[i]: () => _pick(vi),
        if (_task.exercise.usesTiles) ...{
          LogicalKeyboardKey.enter: _check,
          LogicalKeyboardKey.backspace: () {
            if (!_answered && _tiles.isNotEmpty) setState(_tiles.removeLast);
          },
        },
        LogicalKeyboardKey.keyR: _play,
      },
      child: page,
    );
  }

  List<Widget> _listenPrompt(ThemeData theme) => [
        Center(
          child: IconButton.filledTonal(
            iconSize: 48,
            padding: const EdgeInsets.all(22),
            tooltip: S.replay,
            onPressed: _play,
            icon: const Icon(Icons.volume_up_rounded),
          ),
        ),
        const SizedBox(height: 12),
        SpeechSpeedPicker(onChanged: _play),
        // Máy không có giọng đọc thì hiện câu, để bài vẫn làm được.
        if (_audioFailed && !_answered) ...[
          const SizedBox(height: 12),
          Text(S.showSentenceHint, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          Center(
            child: _sentence.pinyin.isEmpty
                ? HanziText(_sentence.hanzi, size: 22, serif: false)
                : PinyinText(_sentence.pinyin, textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium),
          ),
        ],
      ];

  List<Widget> _choices() => [
        for (final vi in _task.choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AnswerOption(
              text: vi,
              status: AnswerOption.statusOf(vi,
                  answer: _sentence.vi, answered: _answered, picked: _picked),
              onTap: () => _pick(vi),
            ),
          ),
        const ShortcutHint(S.choiceShortcuts),
      ];

  List<Widget> _tileBoard(ThemeData theme) => [
        Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(color: theme.colorScheme.outlineVariant, width: 2)),
          ),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final i in _tiles)
              _Tile(
                text: _task.choices[i],
                onTap: _answered ? null : () => setState(() => _tiles.remove(i)),
              ),
          ]),
        ),
        const SizedBox(height: 24),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          for (final (i, text) in _task.choices.indexed)
            // Ô đã dùng vẫn giữ chỗ, để các ô còn lại không nhảy vị trí.
            Visibility.maintain(
              visible: !_tiles.contains(i),
              child: _Tile(
                text: text,
                onTap: _answered || _tiles.contains(i)
                    ? null
                    : () {
                        Haptics.tap();
                        setState(() => _tiles.add(i));
                      },
              ),
            ),
        ]),
      ];

  List<Widget> _typing(ThemeData theme) => [
        if (_task.blank case final blank?) ...[
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (i, token) in _sentence.tokens.indexed)
                i == blank
                    ? HanziText('＿' * token.hanzi.length,
                        size: 30, serif: false, color: theme.colorScheme.primary)
                    : HanziText(token.hanzi, size: 30, serif: false),
            ],
          ),
          const SizedBox(height: 24),
        ],
        TextField(
          controller: _input,
          autofocus: true,
          enabled: !_answered,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _check(),
          style: HanziText.style(size: 22, serif: false),
          decoration: InputDecoration(
            hintText: S.sentenceTypeHint,
            hintStyle: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          ),
        ),
      ];

  Widget _feedback(ThemeData theme) {
    final correct = _correct!;
    return AnswerFeedback(
      rating: correct ? Rating.good : Rating.again,
      onContinue: _continue,
      details: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: HanziText(_sentence.hanzi, size: 24, serif: false)),
            IconButton(
              tooltip: S.replay,
              onPressed: _play,
              icon: const Icon(Icons.volume_up_rounded),
            ),
          ]),
          if (_sentence.pinyin.isNotEmpty)
            PinyinText(_sentence.pinyin, style: theme.textTheme.titleMedium),
          Text(_sentence.vi, style: theme.textTheme.bodyMedium),
          // Một ý có nhiều cách nói; app chỉ biết đáp án mẫu nên để người học
          // tự nhận. Bài nghe thì chỉ có một câu đúng.
          if (!correct && !_listening)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _continue(override: true),
                icon: const Icon(Icons.thumb_up_alt_outlined),
                label: const Text(S.mineIsCorrectToo),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.text, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: HanziText(text, size: 24, serif: false),
        ),
      ),
    );
  }
}
