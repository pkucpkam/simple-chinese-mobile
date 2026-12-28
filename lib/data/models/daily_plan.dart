import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';

/// Các phần của buổi "Học 10 phút", theo thứ tự làm.
enum DailyStep { words, translate, listen, reflex }

/// Những phần đã xong trong một ngày. Sang ngày khác thì coi như chưa làm gì.
class DailyPlan {
  const DailyPlan({required this.date, this.done = const {}});

  factory DailyPlan.today() => DailyPlan(date: dayKey(AppClock.now()));

  /// Đọc dạng "2026-12-28|words,translate"; hỏng hoặc trống thì trả về hôm nay.
  factory DailyPlan.parse(String? raw) {
    final parts = (raw ?? '').split('|');
    if (parts.length != 2) return DailyPlan.today();
    final names = parts[1].split(',');
    return DailyPlan(
      date: parts[0],
      done: {
        for (final step in DailyStep.values)
          if (names.contains(step.name)) step,
      },
    );
  }

  final String date;
  final Set<DailyStep> done;

  String encode() => '$date|${done.map((s) => s.name).join(',')}';

  /// Bỏ kết quả cũ khi đã qua ngày mới.
  DailyPlan forToday() => date == dayKey(AppClock.now()) ? this : DailyPlan.today();

  DailyPlan complete(DailyStep step) => DailyPlan(date: date, done: {...done, step});

  /// Gộp hai máy: cùng ngày thì lấy hợp, khác ngày thì lấy ngày mới hơn.
  DailyPlan merge(DailyPlan other) {
    final byDate = date.compareTo(other.date);
    if (byDate != 0) return byDate > 0 ? this : other;
    return DailyPlan(
      date: date,
      done: DailyStep.values.where((s) => done.contains(s) || other.done.contains(s)).toSet(),
    );
  }
}
