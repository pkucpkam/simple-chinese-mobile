import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../remote/firestore_rest.dart';
import 'content_models.dart';

/// Nguồn đọc file nội dung. Tách thành interface để test importer
/// mà không cần asset bundle thật.
abstract interface class ContentSource {
  /// Danh sách thư mục cấp độ hiện có, vd ["hsk1", "hsk2"].
  Future<List<String>> listPacks();

  /// Đọc nội dung thô của một file; null nếu thư mục không có file đó.
  Future<String?> read(String pack, ContentKind kind);

  /// Phiên bản của file mà không cần tải cả file (gọi sau [listPacks]).
  /// null = nguồn không biết trước → importer phải [read] rồi mới so.
  Future<int?> peekVersion(String pack, ContentKind kind);
}

/// Đọc từ assets. Tự phát hiện các thư mục `assets/content/<pack>/` nhờ
/// AssetManifest, nên thêm HSK2 chỉ cần thêm thư mục + 1 dòng khai báo
/// `- assets/content/hsk2/` trong pubspec.yaml (Flutter bắt buộc khai báo
/// từng thư mục asset), không phải sửa code Dart.
class AssetContentSource implements ContentSource {
  AssetContentSource([AssetBundle? bundle]) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  static const _root = 'assets/content/';
  static final _pattern = RegExp(r'^assets/content/([^/]+)/[^/]+\.json$');

  @override
  Future<List<String>> listPacks() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    final packs = <String>{};
    for (final path in manifest.listAssets()) {
      final m = _pattern.firstMatch(path);
      if (m != null) packs.add(m.group(1)!);
    }
    return packs.toList()..sort();
  }

  @override
  Future<String?> read(String pack, ContentKind kind) async {
    try {
      return await _bundle.loadString('$_root$pack/${kind.fileName}');
    } on FlutterError {
      return null; // Thư mục không có file loại này.
    }
  }

  /// Asset nằm sẵn trong máy, đọc luôn cũng rẻ.
  @override
  Future<int?> peekVersion(String pack, ContentKind kind) async => null;
}

/// Đọc nội dung từ Firestore. Cấu trúc:
///
/// - `packs/{pack}`: `{ title, level, order, versions: {words, lessons, grammar} }`
/// - `packs/{pack}/files/{kind}`: `{ contentVersion, level, items: [...] }` —
///   y hệt file JSON trong assets, nên importer dùng chung được.
///
/// Trang admin luôn ghi `versions.<kind>` cùng lúc với file, nhờ vậy app chỉ
/// đọc 1 lần collection `packs` để biết file nào cần tải lại.
class FirestoreContentSource implements ContentSource {
  FirestoreContentSource(this._fs);

  final FirestoreRest _fs;
  final Map<String, Map<String, dynamic>> _versions = {};

  @override
  Future<List<String>> listPacks() async {
    final docs = await _fs.list('packs');
    _versions.clear();
    for (final d in docs) {
      _versions[d.id] = (d.data['versions'] as Map<String, dynamic>?) ?? const {};
    }
    return _versions.keys.toList()..sort();
  }

  @override
  Future<int?> peekVersion(String pack, ContentKind kind) async {
    final v = _versions[pack]?[kind.name];
    return v is int ? v : null;
  }

  @override
  Future<String?> read(String pack, ContentKind kind) async {
    final doc = await _fs.getDoc('packs/$pack/files/${kind.name}');
    return doc == null ? null : jsonEncode(doc);
  }
}
