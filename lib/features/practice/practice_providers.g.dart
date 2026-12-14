// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'practice_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(customDecks)
final customDecksProvider = CustomDecksProvider._();

final class CustomDecksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CustomDeck>>,
          List<CustomDeck>,
          Stream<List<CustomDeck>>
        >
    with $FutureModifier<List<CustomDeck>>, $StreamProvider<List<CustomDeck>> {
  CustomDecksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'customDecksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$customDecksHash();

  @$internal
  @override
  $StreamProviderElement<List<CustomDeck>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<CustomDeck>> create(Ref ref) {
    return customDecks(ref);
  }
}

String _$customDecksHash() => r'051d51d6e2959a78515271cd913af1b6fad913b1';

@ProviderFor(customDeck)
final customDeckProvider = CustomDeckFamily._();

final class CustomDeckProvider
    extends
        $FunctionalProvider<
          AsyncValue<CustomDeck?>,
          CustomDeck?,
          Stream<CustomDeck?>
        >
    with $FutureModifier<CustomDeck?>, $StreamProvider<CustomDeck?> {
  CustomDeckProvider._({
    required CustomDeckFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'customDeckProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$customDeckHash();

  @override
  String toString() {
    return r'customDeckProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<CustomDeck?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<CustomDeck?> create(Ref ref) {
    final argument = this.argument as String;
    return customDeck(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CustomDeckProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$customDeckHash() => r'0eed9d8e2871ddbd8e4c8c551f28751e84be9848';

final class CustomDeckFamily extends $Family
    with $FunctionalFamilyOverride<Stream<CustomDeck?>, String> {
  CustomDeckFamily._()
    : super(
        retry: null,
        name: r'customDeckProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CustomDeckProvider call(String id) =>
      CustomDeckProvider._(argument: id, from: this);

  @override
  String toString() => r'customDeckProvider';
}

@ProviderFor(deckEntries)
final deckEntriesProvider = DeckEntriesFamily._();

final class DeckEntriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DeckEntry>>,
          List<DeckEntry>,
          Stream<List<DeckEntry>>
        >
    with $FutureModifier<List<DeckEntry>>, $StreamProvider<List<DeckEntry>> {
  DeckEntriesProvider._({
    required DeckEntriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'deckEntriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$deckEntriesHash();

  @override
  String toString() {
    return r'deckEntriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<DeckEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DeckEntry>> create(Ref ref) {
    final argument = this.argument as String;
    return deckEntries(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DeckEntriesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$deckEntriesHash() => r'ecb6304ba0573d1f02840c3237c4a4bda2e08d1a';

final class DeckEntriesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<DeckEntry>>, String> {
  DeckEntriesFamily._()
    : super(
        retry: null,
        name: r'deckEntriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  DeckEntriesProvider call(String deckId) =>
      DeckEntriesProvider._(argument: deckId, from: this);

  @override
  String toString() => r'deckEntriesProvider';
}

/// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.

@ProviderFor(PracticeSession)
final practiceSessionProvider = PracticeSessionFamily._();

/// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.
final class PracticeSessionProvider
    extends $AsyncNotifierProvider<PracticeSession, PracticeState> {
  /// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.
  PracticeSessionProvider._({
    required PracticeSessionFamily super.from,
    required (String, PracticeMode, {int? limit, bool weakOnly}) super.argument,
  }) : super(
         retry: null,
         name: r'practiceSessionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$practiceSessionHash();

  @override
  String toString() {
    return r'practiceSessionProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  PracticeSession create() => PracticeSession();

  @override
  bool operator ==(Object other) {
    return other is PracticeSessionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$practiceSessionHash() => r'de78c8f7feb5fa8cbf17d6725863804c6632b365';

/// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.

final class PracticeSessionFamily extends $Family
    with
        $ClassFamilyOverride<
          PracticeSession,
          AsyncValue<PracticeState>,
          PracticeState,
          FutureOr<PracticeState>,
          (String, PracticeMode, {int? limit, bool weakOnly})
        > {
  PracticeSessionFamily._()
    : super(
        retry: null,
        name: r'practiceSessionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.

  PracticeSessionProvider call(
    String deckId,
    PracticeMode mode, {
    int? limit,
    bool weakOnly = false,
  }) => PracticeSessionProvider._(
    argument: (deckId, mode, limit: limit, weakOnly: weakOnly),
    from: this,
  );

  @override
  String toString() => r'practiceSessionProvider';
}

/// Điều khiển một lượt luyện bộ từ. autoDispose: mỗi lần mở màn là lượt mới.

abstract class _$PracticeSession extends $AsyncNotifier<PracticeState> {
  late final _$args =
      ref.$arg as (String, PracticeMode, {int? limit, bool weakOnly});
  String get deckId => _$args.$1;
  PracticeMode get mode => _$args.$2;
  int? get limit => _$args.limit;
  bool get weakOnly => _$args.weakOnly;

  FutureOr<PracticeState> build(
    String deckId,
    PracticeMode mode, {
    int? limit,
    bool weakOnly = false,
  });
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PracticeState>, PracticeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PracticeState>, PracticeState>,
              AsyncValue<PracticeState>,
              Object?,
              Object?
            >;
    element.handleCreate(
      ref,
      () => build(
        _$args.$1,
        _$args.$2,
        limit: _$args.limit,
        weakOnly: _$args.weakOnly,
      ),
    );
  }
}
