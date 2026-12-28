// Provider tầng data. UI chỉ dùng repository, không dùng AppDatabase trực tiếp.
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'content/content_importer.dart';
import 'content/content_source.dart';
import 'db/app_database.dart';
import 'remote/firebase_config.dart';
import 'remote/firestore_rest.dart';
import 'remote/remote_sync.dart';
import 'repositories/backup_repository.dart';
import 'repositories/deck_repository.dart';
import 'repositories/lesson_repository.dart';
import 'repositories/pronunciation_repository.dart';
import 'repositories/reflex_repository.dart';
import 'repositories/sentence_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/srs_repository.dart';
import 'repositories/stats_repository.dart';
import 'repositories/stroke_repository.dart';
import 'repositories/word_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
ContentSource contentSource(Ref ref) => AssetContentSource();

/// Chạy import nội dung một lần khi mở app (nhanh nếu không có gì thay đổi).
@Riverpod(keepAlive: true)
Future<ImportReport> contentBootstrap(Ref ref) =>
    ContentImporter(ref.watch(appDatabaseProvider), ref.watch(contentSourceProvider))
        .run();

@Riverpod(keepAlive: true)
WordRepository wordRepository(Ref ref) =>
    WordRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
StatsRepository statsRepository(Ref ref) =>
    StatsRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
LessonRepository lessonRepository(Ref ref) => LessonRepository(
      ref.watch(appDatabaseProvider),
      srs: ref.watch(srsRepositoryProvider),
      stats: ref.watch(statsRepositoryProvider),
    );

@Riverpod(keepAlive: true)
StrokeRepository strokeRepository(Ref ref) => StrokeRepository();

@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) =>
    SettingsRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
SrsRepository srsRepository(Ref ref) => SrsRepository(
      ref.watch(appDatabaseProvider),
      ref.watch(settingsRepositoryProvider),
      stats: ref.watch(statsRepositoryProvider),
    );

@Riverpod(keepAlive: true)
SentenceRepository sentenceRepository(Ref ref) => SentenceRepository(
      ref.watch(appDatabaseProvider),
      stats: ref.watch(statsRepositoryProvider),
    );

@Riverpod(keepAlive: true)
ReflexRepository reflexRepository(Ref ref) => ReflexRepository(
      ref.watch(appDatabaseProvider),
      settings: ref.watch(settingsRepositoryProvider),
      stats: ref.watch(statsRepositoryProvider),
    );

@Riverpod(keepAlive: true)
PronunciationRepository pronunciationRepository(Ref ref) =>
    PronunciationRepository();

@Riverpod(keepAlive: true)
BackupRepository backupRepository(Ref ref) =>
    BackupRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
DeckRepository deckRepository(Ref ref) =>
    DeckRepository(ref.watch(appDatabaseProvider));

/// Client Firestore; null khi chưa cấu hình (app chạy offline thuần).
@Riverpod(keepAlive: true)
FirestoreRest? firestore(Ref ref) {
  if (!FirebaseConfig.enabled) return null;
  final fs = FirestoreRest(
    projectId: FirebaseConfig.projectId,
    apiKey: FirebaseConfig.apiKey,
    emulatorHost: FirebaseConfig.emulatorHost,
  );
  ref.onDispose(fs.close);
  return fs;
}

/// Đồng bộ Firestore → DB, chạy nền sau khi import assets xong.
/// null = chưa cấu hình Firebase. Gọi `ref.refresh(remoteSyncProvider.future)`
/// để đồng bộ lại (kéo để làm mới).
@Riverpod(keepAlive: true)
Future<SyncResult?> remoteSync(Ref ref) async {
  final fs = ref.watch(firestoreProvider);
  if (fs == null) return null;
  // Nội dung trong assets phải vào DB trước, để phiên bản từ Firestore (nếu
  // mới hơn) ghi đè lên chứ không bị assets ghi đè ngược lại.
  await ref.watch(contentBootstrapProvider.future);
  return RemoteSync(
    ref.watch(appDatabaseProvider),
    fs,
    ref.watch(deckRepositoryProvider),
  ).run();
}
