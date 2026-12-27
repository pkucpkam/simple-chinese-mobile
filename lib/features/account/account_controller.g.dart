// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(authStore)
final authStoreProvider = AuthStoreProvider._();

final class AuthStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<AuthStore>,
          AuthStore,
          FutureOr<AuthStore>
        >
    with $FutureModifier<AuthStore>, $FutureProvider<AuthStore> {
  AuthStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authStoreHash();

  @$internal
  @override
  $FutureProviderElement<AuthStore> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<AuthStore> create(Ref ref) {
    return authStore(ref);
  }
}

String _$authStoreHash() => r'1f58151cc28cc999709c9632aaf4dd1408808081';

@ProviderFor(googleIdTokenSource)
final googleIdTokenSourceProvider = GoogleIdTokenSourceProvider._();

final class GoogleIdTokenSourceProvider
    extends
        $FunctionalProvider<
          GoogleIdTokenSource,
          GoogleIdTokenSource,
          GoogleIdTokenSource
        >
    with $Provider<GoogleIdTokenSource> {
  GoogleIdTokenSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'googleIdTokenSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$googleIdTokenSourceHash();

  @$internal
  @override
  $ProviderElement<GoogleIdTokenSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GoogleIdTokenSource create(Ref ref) {
    return googleIdTokenSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoogleIdTokenSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoogleIdTokenSource>(value),
    );
  }
}

String _$googleIdTokenSourceHash() =>
    r'87a64a7a805ba1bef325f911090a9b6e16ad2730';

@ProviderFor(firebaseAuth)
final firebaseAuthProvider = FirebaseAuthProvider._();

final class FirebaseAuthProvider
    extends
        $FunctionalProvider<
          FirebaseAuthRest,
          FirebaseAuthRest,
          FirebaseAuthRest
        >
    with $Provider<FirebaseAuthRest> {
  FirebaseAuthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'firebaseAuthProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$firebaseAuthHash();

  @$internal
  @override
  $ProviderElement<FirebaseAuthRest> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FirebaseAuthRest create(Ref ref) {
    return firebaseAuth(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FirebaseAuthRest value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FirebaseAuthRest>(value),
    );
  }
}

String _$firebaseAuthHash() => r'271c34c6ddb86f6fc04892e9ce0da7277a38a68d';

/// null khi bản build chưa cấu hình Firebase.

@ProviderFor(cloudBackup)
final cloudBackupProvider = CloudBackupProvider._();

/// null khi bản build chưa cấu hình Firebase.

final class CloudBackupProvider
    extends $FunctionalProvider<CloudBackup?, CloudBackup?, CloudBackup?>
    with $Provider<CloudBackup?> {
  /// null khi bản build chưa cấu hình Firebase.
  CloudBackupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudBackupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudBackupHash();

  @$internal
  @override
  $ProviderElement<CloudBackup?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CloudBackup? create(Ref ref) {
    return cloudBackup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CloudBackup? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CloudBackup?>(value),
    );
  }
}

String _$cloudBackupHash() => r'5649c2e319e21cccc00f10a334a45325f55ea64f';

/// Đăng nhập Google + đồng bộ tiến độ giữa các máy qua mây.

@ProviderFor(Account)
final accountProvider = AccountProvider._();

/// Đăng nhập Google + đồng bộ tiến độ giữa các máy qua mây.
final class AccountProvider
    extends $AsyncNotifierProvider<Account, AccountState> {
  /// Đăng nhập Google + đồng bộ tiến độ giữa các máy qua mây.
  AccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountHash();

  @$internal
  @override
  Account create() => Account();
}

String _$accountHash() => r'd385b75e1728751ac504b487bc5bcd9a72ec76fe';

/// Đăng nhập Google + đồng bộ tiến độ giữa các máy qua mây.

abstract class _$Account extends $AsyncNotifier<AccountState> {
  FutureOr<AccountState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AccountState>, AccountState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AccountState>, AccountState>,
              AsyncValue<AccountState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
