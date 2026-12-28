// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'speech_speed.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tốc độ đang chọn, giữ nguyên cho tới khi tắt app.

@ProviderFor(SpeechSpeedController)
final speechSpeedControllerProvider = SpeechSpeedControllerProvider._();

/// Tốc độ đang chọn, giữ nguyên cho tới khi tắt app.
final class SpeechSpeedControllerProvider
    extends $NotifierProvider<SpeechSpeedController, SpeechSpeed> {
  /// Tốc độ đang chọn, giữ nguyên cho tới khi tắt app.
  SpeechSpeedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'speechSpeedControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$speechSpeedControllerHash();

  @$internal
  @override
  SpeechSpeedController create() => SpeechSpeedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpeechSpeed value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpeechSpeed>(value),
    );
  }
}

String _$speechSpeedControllerHash() =>
    r'ae0d52e7cc5df878ff2971858e9f5579bd4d6dab';

/// Tốc độ đang chọn, giữ nguyên cho tới khi tắt app.

abstract class _$SpeechSpeedController extends $Notifier<SpeechSpeed> {
  SpeechSpeed build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<SpeechSpeed, SpeechSpeed>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SpeechSpeed, SpeechSpeed>,
              SpeechSpeed,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
