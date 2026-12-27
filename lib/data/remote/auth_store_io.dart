import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'auth_store.dart';

Future<AuthStore> openAuthStore() async {
  final dir = await getApplicationSupportDirectory();
  return FileAuthStore(File(p.join(dir.path, 'account.json')));
}

class FileAuthStore extends AuthStore {
  FileAuthStore(this._file);

  final File _file;

  @override
  Future<String?> readRaw() async =>
      await _file.exists() ? await _file.readAsString() : null;

  @override
  Future<void> writeRaw(String json) async {
    await _file.parent.create(recursive: true);
    await _file.writeAsString(json, flush: true);
  }

  @override
  Future<void> clear() async {
    if (await _file.exists()) await _file.delete();
  }
}
