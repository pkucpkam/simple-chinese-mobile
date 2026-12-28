import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/hanzi_text.dart';
import '../../core/widgets/session_scaffold.dart';
import '../../data/models/sentence.dart';
import 'sentence_session_controller.dart';
import 'sentence_task.dart';
import 'widgets/sentence_exercise_view.dart';

/// Màn chạy một lượt dịch câu hoặc nghe câu.
class SentenceSessionScreen extends ConsumerWidget {
  const SentenceSessionScreen({
    super.key,
    required this.skill,
    this.level = SentenceLevel.auto,
    this.size = defaultSize,
  });

  static const defaultSize = 10;

  final SentenceSkill skill;
  final SentenceLevel level;
  final int size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = sentenceSessionProvider(skill, level: level, size: size);
    final session = ref.watch(provider);
    final s = session.value;
    final running = s != null && s.running;

    return SessionScaffold(
      title: skill == SentenceSkill.translate ? S.translateSentences : S.listenSentences,
      running: running,
      progress: s?.progress,
      counter: running ? '${s.index + 1}/${s.tasks.length}' : null,
      body: AsyncValueView(
        value: session,
        onRetry: () => ref.invalidate(provider),
        data: (s) {
          if (s.isEmpty) return const NothingToPractice(message: S.noSentencesYet);
          if (s.finished) {
            return _Summary(state: s, onAgain: () => ref.invalidate(provider));
          }
          final task = s.tasks[s.index];
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: SentenceExerciseView(
              key: ValueKey((s.startedAt, s.index)),
              task: task,
              onDone: ({required correct, required elapsed}) => ref
                  .read(provider.notifier)
                  .submit(task, correct: correct, elapsed: elapsed)
                  .catchError((Object e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                }
              }),
            ),
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state, required this.onAgain});

  final SentenceSessionState state;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => SessionSummary(
        title: S.practiceDone,
        stats: [
          (S.answered, '${state.answered}', Icons.translate_rounded),
          (S.accuracy, '${(state.accuracy * 100).round()}%', Icons.track_changes_rounded),
          (S.xpEarned, '+${state.xp}', Icons.bolt_rounded),
        ],
        details: [
          if (state.missed.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(S.missedSentences, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(children: [
                for (final sentence in state.missed)
                  ListTile(
                    title: HanziText(sentence.hanzi, size: 20, serif: false),
                    subtitle: Text(sentence.vi),
                  ),
              ]),
            ),
          ],
        ],
        onAgain: onAgain,
      );
}
