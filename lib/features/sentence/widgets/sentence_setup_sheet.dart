import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/strings.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../data/models/sentence.dart';
import '../sentence_session_controller.dart';
import '../sentence_task.dart';

/// Bảng chọn độ khó trước khi luyện câu.
Future<void> showSentenceSetup(BuildContext context, SentenceSkill skill) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _SentenceSetupSheet(skill: skill),
    );

class _SentenceSetupSheet extends ConsumerStatefulWidget {
  const _SentenceSetupSheet({required this.skill});

  final SentenceSkill skill;

  @override
  ConsumerState<_SentenceSetupSheet> createState() => _SentenceSetupSheetState();
}

class _SentenceSetupSheetState extends ConsumerState<_SentenceSetupSheet> {
  SentenceLevel _level = SentenceLevel.auto;

  bool get _translating => widget.skill == SentenceSkill.translate;

  void _start() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(Routes.sentences(widget.skill.name, level: _level.name));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hints = _translating ? S.translateLevelHints : S.listenLevelHints;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_translating ? S.translateSentences : S.listenSentences,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: AsyncValueView(
                value: ref.watch(sentenceCountsProvider(widget.skill)),
                data: (c) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(c.unlocked == 0
                      ? S.noSentencesYet
                      : S.sentenceCounts(c.unlocked, c.due, c.fresh)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final level in SentenceLevel.values)
                ChoiceChip(
                  label: Text(level.label),
                  selected: level == _level,
                  onSelected: (_) => setState(() => _level = level),
                ),
            ]),
            const SizedBox(height: 8),
            Text(hints[_level.index], style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            FilledButton(onPressed: _start, child: const Text(S.startPractice)),
          ],
        ),
      ),
    );
  }
}
