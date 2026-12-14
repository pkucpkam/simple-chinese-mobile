import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../data/remote/cloud_backup.dart';
import 'account_controller.dart';

String _when(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)} ${two(t.day)}/${two(t.month)}/${t.year}';
}

/// Mục "Tài khoản & sao lưu mây" ở màn Tôi.
class AccountSection extends ConsumerWidget {
  const AccountSection({super.key, required this.onRestored});

  /// Gọi sau khi khôi phục xong, để màn hình đọc lại cài đặt.
  final VoidCallback onRestored;

  Future<void> _run(BuildContext context, Future<void> Function(ScaffoldMessengerState) f) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await f(messenger);
    } on SignInCanceled {
      // Người dùng tự huỷ: không báo gì.
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _signIn(BuildContext context, WidgetRef ref) => _run(context, (m) async {
        final ctrl = ref.read(accountProvider.notifier);
        final cloud = await ctrl.signIn();
        if (cloud == null) {
          // Chưa có bản nào trên mây → đẩy dữ liệu máy này lên luôn.
          final info = await ctrl.backupNow();
          m.showSnackBar(SnackBar(content: Text(S.backedUp(info.cards))));
          return;
        }
        if (!context.mounted) return;
        await askRestore(context, ref, cloud, onRestored);
      });

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(S.restoreFromCloud),
        content: const Text(S.restoreCloudConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.restore)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, (m) async {
      final n = await ref.read(accountProvider.notifier).restore();
      if (n == null) {
        m.showSnackBar(const SnackBar(content: Text(S.noCloudBackup)));
      } else {
        onRestored();
        m.showSnackBar(SnackBar(content: Text(S.imported(n))));
      }
    });
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(S.signOut),
        content: const Text(S.signOutConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.signOut)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(context, (_) => ref.read(accountProvider.notifier).signOut());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(accountProvider).value;
    if (s == null) return const SizedBox(height: 48);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final busy = s.busy;

    if (!s.signedIn) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(S.cloudHint, style: muted),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: busy ? null : () => _signIn(context, ref),
            icon: busy
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.login_rounded),
            label: const Text(S.signInGoogle),
          ),
        ),
      ]);
    }

    final session = s.session!;
    final last = s.lastBackup;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(
          child: Text((session.displayName.isNotEmpty ? session.displayName : session.email)
              .characters
              .first
              .toUpperCase()),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (session.displayName.isNotEmpty)
              Text(session.displayName, style: theme.textTheme.titleSmall),
            Text(session.email, style: muted, overflow: TextOverflow.ellipsis),
          ]),
        ),
        if (busy)
          const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Icon(Icons.cloud_done_rounded, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            last == null ? S.neverBackedUp : S.lastBackupAt(_when(last.savedAt), last.cards),
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ]),
      const SizedBox(height: 4),
      Text(S.autoBackupOn, style: muted),
      if (s.awaitingChoice) ...[
        const SizedBox(height: 6),
        Text(S.awaitingChoice,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
      ],
      if (s.error != null) ...[
        const SizedBox(height: 6),
        Text(S.autoBackupError(s.error!),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
      ],
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.tonalIcon(
          onPressed: busy
              ? null
              : () => _run(context, (m) async {
                    final info = await ref.read(accountProvider.notifier).backupNow();
                    m.showSnackBar(SnackBar(content: Text(S.backedUp(info.cards))));
                  }),
          icon: const Icon(Icons.cloud_upload_rounded),
          label: const Text(S.backupNow),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => _restore(context, ref),
          icon: const Icon(Icons.cloud_download_rounded),
          label: const Text(S.restoreFromCloud),
        ),
        TextButton(
          onPressed: busy ? null : () => _signOut(context, ref),
          child: const Text(S.signOut),
        ),
      ]),
    ]);
  }
}

/// Hỏi khôi phục bản trên mây ngay sau khi đăng nhập. Không cho bấm ra ngoài
/// để đóng: phải chọn rõ một trong hai.
Future<void> askRestore(
  BuildContext context,
  WidgetRef ref,
  CloudBackupInfo cloud,
  VoidCallback onRestored,
) async {
  final restore = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text(S.cloudFoundTitle),
        content: Text(S.cloudFoundBody(_when(cloud.savedAt), cloud.cards)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.keepLocal)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.restore)),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  final ctrl = ref.read(accountProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  if (restore == true) {
    try {
      final n = await ctrl.restore();
      if (n != null) {
        onRestored();
        messenger.showSnackBar(SnackBar(content: Text(S.imported(n))));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  } else {
    await ctrl.keepLocal();
  }
}
