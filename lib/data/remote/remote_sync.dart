import 'package:flutter/foundation.dart';

import '../content/content_importer.dart';
import '../content/content_source.dart';
import '../db/app_database.dart';
import '../repositories/deck_repository.dart';
import 'firestore_rest.dart';

/// Kết quả một lần đồng bộ với Firestore.
class SyncResult {
  const SyncResult({required this.content, required this.decks, required this.at});

  final ImportReport content;

  /// Số bộ từ tự tạo nhận được.
  final int decks;
  final DateTime at;
}

/// Đồng bộ một chiều Firestore → DB cục bộ.
///
/// - Nội dung HSK (`packs`): chỉ tải file có phiên bản mới hơn bản đã có.
/// - Bộ từ tự tạo (`decks`): tải hết và thay toàn bộ (dữ liệu nhỏ).
///
/// Tiến độ học luôn nằm trên máy, không bao giờ bị đồng bộ ghi đè.
class RemoteSync {
  RemoteSync(this._db, this._fs, this._decks);

  final AppDatabase _db;
  final FirestoreRest _fs;
  final DeckRepository _decks;

  Future<SyncResult> run() async {
    final content = await ContentImporter(_db, FirestoreContentSource(_fs)).run();
    final docs = await _fs.list('decks');
    final decks = docs.map(RemoteDeck.fromDoc).toList();
    await _decks.replaceAll(decks);
    debugPrint('Remote sync: $content, ${decks.length} decks');
    return SyncResult(content: content, decks: decks.length, at: DateTime.now());
  }
}
