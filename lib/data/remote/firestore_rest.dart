import 'dart:convert';

import 'package:http/http.dart' as http;

/// Lỗi khi gọi Firestore (mạng, quyền, dữ liệu sai định dạng).
class FirestoreException implements Exception {
  const FirestoreException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Một document đã giải mã sang JSON thường.
class FirestoreDoc {
  const FirestoreDoc(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
}

/// Client Firestore tối giản qua REST API v1.
///
/// Dùng REST thay vì cloud_firestore để: không phải cấu hình native
/// (google-services.json / GoogleService-Info.plist), build nhẹ hơn, và chạy
/// được trên mọi nền tảng. Nội dung chỉ đọc (ghi ở trang admin); riêng bản
/// sao lưu tiến độ thì ghi kèm ID token của người dùng ([idToken]).
class FirestoreRest {
  FirestoreRest({
    required this.projectId,
    this.apiKey = '',
    this.emulatorHost = '',
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final String projectId;
  final String apiKey;

  /// "host:port" của Firestore emulator; rỗng = Firestore thật.
  final String emulatorHost;
  final Duration timeout;
  final http.Client _client;

  Uri _uri(String path, [Map<String, String> query = const {}]) {
    final p = '/v1/projects/$projectId/databases/(default)/documents/$path';
    final q = {...query, if (apiKey.isNotEmpty) 'key': apiKey};
    return emulatorHost.isEmpty
        ? Uri.https('firestore.googleapis.com', p, q)
        : Uri.http(emulatorHost, p, q);
  }

  Map<String, String> _headers(String? idToken) => {
        'Content-Type': 'application/json; charset=utf-8',
        if (idToken != null) 'Authorization': 'Bearer $idToken',
      };

  Future<Map<String, dynamic>?> _get(Uri uri, {String? idToken}) async {
    final http.Response res;
    try {
      res = await _client.get(uri, headers: _headers(idToken)).timeout(timeout);
    } catch (e) {
      throw FirestoreException('Không kết nối được Firestore: $e');
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw FirestoreException(
        'Firestore trả lỗi ${res.statusCode}: ${_errorMessage(res.body)}',
      );
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  /// Đọc một document; null nếu không tồn tại. [fields] giới hạn các trường
  /// tải về (bỏ qua trường lớn khi chỉ cần thông tin tóm tắt).
  Future<Map<String, dynamic>?> getDoc(
    String path, {
    String? idToken,
    List<String>? fields,
  }) async {
    var uri = _uri(path);
    if (fields != null) {
      // Uri không hỗ trợ lặp tham số qua Map → ghép tay.
      final mask = fields.map((f) => 'mask.fieldPaths=${Uri.encodeQueryComponent(f)}');
      uri = uri.replace(query: [if (uri.query.isNotEmpty) uri.query, ...mask].join('&'));
    }
    final json = await _get(uri, idToken: idToken);
    return json == null ? null : decodeFields(json['fields']);
  }

  /// Ghi đè toàn bộ một document (tạo nếu chưa có).
  Future<void> setDoc(
    String path,
    Map<String, Object?> data, {
    String? idToken,
  }) async {
    final body = jsonEncode({
      'fields': {for (final e in data.entries) e.key: encodeValue(e.value)},
    });
    final http.Response res;
    try {
      res = await _client
          .patch(_uri(path), headers: _headers(idToken), body: utf8.encode(body))
          .timeout(timeout);
    } catch (e) {
      throw FirestoreException('Không kết nối được Firestore: $e');
    }
    if (res.statusCode != 200) {
      throw FirestoreException(
        'Firestore trả lỗi ${res.statusCode}: ${_errorMessage(res.body)}',
      );
    }
  }

  /// Đọc toàn bộ document của một collection (tự lật trang).
  Future<List<FirestoreDoc>> list(String collectionPath) async {
    final docs = <FirestoreDoc>[];
    String? pageToken;
    do {
      final json = await _get(_uri(collectionPath, {
        'pageSize': '300',
        'pageToken': ?pageToken,
      }));
      for (final d in (json?['documents'] as List? ?? const [])) {
        final doc = d as Map<String, dynamic>;
        final name = doc['name'] as String;
        docs.add(FirestoreDoc(name.substring(name.lastIndexOf('/') + 1),
            decodeFields(doc['fields'])));
      }
      pageToken = json?['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);
    return docs;
  }

  void close() => _client.close();

  static String _errorMessage(String body) {
    try {
      return (jsonDecode(body) as Map)['error']['message'] as String;
    } catch (_) {
      return body.length > 200 ? body.substring(0, 200) : body;
    }
  }
}

/// Bọc giá trị để [encodeValue] ghi dạng `bytesValue` (base64).
class FirestoreBytes {
  const FirestoreBytes(this.bytes);
  final List<int> bytes;
}

/// Bọc thời điểm để ghi dạng `timestampValue`.
class FirestoreTimestamp {
  const FirestoreTimestamp(this.time);
  final DateTime time;
}

/// Mã hoá giá trị Dart sang kiểu Firestore REST (ngược với [decodeValue]).
Map<String, Object?> encodeValue(Object? v) => switch (v) {
      null => {'nullValue': null},
      bool b => {'booleanValue': b},
      int i => {'integerValue': '$i'},
      double d => {'doubleValue': d},
      String s => {'stringValue': s},
      FirestoreBytes b => {'bytesValue': base64Encode(b.bytes)},
      FirestoreTimestamp t => {'timestampValue': t.time.toUtc().toIso8601String()},
      List l => {
          'arrayValue': {'values': [for (final x in l) encodeValue(x)]},
        },
      Map m => {
          'mapValue': {
            'fields': {for (final e in m.entries) '${e.key}': encodeValue(e.value)},
          },
        },
      _ => throw FirestoreException('Không ghi được kiểu ${v.runtimeType} lên Firestore'),
    };

/// Giải mã `fields` của Firestore REST sang Map JSON thường.
Map<String, dynamic> decodeFields(Object? fields) => {
      for (final e in (fields as Map<String, dynamic>? ?? const {}).entries)
        e.key: decodeValue(e.value as Map<String, dynamic>),
    };

/// Giải mã một giá trị kiểu Firestore (`{"stringValue": "a"}` → `"a"`).
Object? decodeValue(Map<String, dynamic> v) {
  if (v.containsKey('stringValue')) return v['stringValue'];
  // integerValue được gửi dạng chuỗi để giữ đủ 64 bit.
  if (v.containsKey('integerValue')) return int.parse('${v['integerValue']}');
  if (v.containsKey('doubleValue')) return (v['doubleValue'] as num).toDouble();
  if (v.containsKey('booleanValue')) return v['booleanValue'];
  if (v.containsKey('nullValue')) return null;
  if (v.containsKey('timestampValue')) return v['timestampValue'];
  if (v.containsKey('referenceValue')) return v['referenceValue'];
  if (v.containsKey('bytesValue')) return v['bytesValue'];
  if (v.containsKey('geoPointValue')) return v['geoPointValue'];
  if (v.containsKey('mapValue')) return decodeFields((v['mapValue'] as Map)['fields']);
  if (v.containsKey('arrayValue')) {
    return [
      for (final x in ((v['arrayValue'] as Map)['values'] as List? ?? const []))
        decodeValue(x as Map<String, dynamic>),
    ];
  }
  throw FirestoreException('Kiểu giá trị Firestore không hỗ trợ: ${v.keys}');
}
