import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Lỗi đăng nhập / làm mới phiên (để UI báo cho người dùng).
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Phiên đăng nhập Firebase. [idToken] sống ~1 giờ, làm mới bằng
/// [refreshToken] (sống tới khi đăng xuất / đổi mật khẩu).
class AuthSession {
  const AuthSession({
    required this.uid,
    required this.email,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
    this.displayName = '',
  });

  final String uid;
  final String email;
  final String displayName;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;

  /// Còn dưới 1 phút thì coi như hết hạn, để request không hỏng giữa chừng.
  bool isExpired(DateTime now) => !now.isBefore(expiresAt.subtract(const Duration(minutes: 1)));

  AuthSession refreshed({required String idToken, required String refreshToken, required DateTime expiresAt}) =>
      AuthSession(
        uid: uid,
        email: email,
        displayName: displayName,
        idToken: idToken,
        refreshToken: refreshToken,
        expiresAt: expiresAt,
      );

  Map<String, Object?> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  static AuthSession fromJson(Map<String, dynamic> j) => AuthSession(
        uid: j['uid'] as String,
        email: j['email'] as String? ?? '',
        displayName: j['displayName'] as String? ?? '',
        idToken: j['idToken'] as String,
        refreshToken: j['refreshToken'] as String,
        expiresAt: DateTime.parse(j['expiresAt'] as String),
      );
}

/// Firebase Auth qua REST (Identity Toolkit), không cần firebase_core:
/// đổi Google ID token lấy phiên Firebase, và làm mới phiên.
class FirebaseAuthRest {
  FirebaseAuthRest({
    required this.apiKey,
    http.Client? client,
    DateTime Function()? clock,
    this.timeout = const Duration(seconds: 20),
  })  : _client = client ?? http.Client(),
        _now = clock ?? DateTime.now;

  final String apiKey;
  final Duration timeout;
  final http.Client _client;
  final DateTime Function() _now;

  Future<AuthSession> signInWithGoogle(String googleIdToken) async {
    final j = await _post(
      Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:signInWithIdp', {'key': apiKey}),
      jsonEncode({
        'postBody': 'id_token=${Uri.encodeQueryComponent(googleIdToken)}&providerId=google.com',
        'requestUri': 'http://localhost',
        'returnSecureToken': true,
        'returnIdpCredential': true,
      }),
      'application/json',
    );
    return AuthSession(
      uid: j['localId'] as String,
      email: j['email'] as String? ?? '',
      displayName: j['displayName'] as String? ?? '',
      idToken: j['idToken'] as String,
      refreshToken: j['refreshToken'] as String,
      expiresAt: _expiry(j['expiresIn']),
    );
  }

  Future<AuthSession> refresh(AuthSession s) async {
    final j = await _post(
      Uri.https('securetoken.googleapis.com', '/v1/token', {'key': apiKey}),
      'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(s.refreshToken)}',
      'application/x-www-form-urlencoded',
    );
    return s.refreshed(
      idToken: j['id_token'] as String,
      refreshToken: j['refresh_token'] as String,
      expiresAt: _expiry(j['expires_in']),
    );
  }

  DateTime _expiry(Object? seconds) =>
      _now().add(Duration(seconds: int.tryParse('$seconds') ?? 3600));

  Future<Map<String, dynamic>> _post(Uri uri, String body, String contentType) async {
    final http.Response res;
    try {
      res = await _client
          .post(uri, headers: {'Content-Type': contentType}, body: body)
          .timeout(timeout);
    } catch (e) {
      throw AuthException('Không kết nối được máy chủ đăng nhập: $e');
    }
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('Máy chủ đăng nhập trả lỗi ${res.statusCode}');
    }
    if (res.statusCode != 200) {
      final msg = (j['error'] as Map?)?['message'] ?? res.statusCode;
      throw AuthException('Đăng nhập thất bại: $msg');
    }
    return j;
  }

  void close() => _client.close();
}

/// Lưu phiên + trạng thái sao lưu vào một file JSON trong thư mục riêng của
/// app. KHÔNG lưu trong DB để file sao lưu tiến độ không chứa token.
class AuthStore {
  AuthStore(this._file);

  final File _file;

  Future<Map<String, dynamic>> read() async {
    try {
      if (!await _file.exists()) return {};
      return jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> write(Map<String, Object?> data) async {
    await _file.parent.create(recursive: true);
    await _file.writeAsString(jsonEncode(data), flush: true);
  }

  Future<void> clear() async {
    if (await _file.exists()) await _file.delete();
  }
}
