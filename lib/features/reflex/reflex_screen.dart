import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/audio/play_audio.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/answer_option.dart';
import '../../core/widgets/hanzi_text.dart';
import '../../core/widgets/key_bindings.dart';
import '../../core/widgets/pinyin_text.dart';
import '../../core/widgets/session_scaffold.dart';
import '../../data/models/daily_plan.dart';
import '../../data/models/word.dart';
import '../../data/providers.dart';
import '../daily/daily_plan_controller.dart';
import 'reflex_game.dart';

/// Game phản xạ 60 giây: chọn chế độ → chơi → tổng kết.
class ReflexScreen extends ConsumerStatefulWidget {
  const ReflexScreen({super.key});

  @override
  ConsumerState<ReflexScreen> createState() => _ReflexScreenState();
}

class _ReflexScreenState extends ConsumerState<ReflexScreen> {
  static const _tick = Duration(milliseconds: 50);

  List<Word>? _words;
  Map<ReflexMode, int> _best = const {};
  Object? _error;
  ReflexGame? _game;
  Timer? _timer;
  bool _isRecord = false;
  bool _audioFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final words = await ref.read(sentenceRepositoryProvider).knownWords();
      final repository = ref.read(reflexRepositoryProvider);
      final best = {
        for (final mode in ReflexMode.values) mode: await repository.best(mode.name),
      };
      if (!mounted) return;
      setState(() {
        _words = words;
        _best = best;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _start(ReflexMode mode) async {
    final weights = await ref.read(reflexRepositoryProvider).weights();
    if (!mounted) return;
    setState(() {
      _isRecord = false;
      _game = ReflexGame(words: _words!, mode: mode, weights: weights);
    });
    _speakQuestion();
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (_) => _onTick());
  }

  void _onTick() {
    final game = _game!;
    final before = game.question;
    final missedBefore = game.answers.length;
    setState(() => game.tick(_tick));
    if (game.answers.length > missedBefore) Haptics.wrong(); // hết giờ của câu
    if (game.phase == ReflexPhase.finished) {
      _timer?.cancel();
      _finish(game);
    } else if (!identical(before, game.question)) {
      _speakQuestion();
    }
  }

  Future<void> _finish(ReflexGame game) async {
    final plan = ref.read(dailyPlanControllerProvider.notifier);
    try {
      final isRecord = await ref.read(reflexRepositoryProvider).saveRound(
            mode: game.mode.name,
            score: game.score,
            answers: game.answers,
            minutes: ReflexGame.roundLength.inMinutes,
          );
      // Bỏ máy đó không trả lời câu nào thì không tính là đã học.
      if (game.correct > 0) await plan.complete(DailyStep.reflex);
      if (!mounted) return;
      setState(() {
        _isRecord = isRecord;
        if (isRecord) _best = {..._best, game.mode: game.score};
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _speakQuestion() async {
    final game = _game!;
    if (game.mode != ReflexMode.listen) return;
    final word = game.question.word;
    final ok = await playAudio(ref, context, text: word.hanzi, assetPath: word.audioPath);
    if (!ok && mounted) setState(() => _audioFailed = true);
  }

  void _answer(Word word) {
    final correct = _game!.answer(word);
    if (correct == null) return;
    correct ? Haptics.correct() : Haptics.wrong();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return SessionScaffold(
      title: S.reflexGame,
      running: game != null && game.phase != ReflexPhase.finished,
      body: _error != null
          ? Center(child: Text('$_error'))
          : _words == null
              ? const Center(child: CircularProgressIndicator())
              : _words!.length < ReflexGame.minWords
                  ? const NothingToPractice(message: S.reflexNeedWords)
                  : game == null
                      ? _modePicker()
                      : game.phase == ReflexPhase.finished
                          ? _summary(game)
                          : _playing(game),
    );
  }

  Widget _modePicker() {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.bolt_rounded, size: 80, color: AppColors.secondary),
        const SizedBox(height: 12),
        const Text(S.reflexRules, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        for (final (mode, icon, title) in const [
          (ReflexMode.read, Icons.translate_rounded, S.reflexRead),
          (ReflexMode.listen, Icons.hearing_rounded, S.reflexListen),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                leading: Icon(icon, color: theme.colorScheme.primary),
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(S.reflexBest(_best[mode] ?? 0)),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: () => _start(mode),
              ),
            ),
          ),
      ],
    );
  }

  Widget _playing(ReflexGame game) {
    final theme = Theme.of(context);
    final q = game.question;
    final answered = game.phase == ReflexPhase.feedback;
    return KeyBindings(
      bindings: {
        for (final (i, key) in answerKeys.indexed)
          key: () {
            final options = _game!.question.options;
            if (i < options.length) _answer(options[i]);
          },
        LogicalKeyboardKey.keyR: _speakQuestion,
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Row(children: [
            _Badge(icon: Icons.timer_outlined, text: S.secondsLeft(game.remaining.inSeconds)),
            const Spacer(),
            if (game.combo >= 2)
              _Badge(icon: Icons.local_fire_department_rounded, text: 'x${game.combo}')
                  .animate(key: ValueKey(game.combo))
                  .scale(begin: const Offset(1.3, 1.3), duration: 200.ms),
            const Spacer(),
            _Badge(icon: Icons.star_rounded, text: '${game.score}'),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: game.questionLeft,
              minHeight: 8,
              color: game.questionLeft < 0.3 ? theme.colorScheme.error : AppColors.secondary,
            ),
          ),
          SizedBox(height: 170, child: Center(child: _prompt(game, answered, theme))),
          for (final w in q.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnswerOption(
                text: w.meaningVi,
                status: AnswerOption.statusOf(w.id,
                    answer: q.word.id, answered: answered, picked: game.picked?.id),
                onTap: () => _answer(w),
              ),
            ),
        ],
      ),
    );
  }

  Widget _prompt(ReflexGame game, bool answered, ThemeData theme) {
    final word = game.question.word;
    final hidden = game.mode == ReflexMode.listen && !answered;
    if (hidden) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        IconButton.filledTonal(
          iconSize: 48,
          padding: const EdgeInsets.all(22),
          tooltip: S.replay,
          onPressed: _speakQuestion,
          icon: const Icon(Icons.volume_up_rounded),
        ),
        // Máy không có giọng đọc: hiện pinyin thay cho tiếng.
        if (_audioFailed) PinyinText(word.pinyin, style: theme.textTheme.titleLarge),
      ]);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      FittedBox(child: HanziText(word.hanzi, size: 72)),
      Opacity(
        opacity: answered ? 1 : 0,
        child: PinyinText(word.pinyin, style: theme.textTheme.titleLarge),
      ),
    ]);
  }

  Widget _summary(ReflexGame game) => SessionSummary(
        title: _isRecord ? S.reflexNewRecord : S.timeUp,
        stats: [
          (S.reflexScore, '${game.score}', Icons.star_rounded),
          (S.reflexCombo, 'x${game.bestCombo}', Icons.local_fire_department_rounded),
          (S.accuracy, '${(game.accuracy * 100).round()}%', Icons.track_changes_rounded),
        ],
        details: [
          const SizedBox(height: 12),
          Text(S.reflexBest(_best[game.mode] ?? 0), textAlign: TextAlign.center),
          if (game.missed.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(S.wrongWords, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(children: [
                for (final w in game.missed.values)
                  ListTile(
                    title: Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        HanziText(w.hanzi, size: 22, serif: false),
                        PinyinText(w.pinyin),
                      ],
                    ),
                    subtitle: Text(w.meaningVi),
                    onTap: () =>
                        playAudio(ref, context, text: w.hanzi, assetPath: w.audioPath),
                  ),
              ]),
            ),
          ],
        ],
        onAgain: () => _start(game.mode),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 22, color: AppColors.secondary),
        const SizedBox(width: 4),
        Text(text, style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800)),
      ]);
}
