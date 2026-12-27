// Build bản web vào build/web, kèm trang quản lý ở build/web/admin.
// `firebase deploy --only hosting` tự gọi script này (xem firebase.json).
//
//   dart run tool/build_web.dart
import 'dart:io';

const _env = 'firebase.env.json';

Future<void> main() async {
  // Thiếu cấu hình thì web vẫn build được nhưng mất đăng nhập và đồng bộ →
  // dừng luôn để không deploy nhầm bản thiếu tính năng.
  if (!File(_env).existsSync()) {
    stderr.writeln('Thiếu $_env (xem firebase.env.example.json).');
    exit(1);
  }

  final build = await Process.start(
    'flutter',
    ['build', 'web', '--release', '--no-wasm-dry-run', '--dart-define-from-file=$_env'],
    mode: ProcessStartMode.inheritStdio,
    runInShell: true,
  );
  final code = await build.exitCode;
  if (code != 0) exit(code);

  final target = Directory('build/web/admin')..createSync(recursive: true);
  for (final file in Directory('admin').listSync().whereType<File>()) {
    file.copySync('${target.path}/${file.uri.pathSegments.last}');
  }
  stdout.writeln('Xong: build/web (trang quản lý ở /admin/)');
}
