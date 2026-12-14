import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/strings.dart';
import '../../core/audio/play_audio.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/hanzi_text.dart';
import '../../core/widgets/pinyin_text.dart';
import '../../data/models/custom_deck.dart';
import '../../data/providers.dart';
import '../review/exercises/answer_feedback.dart';
import 'practice_models.dart';
import 'practice_providers.dart';

/// Một bộ từ: chọn cách luyện + danh sách từ kèm mức nhớ.
class DeckDetailScreen extends ConsumerStatefulWidget {
  const DeckDetailScreen({super.key, required this.deckId});
  final String deckId;

  @override
  ConsumerState<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends ConsumerState<DeckDetailScreen> {
  static const _sizes = [10, 20, null]; // null = tất cả
  int? _limit = 10;
  bool _weakOnly = false;

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(S.resetDeckStats),
        content: const Text(S.resetDeckStatsBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.reset)),
        ],
      ),
    );
    if (ok == true) await ref.read(deckRepositoryProvider).resetStats(widget.deckId);
  }

  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(customDeckProvider(widget.deckId));
    final entries = ref.watch(deckEntriesProvider(widget.deckId));
    return Scaffold(
      appBar: AppBar(
        title: Text(deck.value?.title ?? ''),
        actions: [
          PopupMenuButton<void>(
            itemBuilder: (_) => [
              PopupMenuItem(onTap: _reset, child: const Text(S.resetDeckStats)),
            ],
          ),
        ],
      ),
      body: AsyncValueView(
        value: entries,
        data: (list) {
          if (deck.hasValue && deck.value == null) {
            return const Center(child: Text(S.deckNotFound));
          }
          if (list.isEmpty) return const Center(child: Text(S.deckNoWords));
          return _body(context, deck.value, list);
        },
      ),
    );
  }

  Widget _body(BuildContext context, CustomDeck? deck, List<DeckEntry> list) {
    final theme = Theme.of(context);
    final weak = list.where((e) => e.stat.mastery == Mastery.weak).length;
    final pool = _weakOnly ? weak : list.length;
    final count = _limit == null ? pool : (_limit! < pool ? _limit! : pool);
    if (weak == 0 && _weakOnly) _weakOnly = false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (deck != null) ...[
          if (deck.description.isNotEmpty)
            Text(deck.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(S.deckSummary(deck.total, deck.known, deck.weak),
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: deck.progress, minHeight: 8),
          ),
        ],
        const SizedBox(height: 20),
        Text(S.sessionSize, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in _sizes)
            ChoiceChip(
              label: Text(s == null ? S.sizeAll : '$s'),
              selected: _limit == s,
              onSelected: (_) => setState(() => _limit = s),
            ),
          FilterChip(
            label: Text('${S.weakOnly} ($weak)'),
            selected: _weakOnly,
            onSelected: weak == 0 ? null : (v) => setState(() => _weakOnly = v),
          ),
        ]),
        const SizedBox(height: 20),
        Text(S.practiceModes, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          // Ô rộng tối đa 260, cao cố định: điện thoại 2 cột, máy ngang/tablet nhiều cột.
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 260,
            mainAxisExtent: 120,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          children: [
            for (final m in [PracticeMode.mixed, ...PracticeMode.values.where((m) => m != PracticeMode.mixed)])
              _ModeCard(
                mode: m,
                enabled: count >= m.minWords,
                onTap: () => context.push(Routes.practice(
                  widget.deckId,
                  m.name,
                  limit: _limit,
                  weakOnly: _weakOnly,
                )),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Text('${S.wordList} (${list.length})', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Card(
          child: Column(children: [
            for (final (i, e) in list.indexed) ...[
              if (i > 0) const Divider(height: 1),
              _WordRow(entry: e),
            ],
          ]),
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode, required this.enabled, required this.onTap});

  final PracticeMode mode;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlight = mode == PracticeMode.mixed;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Card(
        margin: EdgeInsets.zero,
        color: highlight ? theme.colorScheme.primaryContainer : null,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(mode.icon, color: theme.colorScheme.primary),
                const Spacer(),
                Text(mode.title, style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  enabled ? mode.hint : S.needTwoWords,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WordRow extends ConsumerWidget {
  const _WordRow({required this.entry});
  final DeckEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final w = entry.word;
    final (color, label) = switch (entry.stat.mastery) {
      Mastery.fresh => (theme.colorScheme.outline, S.masteryFresh),
      Mastery.weak => (theme.colorScheme.error, S.masteryWeak),
      Mastery.learning => (Colors.orange, S.masteryLearning),
      Mastery.known => (kCorrectColor, S.masteryKnown),
    };
    return ListTile(
      onTap: () => playAudio(ref, context, text: w.hanzi),
      leading: Tooltip(
        message: label,
        child: CircleAvatar(radius: 6, backgroundColor: color),
      ),
      title: Wrap(
        spacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          HanziText(w.hanzi, size: 22, serif: false),
          PinyinText(w.pinyin, style: theme.textTheme.bodyLarge),
        ],
      ),
      subtitle: Text(w.hanViet.isEmpty ? w.meaningVi : '${w.meaningVi} · ${w.hanViet}'),
      trailing: entry.stat.seen == 0
          ? null
          : Text('${entry.stat.correct}/${entry.stat.seen}', style: theme.textTheme.bodySmall),
    );
  }
}
