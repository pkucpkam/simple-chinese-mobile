import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../app/theme/theme_mode_controller.dart';
import '../daily/daily_plan_controller.dart';
import '../path/path_providers.dart';
import '../profile/profile_providers.dart';
import '../review/review_providers.dart';

/// Đọc lại cài đặt sau khi tiến độ bị thay/gộp từ bên ngoài. Các màn khác theo
/// dõi DB bằng stream nên tự cập nhật.
void reloadSettings(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(themeModeControllerProvider);
  invalidate(selectedLevelProvider);
  invalidate(dailyNewLimitProvider);
  invalidate(reminderControllerProvider);
  invalidate(onboardingDoneProvider);
  invalidate(dailyPlanControllerProvider);
}
