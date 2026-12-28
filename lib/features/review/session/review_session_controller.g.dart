// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_session_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Điều khiển một phiên ôn. autoDispose: mỗi lần mở màn là một phiên mới.

@ProviderFor(ReviewSession)
final reviewSessionProvider = ReviewSessionFamily._();

/// Điều khiển một phiên ôn. autoDispose: mỗi lần mở màn là một phiên mới.
final class ReviewSessionProvider
    extends $AsyncNotifierProvider<ReviewSession, SessionState> {
  /// Điều khiển một phiên ôn. autoDispose: mỗi lần mở màn là một phiên mới.
  ReviewSessionProvider._({
    required ReviewSessionFamily super.from,
    required (SessionMode, {int? limit}) super.argument,
  }) : super(
         retry: null,
         name: r'reviewSessionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reviewSessionHash();

  @override
  String toString() {
    return r'reviewSessionProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  ReviewSession create() => ReviewSession();

  @override
  bool operator ==(Object other) {
    return other is ReviewSessionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reviewSessionHash() => r'b0596c1e5b6b1a704847f3d5e47547d6230884f6';

/// Điều khiển một phiên ôn. autoDispose: mỗi lần mở màn là một phiên mới.

final class ReviewSessionFamily extends $Family
    with
        $ClassFamilyOverride<
          ReviewSession,
          AsyncValue<SessionState>,
          SessionState,
          FutureOr<SessionState>,
          (SessionMode, {int? limit})
        > {
  ReviewSessionFamily._()
    : super(
        retry: null,
        name: r'reviewSessionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Điều khiển một phiên ôn. autoDispose: mỗi lần mở màn là một phiên mới.

  ReviewSessionProvider call(SessionMode mode, {int? limit}) =>
      ReviewSessionProvider._(argument: (mode, limit: limit), from: this);

  @override
  String toString() => r'reviewSessionProvider';
}

/// Điều khiển một phiên ôn. autoDispose: mỗi lần mở màn là một phiên mới.

abstract class _$ReviewSession extends $AsyncNotifier<SessionState> {
  late final _$args = ref.$arg as (SessionMode, {int? limit});
  SessionMode get mode => _$args.$1;
  int? get limit => _$args.limit;

  FutureOr<SessionState> build(SessionMode mode, {int? limit});
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SessionState>, SessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SessionState>, SessionState>,
              AsyncValue<SessionState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, limit: _$args.limit));
  }
}
