import 'dart:convert';
import 'dart:io';

import '../repositories/backup_repository.dart';
import 'firestore_rest.dart';

/// Tóm tắt bản sao lưu trên mây (không tải phần dữ liệu).
class CloudBackupInfo {
  const CloudBackupInfo({required this.savedAt, required this.cards, required this.size});

  final DateTime savedAt;
  final int cards;

  /// Kích thước sau khi nén (byte).
  final int size;
}

/// Sao lưu / khôi phục tiến độ lên Firestore, mỗi người một document
/// `users/{uid}`: JSON của [BackupRepository] nén gzip, ghi dạng bytes.
///
/// Chỉ giữ MỘT bản mới nhất, không gộp giữa nhiều máy: máy nào sao lưu sau
/// thì ghi đè (đủ cho một người dùng đổi máy / cài lại app).
class CloudBackup {
  CloudBackup(this._fs, this._backup);

  final FirestoreRest _fs;
  final BackupRepository _backup;

  /// Firestore giới hạn 1 MiB mỗi document; chừa chỗ cho các trường khác.
  static const maxBytes = 1000 * 1000;

  static String _path(String uid) => 'users/$uid';

  Future<CloudBackupInfo?> info(String uid, String idToken) async {
    final d = await _fs.getDoc(_path(uid), idToken: idToken, fields: ['savedAt', 'cards', 'size']);
    if (d == null || d['savedAt'] == null) return null;
    return CloudBackupInfo(
      savedAt: DateTime.parse(d['savedAt'] as String).toLocal(),
      cards: d['cards'] as int? ?? 0,
      size: d['size'] as int? ?? 0,
    );
  }

  /// Dấu vân tay của tiến độ hiện tại, để bỏ qua lần sao lưu khi không có gì
  /// thay đổi (không tính `exportedAt` vì nó đổi mỗi lần xuất).
  Future<String> fingerprint() async => _fnv1a(jsonEncode((await _backup.export())['tables']));

  /// Đẩy tiến độ hiện tại lên mây. Trả về dấu vân tay của dữ liệu đã đẩy.
  Future<({String fingerprint, CloudBackupInfo info})> upload(
    String uid,
    String idToken, {
    required DateTime now,
  }) async {
    final data = await _backup.export();
    final tables = data['tables'] as Map<String, dynamic>;
    final zipped = gzip.encode(utf8.encode(jsonEncode(data)));
    if (zipped.length > maxBytes) {
      throw FirestoreException(
        'Dữ liệu quá lớn để sao lưu lên mây (${zipped.length ~/ 1024} KB). '
        'Hãy dùng "Xuất file" thay thế.',
      );
    }
    final info = CloudBackupInfo(
      savedAt: now,
      cards: (tables['cards'] as List).length,
      size: zipped.length,
    );
    await _fs.setDoc(
      _path(uid),
      {
        'savedAt': FirestoreTimestamp(now),
        'cards': info.cards,
        'size': info.size,
        'format': BackupRepository.format,
        'data': FirestoreBytes(zipped),
      },
      idToken: idToken,
    );
    return (fingerprint: _fnv1a(jsonEncode(tables)), info: info);
  }

  /// Thay tiến độ trên máy bằng bản trên mây. Trả về số thẻ đã khôi phục,
  /// null nếu trên mây chưa có bản nào.
  Future<int?> restore(String uid, String idToken) async {
    final d = await _fs.getDoc(_path(uid), idToken: idToken);
    final b64 = d?['data'] as String?;
    if (b64 == null) return null;
    final String raw;
    try {
      raw = utf8.decode(gzip.decode(base64Decode(b64)));
    } catch (_) {
      throw const BackupFormatException('Bản sao lưu trên mây bị hỏng');
    }
    return _backup.import(raw);
  }

  static String _fnv1a(String s) {
    // FNV-1a 64 bit: ổn định giữa các lần chạy (khác String.hashCode).
    var h = 0xcbf29ce484222325;
    for (final b in utf8.encode(s)) {
      h ^= b;
      h *= 0x100000001b3;
    }
    return h.toUnsigned(64).toRadixString(16);
  }
}
