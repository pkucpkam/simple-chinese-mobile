import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/strings.dart';
import '../../core/widgets/async_value_view.dart';
import '../path/path_providers.dart';

/// Chọn hội thoại để đóng vai: các bài đã mở của từng cấp.
class ShadowingListScreen extends ConsumerStatefulWidget {
  const ShadowingListScreen({super.key});

  @override
  ConsumerState<ShadowingListScreen> createState() => _ShadowingListScreenState();
}

class _ShadowingListScreenState extends ConsumerState<ShadowingListScreen> {
  /// Null = theo cấp đang chọn ở tab Học. Đổi ở đây không ảnh hưởng tab Học.
  int? _level;

  @override
  Widget build(BuildContext context) {
    final level = _level ?? ref.watch(selectedLevelProvider).value ?? 1;
    final levels = ref.watch(availableLevelsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text(S.shadowing)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(spacing: 8, children: [
            for (final l in levels)
              ChoiceChip(
                label: Text(S.levelName(l)),
                selected: l == level,
                onSelected: (_) => setState(() => _level = l),
              ),
          ]),
        ),
        Expanded(
          child: AsyncValueView(
            value: ref.watch(lessonPathProvider(level)),
            data: (nodes) {
              final unlocked = nodes.where((n) => n.unlocked).toList();
              if (unlocked.isEmpty) return const Center(child: Text(S.shadowingEmpty));
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                itemCount: unlocked.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final lesson = unlocked[i].lesson;
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      title: Text('${S.lessonNumber(lesson.order)} · ${lesson.title}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(lesson.subtitle),
                      trailing: const Icon(Icons.record_voice_over_rounded),
                      onTap: () => context.push(Routes.shadowingLesson(lesson.id)),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
