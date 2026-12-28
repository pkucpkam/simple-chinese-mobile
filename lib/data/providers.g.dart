// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'59cce38d45eeaba199eddd097d8e149d66f9f3e1';

@ProviderFor(contentSource)
final contentSourceProvider = ContentSourceProvider._();

final class ContentSourceProvider
    extends $FunctionalProvider<ContentSource, ContentSource, ContentSource>
    with $Provider<ContentSource> {
  ContentSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contentSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contentSourceHash();

  @$internal
  @override
  $ProviderElement<ContentSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ContentSource create(Ref ref) {
    return contentSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContentSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContentSource>(value),
    );
  }
}

String _$contentSourceHash() => r'0ed998e5a77c08b2aa7cff9e22db97a0e4f26abf';

/// Chạy import nội dung một lần khi mở app (nhanh nếu không có gì thay đổi).

@ProviderFor(contentBootstrap)
final contentBootstrapProvider = ContentBootstrapProvider._();

/// Chạy import nội dung một lần khi mở app (nhanh nếu không có gì thay đổi).

final class ContentBootstrapProvider
    extends
        $FunctionalProvider<
          AsyncValue<ImportReport>,
          ImportReport,
          FutureOr<ImportReport>
        >
    with $FutureModifier<ImportReport>, $FutureProvider<ImportReport> {
  /// Chạy import nội dung một lần khi mở app (nhanh nếu không có gì thay đổi).
  ContentBootstrapProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contentBootstrapProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contentBootstrapHash();

  @$internal
  @override
  $FutureProviderElement<ImportReport> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ImportReport> create(Ref ref) {
    return contentBootstrap(ref);
  }
}

String _$contentBootstrapHash() => r'ef8d27b82761b9625ac8cee0ca3cf4c5863fb19f';

@ProviderFor(wordRepository)
final wordRepositoryProvider = WordRepositoryProvider._();

final class WordRepositoryProvider
    extends $FunctionalProvider<WordRepository, WordRepository, WordRepository>
    with $Provider<WordRepository> {
  WordRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wordRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wordRepositoryHash();

  @$internal
  @override
  $ProviderElement<WordRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WordRepository create(Ref ref) {
    return wordRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WordRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WordRepository>(value),
    );
  }
}

String _$wordRepositoryHash() => r'82274b161ea64308b0b1e88e6563b6ea84681015';

@ProviderFor(statsRepository)
final statsRepositoryProvider = StatsRepositoryProvider._();

final class StatsRepositoryProvider
    extends
        $FunctionalProvider<StatsRepository, StatsRepository, StatsRepository>
    with $Provider<StatsRepository> {
  StatsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'statsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$statsRepositoryHash();

  @$internal
  @override
  $ProviderElement<StatsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StatsRepository create(Ref ref) {
    return statsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StatsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StatsRepository>(value),
    );
  }
}

String _$statsRepositoryHash() => r'b7fdbe48b6cee36b0cad75f63eda44a13bdab6f8';

@ProviderFor(lessonRepository)
final lessonRepositoryProvider = LessonRepositoryProvider._();

final class LessonRepositoryProvider
    extends
        $FunctionalProvider<
          LessonRepository,
          LessonRepository,
          LessonRepository
        >
    with $Provider<LessonRepository> {
  LessonRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lessonRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lessonRepositoryHash();

  @$internal
  @override
  $ProviderElement<LessonRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LessonRepository create(Ref ref) {
    return lessonRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LessonRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LessonRepository>(value),
    );
  }
}

String _$lessonRepositoryHash() => r'3042ebebfff2bfd4eb3ad5e43108b2bd83a090e4';

@ProviderFor(strokeRepository)
final strokeRepositoryProvider = StrokeRepositoryProvider._();

final class StrokeRepositoryProvider
    extends
        $FunctionalProvider<
          StrokeRepository,
          StrokeRepository,
          StrokeRepository
        >
    with $Provider<StrokeRepository> {
  StrokeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'strokeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$strokeRepositoryHash();

  @$internal
  @override
  $ProviderElement<StrokeRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StrokeRepository create(Ref ref) {
    return strokeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StrokeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StrokeRepository>(value),
    );
  }
}

String _$strokeRepositoryHash() => r'ba81171146c428051fa394ddce982d07a113f2f1';

@ProviderFor(settingsRepository)
final settingsRepositoryProvider = SettingsRepositoryProvider._();

final class SettingsRepositoryProvider
    extends
        $FunctionalProvider<
          SettingsRepository,
          SettingsRepository,
          SettingsRepository
        >
    with $Provider<SettingsRepository> {
  SettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<SettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SettingsRepository create(Ref ref) {
    return settingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsRepository>(value),
    );
  }
}

String _$settingsRepositoryHash() =>
    r'2de17899c89cd144d3e134172002d79d8b2f2dfd';

@ProviderFor(srsRepository)
final srsRepositoryProvider = SrsRepositoryProvider._();

final class SrsRepositoryProvider
    extends $FunctionalProvider<SrsRepository, SrsRepository, SrsRepository>
    with $Provider<SrsRepository> {
  SrsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'srsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$srsRepositoryHash();

  @$internal
  @override
  $ProviderElement<SrsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SrsRepository create(Ref ref) {
    return srsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SrsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SrsRepository>(value),
    );
  }
}

String _$srsRepositoryHash() => r'e4a78b682e3de1f3702752e64e9e207fc429eb46';

@ProviderFor(sentenceRepository)
final sentenceRepositoryProvider = SentenceRepositoryProvider._();

final class SentenceRepositoryProvider
    extends
        $FunctionalProvider<
          SentenceRepository,
          SentenceRepository,
          SentenceRepository
        >
    with $Provider<SentenceRepository> {
  SentenceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sentenceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sentenceRepositoryHash();

  @$internal
  @override
  $ProviderElement<SentenceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SentenceRepository create(Ref ref) {
    return sentenceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SentenceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SentenceRepository>(value),
    );
  }
}

String _$sentenceRepositoryHash() =>
    r'00acb3b77a2bf5b8de7b16a9c7a947a0c91905ab';

@ProviderFor(reflexRepository)
final reflexRepositoryProvider = ReflexRepositoryProvider._();

final class ReflexRepositoryProvider
    extends
        $FunctionalProvider<
          ReflexRepository,
          ReflexRepository,
          ReflexRepository
        >
    with $Provider<ReflexRepository> {
  ReflexRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reflexRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reflexRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReflexRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReflexRepository create(Ref ref) {
    return reflexRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReflexRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReflexRepository>(value),
    );
  }
}

String _$reflexRepositoryHash() => r'014542bde0e54bbb885b30b95f52a8e43ed65d60';

@ProviderFor(pronunciationRepository)
final pronunciationRepositoryProvider = PronunciationRepositoryProvider._();

final class PronunciationRepositoryProvider
    extends
        $FunctionalProvider<
          PronunciationRepository,
          PronunciationRepository,
          PronunciationRepository
        >
    with $Provider<PronunciationRepository> {
  PronunciationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pronunciationRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pronunciationRepositoryHash();

  @$internal
  @override
  $ProviderElement<PronunciationRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PronunciationRepository create(Ref ref) {
    return pronunciationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PronunciationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PronunciationRepository>(value),
    );
  }
}

String _$pronunciationRepositoryHash() =>
    r'cb45be7f79fae9ec4583584c6c8c8017861837ce';

@ProviderFor(backupRepository)
final backupRepositoryProvider = BackupRepositoryProvider._();

final class BackupRepositoryProvider
    extends
        $FunctionalProvider<
          BackupRepository,
          BackupRepository,
          BackupRepository
        >
    with $Provider<BackupRepository> {
  BackupRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupRepositoryHash();

  @$internal
  @override
  $ProviderElement<BackupRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackupRepository create(Ref ref) {
    return backupRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupRepository>(value),
    );
  }
}

String _$backupRepositoryHash() => r'f32e52eea484ab714269156635c9838758e3bb6b';

@ProviderFor(deckRepository)
final deckRepositoryProvider = DeckRepositoryProvider._();

final class DeckRepositoryProvider
    extends $FunctionalProvider<DeckRepository, DeckRepository, DeckRepository>
    with $Provider<DeckRepository> {
  DeckRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deckRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deckRepositoryHash();

  @$internal
  @override
  $ProviderElement<DeckRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeckRepository create(Ref ref) {
    return deckRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeckRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeckRepository>(value),
    );
  }
}

String _$deckRepositoryHash() => r'70193e462092073826c8da80f5c8db3c5a70c154';

/// Client Firestore; null khi chưa cấu hình (app chạy offline thuần).

@ProviderFor(firestore)
final firestoreProvider = FirestoreProvider._();

/// Client Firestore; null khi chưa cấu hình (app chạy offline thuần).

final class FirestoreProvider
    extends $FunctionalProvider<FirestoreRest?, FirestoreRest?, FirestoreRest?>
    with $Provider<FirestoreRest?> {
  /// Client Firestore; null khi chưa cấu hình (app chạy offline thuần).
  FirestoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'firestoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$firestoreHash();

  @$internal
  @override
  $ProviderElement<FirestoreRest?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FirestoreRest? create(Ref ref) {
    return firestore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FirestoreRest? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FirestoreRest?>(value),
    );
  }
}

String _$firestoreHash() => r'29965f46f00901b5ac9b2fb72c486244b5549b84';

/// Đồng bộ Firestore → DB, chạy nền sau khi import assets xong.
/// null = chưa cấu hình Firebase. Gọi `ref.refresh(remoteSyncProvider.future)`
/// để đồng bộ lại (kéo để làm mới).

@ProviderFor(remoteSync)
final remoteSyncProvider = RemoteSyncProvider._();

/// Đồng bộ Firestore → DB, chạy nền sau khi import assets xong.
/// null = chưa cấu hình Firebase. Gọi `ref.refresh(remoteSyncProvider.future)`
/// để đồng bộ lại (kéo để làm mới).

final class RemoteSyncProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncResult?>,
          SyncResult?,
          FutureOr<SyncResult?>
        >
    with $FutureModifier<SyncResult?>, $FutureProvider<SyncResult?> {
  /// Đồng bộ Firestore → DB, chạy nền sau khi import assets xong.
  /// null = chưa cấu hình Firebase. Gọi `ref.refresh(remoteSyncProvider.future)`
  /// để đồng bộ lại (kéo để làm mới).
  RemoteSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'remoteSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$remoteSyncHash();

  @$internal
  @override
  $FutureProviderElement<SyncResult?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SyncResult?> create(Ref ref) {
    return remoteSync(ref);
  }
}

String _$remoteSyncHash() => r'30c6fd5cd52e5aa7176883745238715c4f077e07';
