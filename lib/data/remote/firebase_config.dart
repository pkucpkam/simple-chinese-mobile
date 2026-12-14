/// Cấu hình Firebase cho phần đồng bộ nội dung và sao lưu tiến độ.
///
/// App gọi Firestore qua REST API (không cần firebase_core, không cần
/// google-services.json). Truyền khi build/chạy:
///
/// ```bash
/// flutter run --dart-define-from-file=firebase.env.json
/// ```
///
/// với `firebase.env.json` (xem `firebase.env.example.json`):
/// `{ "FIREBASE_PROJECT_ID": "my-project", "FIREBASE_API_KEY": "AIza..." }`
///
/// Để trống project id → tắt đồng bộ, app chạy offline với nội dung có sẵn
/// trong assets như trước.
abstract final class FirebaseConfig {
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// Web API key (không phải bí mật — quyền truy cập do Firestore rules quyết
  /// định). Có thể để trống nếu rules cho phép đọc công khai.
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');

  /// Chỉ dùng khi phát triển: "host:port" của Firestore emulator, vd
  /// "10.0.2.2:8080" (máy ảo Android gọi về máy dev). Để trống = Firestore thật.
  static const emulatorHost = String.fromEnvironment('FIRESTORE_EMULATOR_HOST');

  /// OAuth client ID loại "Web" của project (Firebase tự tạo khi bật đăng
  /// nhập Google). Cần để app Android lấy Google ID token rồi đổi sang phiên
  /// Firebase. Để trống → ẩn tính năng sao lưu lên mây.
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool get enabled => projectId.isNotEmpty;

  /// Đủ cấu hình để đăng nhập và sao lưu tiến độ lên mây.
  static bool get cloudBackupEnabled =>
      enabled && apiKey.isNotEmpty && googleWebClientId.isNotEmpty;
}
