import 'google_id_token_source_io.dart'
    if (dart.library.js_interop) 'google_id_token_source_web.dart' as platform;

/// Người dùng bấm huỷ ở hộp chọn tài khoản Google (không phải lỗi).
class SignInCanceled implements Exception {
  const SignInCanceled();
}

/// Lấy Google ID token (tách riêng để test không cần plugin).
abstract interface class GoogleIdTokenSource {
  factory GoogleIdTokenSource.platform() => platform.createGoogleIdTokenSource();

  Future<String> signIn();
  Future<void> signOut();
}
