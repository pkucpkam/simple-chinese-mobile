import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/strings.dart';
import '../../core/widgets/async_value_view.dart';
import '../../data/models/custom_deck.dart';
import '../../data/providers.dart';
import 'practice_providers.dart';

/// Danh sách bộ từ tự tạo. Kéo xuống để đồng bộ lại từ Firestore.
class DecksScreen extends ConsumerWidget {
  const DecksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(customDecksProvider);
    Future<void> refresh() async {
      try {
        ref.invalidate(remoteSyncProvider);
        await ref.read(remoteSyncProvider.future);
      } catch (_) {
        // Lỗi đã hiện trong thẻ trạng thái.
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(S.myDecks),
        actions: [
          IconButton(
            tooltip: S.syncNow,
            onPressed: refresh,
            icon: const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: AsyncValueView(
          value: decks,
          data: (list) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              const _SyncStatus(),
              const SizedBox(height: 12),
              if (list.isEmpty) const _Empty(),
              for (final d in list) _DeckCard(deck: d),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncStatus extends ConsumerWidget {
  const _SyncStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sync = ref.watch(remoteSyncProvider);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    if (sync.isLoading) {
      return Row(children: [
        const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 8),
        Text(S.syncing, style: muted),
      ]);
    }
    if (sync.hasError) {
      return Card(
        color: theme.colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(S.syncFailed(sync.error!),
              style: TextStyle(color: theme.colorScheme.onErrorContainer)),
        ),
      );
    }
    final result = sync.value;
    if (result == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Icon(Icons.cloud_off_rounded, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            const Expanded(child: Text(S.syncNotConfigured)),
          ]),
        ),
      );
    }
    final t = TimeOfDay.fromDateTime(result.at).format(context);
    return Text(S.syncedAt(t), style: muted);
  }
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({required this.deck});
  final CustomDeck deck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.deck(deck.id)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(deck.title, style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ]),
                if (deck.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(deck.description, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: deck.progress, minHeight: 8),
                ),
                const SizedBox(height: 8),
                Text(S.deckSummary(deck.total, deck.known, deck.weak),
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(children: [
        Icon(Icons.collections_bookmark_outlined, size: 64, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(S.decksEmptyTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(S.decksEmptyBody, textAlign: TextAlign.center),
      ]),
    );
  }
}
