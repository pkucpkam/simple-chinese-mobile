import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/strings.dart';
import '../../data/models/daily_plan.dart';
import 'daily_plan_controller.dart';

/// Nút lớn mở buổi "Học 10 phút" ở đầu tab Ôn tập.
class DailyEntry extends ConsumerWidget {
  const DailyEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final done = ref.watch(dailyPlanControllerProvider).value?.forToday().done.length ?? 0;
    return Card(
      color: scheme.primary,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => context.push(Routes.daily),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        iconColor: scheme.onPrimary,
        textColor: scheme.onPrimary,
        leading: const Icon(Icons.rocket_launch_rounded, size: 32),
        title: const Text(S.dailyTitle,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        subtitle: Text(done == 0 ? S.dailyHint : S.dailyProgress(done, DailyStep.values.length)),
        trailing: Icon(done == DailyStep.values.length
            ? Icons.check_circle_rounded
            : Icons.arrow_forward_rounded),
      ),
    );
  }
}
