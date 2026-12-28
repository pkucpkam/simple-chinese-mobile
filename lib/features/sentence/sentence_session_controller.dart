import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/models/daily_plan.dart';
import '../../data/models/sentence.dart';
import '../../data/providers.dart';
import '../../data/repositories/srs_repository.dart';
import '../../data/srs/srs_scheduler.dart';
import '../daily/daily_plan_controller.dart';
import 'sentence_task.dart';

part 'sentence_session_controller.g.dart';

class SentenceSessionState {
  const SentenceSessionState({
    required this.tasks,
    required this.startedAt,
    this.index = 0,
    this.answered = 0,
    this.correct = 0,
    this.xp = 0,
    this.missed = const {},
  });

  final List<SentenceTask> tasks;
  final DateTime startedAt;
  final int index;
  final int answered;
  final int correct;
  final int xp;

  /// Các câu đã sai trong lượt, hiện lại ở phần tổng kết.
  final Set<Sentence> missed;

  bool get isEmpty => tasks.isEmpty;
  bool get finished => index >= tasks.length;
  bool get running => !isEmpty && !finished;
  double get progress => isEmpty ? 0 : index / tasks.length;
  double get accuracy => answered == 0 ? 0 : correct / answered;

  SentenceSessionState copyWith({
    List<SentenceTask>? tasks,
    int? index,
    int? answered,
    int? correct,
    int? xp,
    Set<Sentence>? missed,
  }) =>
      SentenceSessionState(
        tasks: tasks ?? this.tasks,
        startedAt: startedAt,
        index: index ?? this.index,
        answered: answered ?? this.answered,
        correct: correct ?? this.correct,
        xp: xp ?? this.xp,
        missed: missed ?? this.missed,
      );
}

/// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.
@riverpod
class SentenceSession extends _$SentenceSession {
  late SentenceTaskBuilder _builder;

  @override
  Future<SentenceSessionState> build(
    SentenceSkill skill, {
    required SentenceLevel level,
    required int size,
  }) async {
    final data = await ref.watch(sentenceRepositoryProvider).session(skill, size: size);
    _builder = SentenceTaskBuilder(pool: data.pool, words: data.words);
    return SentenceSessionState(
      tasks: [for (final item in data.items) _builder.build(item, level)],
      startedAt: DateTime.now(),
    );
  }

  /// Ghi kết quả câu hiện tại rồi sang câu sau. Câu sai lần đầu được làm lại ở
  /// cuối lượt bằng dạng dễ nhất.
  Future<void> submit(SentenceTask task, {required bool correct, required Duration elapsed}) async {
    final repository = ref.read(sentenceRepositoryProvider);
    final stats = ref.read(srsRepositoryProvider);
    final plan = ref.read(dailyPlanControllerProvider.notifier);
    final rating = !correct
        ? Rating.again
        : elapsed > task.slowAfter
            ? Rating.hard
            : Rating.good;
    final updated = await repository.record(task.item, rating);
    if (!ref.mounted) return;

    final s = state.requireValue;
    final firstMiss = !correct && !s.missed.contains(task.sentence);
    final next = s.copyWith(
      index: s.index + 1,
      answered: s.answered + 1,
      correct: s.correct + (correct ? 1 : 0),
      xp: s.xp + SrsRepository.xpFor(rating),
      missed: correct ? s.missed : {...s.missed, task.sentence},
      tasks: [...s.tasks, if (firstMiss) _builder.build(updated, SentenceLevel.easy)],
    );
    state = AsyncData(next);
    if (next.finished) {
      final seconds = DateTime.now().difference(next.startedAt).inSeconds;
      await stats.addStudyMinutes((seconds / 60).ceil());
      await plan.complete(switch (skill) {
        SentenceSkill.translate => DailyStep.translate,
        SentenceSkill.listen => DailyStep.listen,
      });
    }
  }
}

/// Số câu đã mở / đến hạn, cho màn chọn cách luyện.
@riverpod
Future<SentenceCounts> sentenceCounts(Ref ref, SentenceSkill skill) =>
    ref.watch(sentenceRepositoryProvider).counts(skill);
