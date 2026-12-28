import '../../core/utils/clock.dart';
import '../db/app_database.dart';
import 'settings_repository.dart';
import 'stats_repository.dart';

/// Một lượt trả lời trong game phản xạ.
class ReflexAnswer {
  const ReflexAnswer({required this.wordId, required this.correct, required this.elapsed});

  final String wordId;
  final bool correct;
  final Duration elapsed;
}

/// Lưu độ nhanh/đúng của từng từ và kỷ lục của game phản xạ.
class ReflexRepository {
  ReflexRepository(
    this._db, {
    required SettingsRepository settings,
    required StatsRepository stats,
    DateTime Function()? clock,
  })  : _settings = settings,
        _stats = stats,
        _now = clock ?? AppClock.now;

  final AppDatabase _db;
  final SettingsRepository _settings;
  final StatsRepository _stats;
  final DateTime Function() _now;

  /// Trả lời đúng lâu hơn mức này thì coi là chưa thành phản xạ.
  static const slowMs = 2500;

  /// Trọng số chọn từ: càng hay sai hoặc càng chậm thì càng dễ gặp lại.
  static double weightOf(WordReflexRow? row) {
    if (row == null) return 2;
    final total = row.correct + row.wrong;
    final errorRate = total == 0 ? 0 : row.wrong / total;
    final slow = row.averageMs > slowMs || row.averageMs == 0;
    return 1 + errorRate * 6 + (slow ? 2 : 0);
  }

  Future<Map<String, double>> weights() async => {
        for (final r in await _db.select(_db.wordReflexes).get()) r.wordId: weightOf(r),
      };

  Future<int> best(String mode) => _settings.reflexBest(mode);

  /// Lưu một ván. Trả về true nếu lập kỷ lục mới.
  Future<bool> saveRound({
    required String mode,
    required int score,
    required List<ReflexAnswer> answers,
    required int minutes,
  }) =>
      _db.transaction(() async {
        final rows = {
          for (final r in await _db.select(_db.wordReflexes).get()) r.wordId: r,
        };
        for (final a in answers) {
          rows[a.wordId] = _apply(rows[a.wordId], a);
        }
        final touched = answers.map((a) => a.wordId).toSet();
        await _db.batch((b) => b.insertAllOnConflictUpdate(
            _db.wordReflexes, [for (final id in touched) rows[id]!]));

        final correct = answers.where((a) => a.correct).length;
        await _stats.add(xp: correct, minutes: correct > 0 ? minutes : 0);

        final isRecord = score > await _settings.reflexBest(mode);
        if (isRecord) await _settings.setReflexBest(mode, score);
        return isRecord;
      });

  WordReflexRow _apply(WordReflexRow? old, ReflexAnswer a) {
    final before = old?.averageMs ?? 0;
    final ms = a.elapsed.inMilliseconds;
    // Trung bình trượt: lần gần đây nặng hơn, nên tiến bộ hiện ra sau vài ván.
    final average = !a.correct
        ? before
        : before == 0
            ? ms
            : (before * 3 + ms) ~/ 4;
    return WordReflexRow(
      wordId: a.wordId,
      correct: (old?.correct ?? 0) + (a.correct ? 1 : 0),
      wrong: (old?.wrong ?? 0) + (a.correct ? 0 : 1),
      averageMs: average,
      lastSeen: _now(),
    );
  }
}
