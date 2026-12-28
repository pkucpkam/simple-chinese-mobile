import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/async_value_view.dart';
import '../../data/models/daily_plan.dart';
import '../../data/models/sentence.dart';
import '../review/review_providers.dart';
import '../review/session/session_builder.dart';
import 'daily_plan_controller.dart';

/// Buổi học ngắn mỗi ngày: danh sách phần cần làm, nút lớn luôn mở phần tiếp
/// theo nên không phải nghĩ xem học gì.
class DailyScreen extends ConsumerWidget {
  const DailyScreen({super.key});

  static const _maxCards = 15;
  static const _translateCount = 6;
  static const _listenCount = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Không còn thẻ đến hạn thì phần ôn từ coi như xong, không bắt mở màn trống.
    final stats = ref.watch(deckStatsProvider).value;
    final noCards = stats != null && stats.due + stats.newAvailable == 0;
    return Scaffold(
      appBar: AppBar(title: const Text(S.dailyTitle)),
      body: AsyncValueView(
        value: ref.watch(dailyPlanControllerProvider),
        data: (saved) {
          final done = {...saved.forToday().done, if (noCards) DailyStep.words};
          final next = DailyStep.values.where((s) => !done.contains(s)).firstOrNull;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(next == null ? S.dailyDone : S.dailyIntro, style: theme.textTheme.titleMedium),
              if (next == null) const Text(S.dailyDoneBody),
              const SizedBox(height: 16),
              for (final step in DailyStep.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StepTile(
                    step: step,
                    done: done.contains(step),
                    hint: step == DailyStep.words && noCards ? S.dailyWordsNone : _hint(step),
                    onTap: () => _open(context, step),
                  ),
                ),
              const SizedBox(height: 12),
              if (next != null)
                FilledButton(
                  onPressed: () => _open(context, next),
                  child: Text(done.isEmpty ? S.dailyStart : S.dailyNext(_title(next))),
                ),
            ],
          );
        },
      ),
    );
  }

  void _open(BuildContext context, DailyStep step) => context.push(switch (step) {
        DailyStep.words => Routes.session(SessionMode.mixed.name, limit: _maxCards),
        DailyStep.translate =>
          Routes.sentences(SentenceSkill.translate.name, size: _translateCount),
        DailyStep.listen => Routes.sentences(SentenceSkill.listen.name, size: _listenCount),
        DailyStep.reflex => Routes.reflex,
      });

  static String _title(DailyStep step) => switch (step) {
        DailyStep.words => S.dailyWords,
        DailyStep.translate => S.translateSentences,
        DailyStep.listen => S.listenSentences,
        DailyStep.reflex => S.reflexGame,
      };

  static String _hint(DailyStep step) => switch (step) {
        DailyStep.words => S.dailyWordsHint,
        DailyStep.translate => S.dailyTranslateHint,
        DailyStep.listen => S.dailyListenHint,
        DailyStep.reflex => S.dailyReflexHint,
      };
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.step,
    required this.done,
    required this.hint,
    required this.onTap,
  });

  final DailyStep step;
  final bool done;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        leading: Icon(
          done ? Icons.check_circle_rounded : Icons.circle_outlined,
          color: done ? AppColors.correct : scheme.outline,
        ),
        title: Text(DailyScreen._title(step), style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(hint),
      ),
    );
  }
}
