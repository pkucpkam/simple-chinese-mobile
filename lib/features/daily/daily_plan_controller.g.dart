// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_plan_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tiến độ buổi "Học 10 phút" hôm nay. Phiên nào học xong cũng tự đánh dấu, kể
/// cả khi mở từ chỗ khác, để người học không phải làm lại phần đã làm.

@ProviderFor(DailyPlanController)
final dailyPlanControllerProvider = DailyPlanControllerProvider._();

/// Tiến độ buổi "Học 10 phút" hôm nay. Phiên nào học xong cũng tự đánh dấu, kể
/// cả khi mở từ chỗ khác, để người học không phải làm lại phần đã làm.
final class DailyPlanControllerProvider
    extends $AsyncNotifierProvider<DailyPlanController, DailyPlan> {
  /// Tiến độ buổi "Học 10 phút" hôm nay. Phiên nào học xong cũng tự đánh dấu, kể
  /// cả khi mở từ chỗ khác, để người học không phải làm lại phần đã làm.
  DailyPlanControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyPlanControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyPlanControllerHash();

  @$internal
  @override
  DailyPlanController create() => DailyPlanController();
}

String _$dailyPlanControllerHash() =>
    r'b8303a10775a228b4a7029d8c841528dabbae8bd';

/// Tiến độ buổi "Học 10 phút" hôm nay. Phiên nào học xong cũng tự đánh dấu, kể
/// cả khi mở từ chỗ khác, để người học không phải làm lại phần đã làm.

abstract class _$DailyPlanController extends $AsyncNotifier<DailyPlan> {
  FutureOr<DailyPlan> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DailyPlan>, DailyPlan>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DailyPlan>, DailyPlan>,
              AsyncValue<DailyPlan>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
