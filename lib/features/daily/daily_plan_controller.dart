import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/models/daily_plan.dart';
import '../../data/providers.dart';

part 'daily_plan_controller.g.dart';

/// Tiến độ buổi "Học 10 phút" hôm nay. Phiên nào học xong cũng tự đánh dấu, kể
/// cả khi mở từ chỗ khác, để người học không phải làm lại phần đã làm.
@Riverpod(keepAlive: true)
class DailyPlanController extends _$DailyPlanController {
  @override
  Future<DailyPlan> build() async =>
      (await ref.watch(settingsRepositoryProvider).dailyPlan()).forToday();

  Future<void> complete(DailyStep step) async {
    final settings = ref.read(settingsRepositoryProvider);
    final plan = (await future).forToday().complete(step);
    state = AsyncData(plan);
    await settings.setDailyPlan(plan);
  }
}
