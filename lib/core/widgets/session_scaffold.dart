import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../app/strings.dart';
import '../../app/theme/app_theme.dart';

/// Khung chung cho màn luyện tập: nút đóng, thanh tiến độ, hỏi lại khi thoát
/// giữa chừng.
class SessionScaffold extends StatelessWidget {
  const SessionScaffold({
    super.key,
    required this.title,
    required this.body,
    required this.running,
    this.progress,
    this.counter,
  });

  final String title;
  final Widget body;

  /// Đang học dở: hiện tiến độ và hỏi lại trước khi thoát.
  final bool running;
  final double? progress;
  final String? counter;

  @override
  Widget build(BuildContext context) {
    final showProgress = running && progress != null;
    return PopScope(
      canPop: !running,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit(context) && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          titleSpacing: 0,
          title: showProgress
              ? TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 300),
                  builder: (_, v, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: v, minHeight: 10),
                  ),
                )
              : Text(title),
          actions: [
            if (running && counter != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(child: Text(counter!)),
              ),
          ],
        ),
        body: body,
      ),
    );
  }

  Future<bool> _confirmQuit(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(S.quitPracticeTitle),
          content: const Text(S.quitPracticeBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.stay)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.quit)),
          ],
        ),
      ) ??
      false;
}

/// Màn tổng kết chung: cúp, vài con số, phần riêng của từng dạng và nút bấm.
class SessionSummary extends StatelessWidget {
  const SessionSummary({
    super.key,
    required this.title,
    required this.stats,
    this.details = const [],
    this.onAgain,
  });

  final String title;

  /// (nhãn, giá trị, icon).
  final List<(String, String, IconData)> stats;
  final List<Widget> details;
  final VoidCallback? onAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.emoji_events_rounded, size: 80, color: AppColors.secondary)
            .animate()
            .scale(duration: 400.ms, curve: Curves.elasticOut),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 24),
        Row(
          spacing: 8,
          children: [
            for (final (label, value, icon) in stats)
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                    child: Column(children: [
                      Icon(icon, color: theme.colorScheme.primary),
                      const SizedBox(height: 8),
                      Text(value, style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                      Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
                    ]),
                  ),
                ),
              ),
          ],
        ),
        ...details,
        const SizedBox(height: 24),
        if (onAgain != null) ...[
          OutlinedButton.icon(
            onPressed: onAgain,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(S.practiceAgain),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(S.done)),
      ],
    );
  }
}

/// Màn trống khi chưa đủ từ/câu để luyện.
class NothingToPractice extends StatelessWidget {
  const NothingToPractice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_open_rounded, size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(S.done)),
        ]),
      ),
    );
  }
}
