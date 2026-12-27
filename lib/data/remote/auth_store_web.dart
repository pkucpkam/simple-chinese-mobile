import 'package:web/web.dart' as web;

import 'auth_store.dart';

Future<AuthStore> openAuthStore() async => LocalStorageAuthStore();

class LocalStorageAuthStore extends AuthStore {
  static const _key = 'simple_chinese.account';

  @override
  Future<String?> readRaw() async => web.window.localStorage.getItem(_key);

  @override
  Future<void> writeRaw(String json) async => web.window.localStorage.setItem(_key, json);

  @override
  Future<void> clear() async => web.window.localStorage.removeItem(_key);
}
