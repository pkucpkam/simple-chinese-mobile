import 'package:google_sign_in/google_sign_in.dart';

import '../../data/remote/firebase_auth_rest.dart';
import '../../data/remote/firebase_config.dart';
import 'google_id_token_source.dart';

GoogleIdTokenSource createGoogleIdTokenSource() =>
    PluginGoogleIdTokenSource(FirebaseConfig.googleWebClientId);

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
