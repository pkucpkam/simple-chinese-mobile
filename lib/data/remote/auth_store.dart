import 'dart:convert';

import 'auth_store_io.dart' if (dart.library.js_interop) 'auth_store_web.dart' as platform;

/// Lưu phiên đăng nhập + trạng thái đồng bộ dạng JSON. KHÔNG lưu trong DB để
/// file sao lưu tiến độ không chứa token.
///
/// Điện thoại: file trong thư mục riêng của app. Web: localStorage.
abstract class AuthStore {
  static Future<AuthStore> open() => platform.openAuthStore();

  Future<String?> readRaw();
  Future<void> writeRaw(String json);
  Future<void> clear();

  Future<Map<String, dynamic>> read() async {
    try {
      final raw = await readRaw();
      return raw == null ? {} : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {}; // dữ liệu hỏng → coi như chưa đăng nhập
    }
  }

  Future<void> write(Map<String, Object?> data) => writeRaw(jsonEncode(data));
}
