import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:simple_chinese/data/db/app_database.dart';
import 'package:simple_chinese/data/providers.dart';
import 'package:simple_chinese/data/remote/auth_store_io.dart';
import 'package:simple_chinese/data/remote/cloud_backup.dart';
import 'package:simple_chinese/data/remote/firebase_auth_rest.dart';
import 'package:simple_chinese/data/remote/firestore_rest.dart';
import 'package:simple_chinese/data/repositories/backup_repository.dart';
import 'package:simple_chinese/features/account/account_controller.dart';

/// Firestore giả có kiểm tra quyền như rules: `users/{uid}` chỉ đọc/ghi được
/// với token "tok-{uid}". Lưu nguyên `fields` dạng REST.
class FakeUserStore {
  final Map<String, Map<String, dynamic>> docs = {};
  int writes = 0;
  bool down = false;

  MockClient get client => MockClient((req) async {
        if (down) return http.Response('{"error":{"message":"UNAVAILABLE"}}', 503);
        final path = req.url.path.split('/documents/').last;
        final uid = path.split('/').last;
        if (req.headers['Authorization'] != 'Bearer tok-$uid') {
          return http.Response('{"error":{"message":"PERMISSION_DENIED"}}', 403);
        }
        if (req.method == 'PATCH') {
          writes++;
          docs[path] = (jsonDecode(req.body) as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
          return http.Response('{}', 200);
        }
        final fields = docs[path];
        if (fields == null) return http.Response('{"error":{"message":"nf"}}', 404);
        final mask = req.url.queryParametersAll['mask.fieldPaths'];
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'name': 'x/$path',
            'fields': mask == null
                ? fields
                : {for (final k in mask) if (fields.containsKey(k)) k: fields[k]},
          })),
          200,
        );
      });
}

class FakeGoogle implements GoogleIdTokenSource {
  @override
  Future<String> signIn() async => 'google-token';
  @override
  Future<void> signOut() async {}
}

/// Auth giả: mọi Google token đều thành uid "u1".
class FakeAuth extends FirebaseAuthRest {
  FakeAuth() : super(apiKey: 'k');
  int refreshes = 0;

  @override
  Future<AuthSession> signInWithGoogle(String googleIdToken) async => AuthSession(
        uid: 'u1',
        email: 'a@b.c',
        idToken: 'tok-u1',
        refreshToken: 'r',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );

  @override
  Future<AuthSession> refresh(AuthSession s) async {
    refreshes++;
    return s.refreshed(
      idToken: 'tok-u1',
      refreshToken: 'r2',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
  }
}

Future<void> setStreak(AppDatabase db, int streak) => db.into(db.customWordStats).insertOnConflictUpdate(
      CustomWordStatsCompanion.insert(deckId: 'd', wordId: 'w').copyWith(streak: Value(streak)),
    );

void main() {
  // Mỗi test mở nhiều DB riêng biệt để giả lập nhiều máy.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late FakeUserStore store;
  late FirestoreRest fs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = FakeUserStore();
    fs = FirestoreRest(projectId: 'p', client: store.client);
  });
  tearDown(() => db.close());

  group('CloudBackup', () {
    test('sao lưu rồi khôi phục đúng dữ liệu, nén gzip, chỉ chính chủ', () async {
      final cloud = CloudBackup(fs, BackupRepository(db));
      await setStreak(db, 2);
      expect(await cloud.info('u1', 'tok-u1'), isNull);

      final up = await cloud.upload('u1', 'tok-u1', now: DateTime.utc(2026, 12, 15, 8));
      expect(up.info.size, lessThan(jsonEncode(await BackupRepository(db).export()).length));
      final info = await cloud.info('u1', 'tok-u1');
      expect(info!.savedAt, DateTime.utc(2026, 12, 15, 8).toLocal());

      // Người khác không đọc được.
      await expectLater(cloud.info('u1', 'tok-u2'), throwsA(isA<FirestoreException>()));

      await setStreak(db, 0);
      expect(await cloud.fingerprint(), isNot(up.fingerprint));
      await cloud.restore('u1', 'tok-u1');
      final row = await db.select(db.customWordStats).getSingle();
      expect(row.streak, 2);
      expect(await cloud.fingerprint(), up.fingerprint);
    });

    test('dữ liệu trên mây hỏng → báo lỗi, không đụng DB', () async {
      store.docs['users/u1'] = {
        'data': {'bytesValue': base64Encode([1, 2, 3])},
      };
      await setStreak(db, 1);
      await expectLater(
        CloudBackup(fs, BackupRepository(db)).restore('u1', 'tok-u1'),
        throwsA(isA<BackupFormatException>()),
      );
      expect((await db.select(db.customWordStats).getSingle()).streak, 1);
    });
  });

  group('Account', () {
    late ProviderContainer c;
    late Directory dir;

    setUp(() async {
      Account.enabledOverride = true;
      dir = await Directory.systemTemp.createTemp('acct');
      c = ProviderContainer(overrides: [
        appDatabaseProvider.overrideWithValue(db),
        firestoreProvider.overrideWithValue(fs),
        firebaseAuthProvider.overrideWithValue(FakeAuth()),
        googleIdTokenSourceProvider.overrideWithValue(FakeGoogle()),
        authStoreProvider.overrideWith((_) async => FileAuthStore(File('${dir.path}/a.json'))),
      ]);
      await c.read(accountProvider.future);
    });
    tearDown(() async {
      c.dispose();
      Account.enabledOverride = null;
      await dir.delete(recursive: true);
    });

    Account ctrl() => c.read(accountProvider.notifier);
    AccountState st() => c.read(accountProvider).requireValue;

    /// Máy thứ hai (vd web) dùng chung tài khoản: DB riêng, chung [store].
    Future<void> studyOnOtherDevice(String wordId, int streak) async {
      final other = AppDatabase(NativeDatabase.memory());
      final cloud = CloudBackup(fs, BackupRepository(other));
      await cloud.restore('u1', 'tok-u1');
      await other.into(other.customWordStats).insertOnConflictUpdate(
            CustomWordStatsCompanion.insert(deckId: 'd', wordId: wordId)
                .copyWith(streak: Value(streak), lastSeen: Value(DateTime(2026, 12, 20))),
          );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await cloud.upload('u1', 'tok-u1', now: DateTime.now());
      await other.close();
    }

    Future<Map<String, int>> streaks(AppDatabase from) async =>
        {for (final r in await from.select(from.customWordStats).get()) r.wordId: r.streak};

    test('máy mới đăng nhập khi mây đã có bản: gộp, không ghi đè', () async {
      await studyOnOtherDevice('w-cloud', 3);
      await setStreak(db, 1); // máy này đã học thử từ "w" trước khi đăng nhập

      await ctrl().signIn();
      expect(await streaks(db), {'w': 1, 'w-cloud': 3});

      // Phần của máy này cũng đã được đẩy lên cho máy kia.
      final other = AppDatabase(NativeDatabase.memory());
      await CloudBackup(fs, BackupRepository(other)).restore('u1', 'tok-u1');
      expect(await streaks(other), {'w': 1, 'w-cloud': 3});
      await other.close();
    });

    test('học xen kẽ: máy không đổi gì chỉ kéo về, không đẩy lên', () async {
      await setStreak(db, 1);
      await ctrl().signIn();
      await studyOnOtherDevice('w-cloud', 2);
      final writes = store.writes;

      await ctrl().autoSync();
      expect(await streaks(db), {'w': 1, 'w-cloud': 2});
      expect(store.writes, writes);

      await ctrl().autoSync(); // đã khớp: không ghi thêm
      expect(store.writes, writes);
    });

    test('hai máy cùng học trước khi đồng bộ: giữ đủ cả hai', () async {
      await ctrl().signIn();
      await studyOnOtherDevice('w-cloud', 2);
      await setStreak(db, 5);

      await ctrl().autoSync(onlyIfChanged: true);
      expect(await streaks(db), {'w': 5, 'w-cloud': 2});
    });

    test('tự đồng bộ chỉ đẩy khi có thay đổi; phiên lưu lại sau khi khởi động lại', () async {
      await ctrl().signIn();
      final writes = store.writes;

      await ctrl().autoSync(); // không đổi gì
      expect(store.writes, writes);

      // Khởi động lại app: đọc lại phiên + dấu vân tay từ file.
      c.invalidate(accountProvider);
      await c.read(accountProvider.future);
      expect(st().signedIn, isTrue);
      expect(st().lastBackup, isNotNull);

      await setStreak(db, 1);
      await ctrl().autoSync();
      expect(store.writes, writes + 1);
      expect(st().error, isNull);

      await ctrl().signOut();
      expect(st().signedIn, isFalse);
      c.invalidate(accountProvider);
      expect((await c.read(accountProvider.future)).signedIn, isFalse);
    });

    test('lỗi khi tự đồng bộ được ghi lại, không ném ra ngoài', () async {
      await ctrl().signIn();
      store.down = true;
      await setStreak(db, 1);
      await ctrl().autoSync();
      expect(st().error, contains('503'));
      expect(st().busy, isFalse);
    });
  });
}
