import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/hanzi_text.dart';
import '../../core/widgets/pinyin_text.dart';
import '../../data/models/custom_deck.dart';
import 'practice_models.dart';
import 'practice_providers.dart';
import 'widgets/practice_choice.dart';
import 'widgets/practice_common.dart';
import 'widgets/practice_flashcard.dart';
import 'widgets/practice_inputs.dart';
import 'widgets/practice_matching.dart';

/// Màn chạy một lượt luyện bộ từ.
class PracticeSessionScreen extends ConsumerWidget {
  const PracticeSessionScreen({
    super.key,
    required this.deckId,
    required this.mode,
    this.limit,
    this.weakOnly = false,
  });

  final String deckId;
  final PracticeMode mode;
  final int? limit;
  final bool weakOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = practiceSessionProvider(deckId, mode, limit: limit, weakOnly: weakOnly);
    final session = ref.watch(provider);
    final s = session.value;
    final running = s != null && !s.finished && !s.isEmpty;

    return PopScope(
      canPop: !running || s.answered == 0,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit(context) && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          titleSpacing: 0,
          title: !running
              ? Text(mode.title)
              : TweenAnimationBuilder<double>(
                  tween: Tween(end: s.progress),
                  duration: const Duration(milliseconds: 300),
                  builder: (_, v, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: v, minHeight: 10),
                  ),
                ),
          actions: [
            if (running)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(child: Text('${s.index + 1}/${s.questions.length}')),
              ),
          ],
        ),
        body: AsyncValueView(
          value: session,
          onRetry: () => ref.invalidate(provider),
          data: (s) {
            if (s.isEmpty) return const Center(child: Text(S.deckNoWords));
            if (s.finished) {
              return _Summary(state: s, deckId: deckId, mode: mode, limit: limit);
            }
            final ctrl = ref.read(provider.notifier);
            void answer(DeckEntry entry, bool correct) =>
                ctrl.answer(entry, correct).catchError((Object e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                  }
                });
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey(s.index),
                child: _questionView(s.current!, answer, ctrl.next),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _questionView(PracticeQuestion q, AnswerCallback answer, VoidCallback next) =>
      switch (q) {
        FlashQuestion() => PracticeFlashcard(question: q, onAnswer: answer, onContinue: next),
        ChoiceQuestion() => PracticeChoice(question: q, onAnswer: answer, onContinue: next),
        TypePinyinQuestion() =>
          PracticeTypePinyin(question: q, onAnswer: answer, onContinue: next),
        BuildHanziQuestion() =>
          PracticeBuildHanzi(question: q, onAnswer: answer, onContinue: next),
        MatchQuestion() => PracticeMatching(question: q, onAnswer: answer, onContinue: next),
      };

  Future<bool> _confirmQuit(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(S.quitSessionTitle),
          content: const Text(S.quitSessionBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.stay)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.quit)),
          ],
        ),
      ) ??
      false;
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.state,
    required this.deckId,
    required this.mode,
    required this.limit,
  });

  final PracticeState state;
  final String deckId;
  final PracticeMode mode;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wrong = state.wrong.values.toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 16),
        const Icon(Icons.emoji_events_rounded, size: 80, color: AppColors.secondary)
            .animate()
            .scale(duration: 400.ms, curve: Curves.elasticOut),
        const SizedBox(height: 16),
        Center(
          child: Text(S.practiceDone, style: theme.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: _Stat(S.answered, '${state.answered}', Icons.style_rounded)),
          const SizedBox(width: 8),
          Expanded(
            child: _Stat(S.accuracy, '${(state.accuracy * 100).round()}%',
                Icons.track_changes_rounded),
          ),
        ]),
        if (wrong.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(S.wrongWords, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Card(
            child: Column(children: [
              for (final w in wrong)
                ListTile(
                  title: Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    HanziText(w.hanzi, size: 22, serif: false),
                    PinyinText(w.pinyin, style: theme.textTheme.bodyLarge),
                  ]),
                  subtitle: Text(w.meaningVi),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 24),
        if (wrong.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => context.pushReplacement(
                Routes.practice(deckId, PracticeMode.mixed.name, weakOnly: true)),
            icon: const Icon(Icons.replay_rounded),
            label: const Text(S.practiceWeak),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () =>
              context.pushReplacement(Routes.practice(deckId, mode.name, limit: limit)),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text(S.practiceNewRound),
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(S.done)),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
        child: Column(children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ]),
      ),
    );
  }
}
