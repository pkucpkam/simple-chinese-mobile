import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/utils/clock.dart';
import '../../data/providers.dart';
import '../../data/remote/auth_store.dart';
import '../../data/remote/cloud_backup.dart';
import '../../data/remote/firebase_auth_rest.dart';
import '../../data/remote/firebase_config.dart';
import 'google_id_token_source.dart';
import 'reload_settings.dart';

export 'google_id_token_source.dart';

part 'account_controller.g.dart';

class AccountState {
  const AccountState({
    this.enabled = true,
    this.session,
    this.lastBackup,
    this.fingerprint,
    this.busy = false,
    this.error,
  });

  /// false = bản build không có cấu hình đăng nhập → ẩn cả mục.
  final bool enabled;
  final AuthSession? session;

  /// Bản trên mây mà máy này đã đồng bộ gần nhất (đẩy lên hoặc gộp về).
  final CloudBackupInfo? lastBackup;

  /// Dấu vân tay dữ liệu lúc sao lưu/khôi phục gần nhất.
  final String? fingerprint;
  final bool busy;

  /// Lỗi của lần sao lưu tự động gần nhất (null = ổn).
  final String? error;

  bool get signedIn => session != null;

  AccountState copyWith({
    AuthSession? session,
    CloudBackupInfo? lastBackup,
    String? fingerprint,
    bool? busy,
    String? Function()? error,
  }) =>
      AccountState(
        enabled: enabled,
        session: session ?? this.session,
        lastBackup: lastBackup ?? this.lastBackup,
        fingerprint: fingerprint ?? this.fingerprint,
        busy: busy ?? this.busy,
        error: error != null ? error() : this.error,
      );
}

@Riverpod(keepAlive: true)
Future<AuthStore> authStore(Ref ref) => AuthStore.open();

@Riverpod(keepAlive: true)
GoogleIdTokenSource googleIdTokenSource(Ref ref) => GoogleIdTokenSource.platform();

@Riverpod(keepAlive: true)
FirebaseAuthRest firebaseAuth(Ref ref) {
  final auth = FirebaseAuthRest(apiKey: FirebaseConfig.apiKey);
  ref.onDispose(auth.close);
  return auth;
}

/// null khi bản build chưa cấu hình Firebase.
@Riverpod(keepAlive: true)
CloudBackup? cloudBackup(Ref ref) {
  final fs = ref.watch(firestoreProvider);
  return fs == null ? null : CloudBackup(fs, ref.watch(backupRepositoryProvider));
}

/// Đăng nhập Google + đồng bộ tiến độ giữa các máy qua mây.
@Riverpod(keepAlive: true)
class Account extends _$Account {
  /// Cho phép test bật tính năng mà không cần dart-define.
  @visibleForTesting
  static bool? enabledOverride;

  @override
  Future<AccountState> build() async {
    if (!(enabledOverride ?? FirebaseConfig.cloudBackupEnabled)) {
      return const AccountState(enabled: false);
    }
    final j = await (await ref.watch(authStoreProvider.future)).read();
    final last = j['lastBackup'] as Map<String, dynamic>?;
    return AccountState(
      session: j['session'] == null
          ? null
          : AuthSession.fromJson(j['session'] as Map<String, dynamic>),
      fingerprint: j['fingerprint'] as String?,
      lastBackup: last == null
          ? null
          : CloudBackupInfo(
              savedAt: DateTime.parse(last['savedAt'] as String).toLocal(),
              cards: last['cards'] as int? ?? 0,
              size: last['size'] as int? ?? 0,
            ),
    );
  }

  AccountState get _s => state.requireValue;
  CloudBackup get _cloud => ref.read(cloudBackupProvider)!;

  Future<void> _save(AccountState s) async {
    state = AsyncData(s);
    final store = await ref.read(authStoreProvider.future);
    await store.write({
      'session': s.session?.toJson(),
      'fingerprint': s.fingerprint,
      if (s.lastBackup case final b?)
        'lastBackup': {
          'savedAt': b.savedAt.toUtc().toIso8601String(),
          'cards': b.cards,
          'size': b.size,
        },
    });
  }

  /// ID token còn hạn (tự làm mới khi cần).
  Future<AuthSession> _session() async {
    final s = _s.session;
    if (s == null) throw const AuthException('Chưa đăng nhập');
    if (!s.isExpired(AppClock.now())) return s;
    final fresh = await ref.read(firebaseAuthProvider).refresh(s);
    await _save(_s.copyWith(session: fresh));
    return fresh;
  }

  Future<T> _busy<T>(Future<T> Function() run) async {
    state = AsyncData(_s.copyWith(busy: true));
    try {
      return await run();
    } finally {
      if (state.hasValue) state = AsyncData(_s.copyWith(busy: false));
    }
  }

  /// Đăng nhập rồi đồng bộ ngay. Ném [SignInCanceled] khi người dùng huỷ.
  ///
  /// Không cần hỏi giữ bản nào: [sync] gộp cả hai nên không bên nào bị mất.
  Future<CloudBackupInfo> signIn() async {
    await _busy(() async {
      final googleToken = await ref.read(googleIdTokenSourceProvider).signIn();
      final session = await ref.read(firebaseAuthProvider).signInWithGoogle(googleToken);
      await _save(AccountState(session: session, busy: true));
    });
    return sync();
  }

  Future<void> signOut() => _busy(() async {
        try {
          await ref.read(googleIdTokenSourceProvider).signOut();
        } catch (e) {
          debugPrint('Google signOut lỗi (bỏ qua): $e');
        }
        await (await ref.read(authStoreProvider.future)).clear();
        state = const AsyncData(AccountState());
      });

  /// Đồng bộ hai chiều: máy khác đã đẩy bản mới thì gộp về trước, sau đó đẩy
  /// lên nếu máy này có tiến độ mà mây chưa có.
  Future<CloudBackupInfo> sync() => _busy(() async {
        final s = await _session();
        final hasLocalChanges = await _cloud.fingerprint() != _s.fingerprint;
        final cloudInfo = await _cloud.info(s.uid, s.idToken);

        if (cloudInfo != null && !cloudInfo.isSameVersion(_s.lastBackup)) {
          final merged = await _cloud.merge(s.uid, s.idToken);
          if (merged != null) {
            reloadSettings(ref.invalidate);
            if (!hasLocalChanges) {
              await _markSynced(merged.info, merged.fingerprint);
              return merged.info;
            }
          }
        } else if (cloudInfo != null && !hasLocalChanges) {
          await _markSynced(cloudInfo, _s.fingerprint!);
          return cloudInfo;
        }

        final uploaded = await _cloud.upload(s.uid, s.idToken, now: AppClock.now());
        await _markSynced(uploaded.info, uploaded.fingerprint);
        return uploaded.info;
      });

  Future<void> _markSynced(CloudBackupInfo info, String fingerprint) => _save(
      _s.copyWith(lastBackup: info, fingerprint: fingerprint, error: () => null));

  /// Thay tiến độ trên máy bằng bản trên mây; trả về số thẻ (null = chưa có).
  Future<int?> restore() => _busy(() async {
        final s = await _session();
        final info = await _cloud.info(s.uid, s.idToken);
        final n = await _cloud.restore(s.uid, s.idToken);
        if (n != null) {
          // Dữ liệu trên máy giờ trùng với mây → lần tự động tới không đẩy lại.
          await _save(_s.copyWith(
            fingerprint: await _cloud.fingerprint(),
            lastBackup: info,
          ));
        }
        return n;
      });

  /// Đồng bộ ngầm, không ném lỗi; lỗi được ghi vào [AccountState.error] để mục
  /// Tài khoản hiển thị. [onlyIfChanged]: bỏ qua (không gọi mạng) khi máy này
  /// không có gì mới để đẩy lên.
  Future<void> autoSync({bool onlyIfChanged = false}) async {
    final s = state.value;
    if (s == null || !s.enabled || !s.signedIn || s.busy) return;
    try {
      if (onlyIfChanged && await _cloud.fingerprint() == s.fingerprint) return;
      await sync();
    } catch (e) {
      debugPrint('Đồng bộ tự động lỗi: $e');
      if (state.hasValue) state = AsyncData(_s.copyWith(error: () => '$e'));
    }
  }
}
