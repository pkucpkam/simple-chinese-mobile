import 'dart:js_interop';

import '../../data/remote/firebase_auth_rest.dart';
import '../../data/remote/firebase_config.dart';
import 'google_id_token_source.dart';

GoogleIdTokenSource createGoogleIdTokenSource() => PopupGoogleIdTokenSource();

/// Hàm định nghĩa trong `web/google_sign_in.js`.
@JS('simpleChineseGoogleSignIn')
external JSPromise<JSString> _googleSignIn(String apiKey, String authDomain);

/// Web: mở popup đăng nhập của Firebase JS SDK, giống trang admin. Không dùng
/// plugin google_sign_in vì trên web nó bắt buộc phải vẽ nút riêng của Google.
class PopupGoogleIdTokenSource implements GoogleIdTokenSource {
  static const _canceledCodes = {
    'auth/popup-closed-by-user',
    'auth/cancelled-popup-request',
    'auth/user-cancelled',
  };

  @override
  Future<String> signIn() async {
    final JSString token;
    try {
      token = await _googleSignIn(
        FirebaseConfig.apiKey,
        '${FirebaseConfig.projectId}.firebaseapp.com',
      ).toDart;
    } catch (e) {
      // JS chỉ ném chuỗi mã lỗi, vd "auth/popup-blocked".
      final code = '$e';
      if (_canceledCodes.any(code.contains)) throw const SignInCanceled();
      if (code.contains('auth/popup-blocked')) {
        throw const AuthException('Trình duyệt đang chặn popup, hãy cho phép rồi thử lại');
      }
      throw AuthException('Đăng nhập Google lỗi: $code');
    }
    return token.toDart;
  }

  /// SDK chỉ giữ phiên trong bộ nhớ, app tự lưu phiên → không có gì để xoá.
  @override
  Future<void> signOut() async {}
}
