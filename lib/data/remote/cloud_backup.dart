import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

import '../repositories/backup_repository.dart';
import 'firestore_rest.dart';

/// Tóm tắt bản sao lưu trên mây (không tải phần dữ liệu).
class CloudBackupInfo {
  const CloudBackupInfo({required this.savedAt, required this.cards, required this.size});

  final DateTime savedAt;
  final int cards;

  /// Kích thước sau khi nén (byte).
  final int size;

  /// So tới mili giây: web không giữ được độ chính xác micro giây.
  bool isSameVersion(CloudBackupInfo? other) =>
      savedAt.millisecondsSinceEpoch == other?.savedAt.millisecondsSinceEpoch;
}

/// Sao lưu / khôi phục tiến độ lên Firestore, mỗi người một document
/// `users/{uid}`: JSON của [BackupRepository] nén gzip, ghi dạng bytes.
///
/// Trên mây chỉ giữ MỘT bản mới nhất. Máy nào thấy bản trên mây mới hơn lần
/// đồng bộ trước của mình thì phải [merge] về trước rồi mới được [upload].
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
    return _infoOf(d);
  }

  /// Dấu vân tay của tiến độ hiện tại, để bỏ qua lần sao lưu khi không có gì
  /// thay đổi (không tính `exportedAt` vì nó đổi mỗi lần xuất).
  Future<String> fingerprint() async => _hash((await _backup.export())['tables']);

  /// Đẩy tiến độ hiện tại lên mây. Trả về dấu vân tay của dữ liệu đã đẩy.
  Future<({String fingerprint, CloudBackupInfo info})> upload(
    String uid,
    String idToken, {
    required DateTime now,
  }) async {
    final data = await _backup.export();
    final tables = data['tables'] as Map<String, dynamic>;
    final zipped = const GZipEncoder().encodeBytes(utf8.encode(jsonEncode(data)));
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
    return (fingerprint: _hash(tables), info: info);
  }

  /// Thay tiến độ trên máy bằng bản trên mây. Trả về số thẻ đã khôi phục,
  /// null nếu trên mây chưa có bản nào.
  Future<int?> restore(String uid, String idToken) async {
    final d = await _fs.getDoc(_path(uid), idToken: idToken);
    final raw = _unzip(d);
    return raw == null ? null : _backup.import(raw);
  }

  /// Gộp bản trên mây vào tiến độ máy này. Trả về dấu vân tay sau khi gộp và
  /// thông tin đúng của bản vừa gộp; null nếu trên mây chưa có bản nào.
  Future<({String fingerprint, CloudBackupInfo info})?> merge(String uid, String idToken) async {
    final d = await _fs.getDoc(_path(uid), idToken: idToken);
    final raw = _unzip(d);
    if (raw == null) return null;
    return (fingerprint: _hash(await _backup.merge(raw)), info: _infoOf(d!));
  }

  static String? _unzip(Map<String, dynamic>? doc) {
    final b64 = doc?['data'] as String?;
    if (b64 == null) return null;
    try {
      return utf8.decode(const GZipDecoder().decodeBytes(base64Decode(b64)));
    } catch (_) {
      throw const BackupFormatException('Bản sao lưu trên mây bị hỏng');
    }
  }

  static CloudBackupInfo _infoOf(Map<String, dynamic> doc) => CloudBackupInfo(
        savedAt: DateTime.parse(doc['savedAt'] as String).toLocal(),
        cards: doc['cards'] as int? ?? 0,
        size: doc['size'] as int? ?? 0,
      );

  static String _hash(Object? tables) => sha1.convert(utf8.encode(jsonEncode(tables))).toString();
}
