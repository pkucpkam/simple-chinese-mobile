import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/utils/clock.dart';
import '../../data/providers.dart';
import '../../data/remote/cloud_backup.dart';
import '../../data/remote/firebase_auth_rest.dart';
import '../../data/remote/firebase_config.dart';

part 'account_controller.g.dart';

/// Người dùng bấm huỷ ở hộp chọn tài khoản Google (không phải lỗi).
class SignInCanceled implements Exception {
  const SignInCanceled();
}

/// Lấy Google ID token (tách riêng để test không cần plugin).
abstract interface class GoogleIdTokenSource {
  Future<String> signIn();
  Future<void> signOut();
}

class PluginGoogleIdTokenSource implements GoogleIdTokenSource {
  PluginGoogleIdTokenSource(this.serverClientId);

  final String serverClientId;
  Future<void>? _init;

  Future<void> _ready() =>
      _init ??= GoogleSignIn.instance.initialize(serverClientId: serverClientId);

  @override
  Future<String> signIn() async {
    await _ready();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const AuthException('Google không trả về ID token');
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const SignInCanceled();
      }
      throw AuthException('Đăng nhập Google lỗi (${e.code.name}): ${e.description ?? ''}');
    }
  }

  @override
  Future<void> signOut() async {
    await _ready();
    await GoogleSignIn.instance.signOut();
  }
}

class AccountState {
  const AccountState({
    this.enabled = true,
    this.session,
    this.lastBackup,
    this.fingerprint,
    this.busy = false,
    this.error,
    this.awaitingChoice = false,
  });

  /// false = bản build không có cấu hình đăng nhập → ẩn cả mục.
  final bool enabled;
  final AuthSession? session;

  /// Lần sao lưu thành công gần nhất từ máy này.
  final CloudBackupInfo? lastBackup;

  /// Dấu vân tay dữ liệu lúc sao lưu/khôi phục gần nhất.
  final String? fingerprint;
  final bool busy;

  /// Lỗi của lần sao lưu tự động gần nhất (null = ổn).
  final String? error;

  /// Vừa đăng nhập và trên mây đã có bản sao lưu, người dùng chưa chọn khôi
  /// phục hay giữ dữ liệu máy này. Trong lúc đó KHÔNG sao lưu tự động, để
  /// máy mới (chưa có tiến độ) không ghi đè bản trên mây.
  final bool awaitingChoice;

  bool get signedIn => session != null;

  AccountState copyWith({
    AuthSession? session,
    CloudBackupInfo? lastBackup,
    String? fingerprint,
    bool? busy,
    String? Function()? error,
    bool? awaitingChoice,
  }) =>
      AccountState(
        enabled: enabled,
        session: session ?? this.session,
        lastBackup: lastBackup ?? this.lastBackup,
        fingerprint: fingerprint ?? this.fingerprint,
        busy: busy ?? this.busy,
        error: error != null ? error() : this.error,
        awaitingChoice: awaitingChoice ?? this.awaitingChoice,
      );
}

@Riverpod(keepAlive: true)
Future<AuthStore> authStore(Ref ref) async {
  final dir = await getApplicationSupportDirectory();
  return AuthStore(File(p.join(dir.path, 'account.json')));
}

@Riverpod(keepAlive: true)
GoogleIdTokenSource googleIdTokenSource(Ref ref) =>
    PluginGoogleIdTokenSource(FirebaseConfig.googleWebClientId);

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

/// Đăng nhập Google + sao lưu tiến độ lên mây.
@Riverpod(keepAlive: true)
class Account extends _$Account {
  /// Sao lưu tự động không chạy dày hơn mức này.
  static const autoInterval = Duration(minutes: 1);

  DateTime? _lastAuto;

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
      awaitingChoice: j['awaitingChoice'] == true,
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
      'awaitingChoice': s.awaitingChoice,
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

  /// Đăng nhập; trả về bản sao lưu đang có trên mây (null nếu chưa có) để UI
  /// hỏi có khôi phục không. Ném [SignInCanceled] khi người dùng huỷ.
  Future<CloudBackupInfo?> signIn() => _busy(() async {
        final googleToken = await ref.read(googleIdTokenSourceProvider).signIn();
        final session = await ref.read(firebaseAuthProvider).signInWithGoogle(googleToken);
        await _save(AccountState(session: session, busy: true));
        final info = await _cloud.info(session.uid, session.idToken);
        if (info != null) await _save(_s.copyWith(awaitingChoice: true));
        return info;
      });

  /// Chọn giữ dữ liệu máy này: lần sao lưu tới sẽ ghi đè bản trên mây.
  Future<void> keepLocal() => _save(_s.copyWith(awaitingChoice: false));

  Future<void> signOut() => _busy(() async {
        try {
          await ref.read(googleIdTokenSourceProvider).signOut();
        } catch (e) {
          debugPrint('Google signOut lỗi (bỏ qua): $e');
        }
        await (await ref.read(authStoreProvider.future)).clear();
        state = const AsyncData(AccountState());
      });

  Future<CloudBackupInfo> backupNow() => _busy(() async {
        final s = await _session();
        final r = await _cloud.upload(s.uid, s.idToken, now: AppClock.now());
        await _save(_s.copyWith(
          lastBackup: r.info,
          fingerprint: r.fingerprint,
          error: () => null,
          awaitingChoice: false,
        ));
        return r.info;
      });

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
            awaitingChoice: false,
          ));
        }
        return n;
      });

  /// Gọi khi app chuyển xuống nền: đẩy lên mây nếu tiến độ đã đổi. Không ném
  /// lỗi; lỗi được ghi vào [AccountState.error] để mục Tài khoản hiển thị.
  Future<void> autoBackup() async {
    final s = state.value;
    if (s == null || !s.enabled || !s.signedIn || s.busy || s.awaitingChoice) return;
    try {
      if (await _cloud.fingerprint() == s.fingerprint) return;
      // Chỉ tính các lần thật sự đẩy lên, để lần rời app ngay sau một lần
      // "không có gì đổi" vẫn được sao lưu.
      final now = AppClock.now();
      if (_lastAuto != null && now.difference(_lastAuto!) < autoInterval) return;
      _lastAuto = now;
      await backupNow();
    } catch (e) {
      debugPrint('Sao lưu tự động lỗi: $e');
      if (state.hasValue) state = AsyncData(_s.copyWith(error: () => '$e'));
    }
  }
}
