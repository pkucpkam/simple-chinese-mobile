// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sentence_session_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.

@ProviderFor(SentenceSession)
final sentenceSessionProvider = SentenceSessionFamily._();

/// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.
final class SentenceSessionProvider
    extends $AsyncNotifierProvider<SentenceSession, SentenceSessionState> {
  /// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.
  SentenceSessionProvider._({
    required SentenceSessionFamily super.from,
    required (SentenceSkill, {SentenceLevel level, int size}) super.argument,
  }) : super(
         retry: null,
         name: r'sentenceSessionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sentenceSessionHash();

  @override
  String toString() {
    return r'sentenceSessionProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  SentenceSession create() => SentenceSession();

  @override
  bool operator ==(Object other) {
    return other is SentenceSessionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sentenceSessionHash() => r'a33b997a3ec3db1ce89d11c19100a7148030af50';

/// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.

final class SentenceSessionFamily extends $Family
    with
        $ClassFamilyOverride<
          SentenceSession,
          AsyncValue<SentenceSessionState>,
          SentenceSessionState,
          FutureOr<SentenceSessionState>,
          (SentenceSkill, {SentenceLevel level, int size})
        > {
  SentenceSessionFamily._()
    : super(
        retry: null,
        name: r'sentenceSessionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.

  SentenceSessionProvider call(
    SentenceSkill skill, {
    required SentenceLevel level,
    required int size,
  }) => SentenceSessionProvider._(
    argument: (skill, level: level, size: size),
    from: this,
  );

  @override
  String toString() => r'sentenceSessionProvider';
}

/// Điều khiển một lượt luyện câu. autoDispose: mỗi lần mở màn là lượt mới.

abstract class _$SentenceSession extends $AsyncNotifier<SentenceSessionState> {
  late final _$args =
      ref.$arg as (SentenceSkill, {SentenceLevel level, int size});
  SentenceSkill get skill => _$args.$1;
  SentenceLevel get level => _$args.level;
  int get size => _$args.size;

  FutureOr<SentenceSessionState> build(
    SentenceSkill skill, {
    required SentenceLevel level,
    required int size,
  });
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<SentenceSessionState>, SentenceSessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<SentenceSessionState>,
                SentenceSessionState
              >,
              AsyncValue<SentenceSessionState>,
              Object?,
              Object?
            >;
    element.handleCreate(
      ref,
      () => build(_$args.$1, level: _$args.level, size: _$args.size),
    );
  }
}

/// Số câu đã mở / đến hạn, cho màn chọn cách luyện.

@ProviderFor(sentenceCounts)
final sentenceCountsProvider = SentenceCountsFamily._();

/// Số câu đã mở / đến hạn, cho màn chọn cách luyện.

final class SentenceCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<SentenceCounts>,
          SentenceCounts,
          FutureOr<SentenceCounts>
        >
    with $FutureModifier<SentenceCounts>, $FutureProvider<SentenceCounts> {
  /// Số câu đã mở / đến hạn, cho màn chọn cách luyện.
  SentenceCountsProvider._({
    required SentenceCountsFamily super.from,
    required SentenceSkill super.argument,
  }) : super(
         retry: null,
         name: r'sentenceCountsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sentenceCountsHash();

  @override
  String toString() {
    return r'sentenceCountsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SentenceCounts> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SentenceCounts> create(Ref ref) {
    final argument = this.argument as SentenceSkill;
    return sentenceCounts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SentenceCountsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sentenceCountsHash() => r'52c449302f587c3c26796f6bd71a56c74ee15c78';

/// Số câu đã mở / đến hạn, cho màn chọn cách luyện.

final class SentenceCountsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SentenceCounts>, SentenceSkill> {
  SentenceCountsFamily._()
    : super(
        retry: null,
        name: r'sentenceCountsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Số câu đã mở / đến hạn, cho màn chọn cách luyện.

  SentenceCountsProvider call(SentenceSkill skill) =>
      SentenceCountsProvider._(argument: skill, from: this);

  @override
  String toString() => r'sentenceCountsProvider';
}
