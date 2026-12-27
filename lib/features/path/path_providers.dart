import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/models/lesson.dart';
import '../../data/models/word.dart';
import '../../data/providers.dart';

part 'path_providers.g.dart';

/// Các cấp HSK có bài học, lấy từ nội dung nên thêm cấp mới không phải sửa code.
@riverpod
Stream<List<int>> availableLevels(Ref ref) =>
    ref.watch(lessonRepositoryProvider).watchLevels();

/// Cấp HSK đang chọn ở tab Học, được nhớ qua các lần mở app.
@Riverpod(keepAlive: true)
class SelectedLevel extends _$SelectedLevel {
  @override
  Future<int> build() => ref.watch(settingsRepositoryProvider).selectedLevel();

  Future<void> select(int level) async {
    state = AsyncData(level);
    await ref.read(settingsRepositoryProvider).setSelectedLevel(level);
  }
}

@riverpod
Stream<List<LessonNode>> lessonPath(Ref ref, int level) =>
    ref.watch(lessonRepositoryProvider).watchPath(level);

@riverpod
Future<LessonDetail> lessonDetail(Ref ref, String lessonId) =>
    ref.watch(lessonRepositoryProvider).detail(lessonId);

/// Nguồn đáp án nhiễu cho bài tập trong bài học: toàn bộ từ cùng cấp độ.
@riverpod
Future<List<Word>> levelWords(Ref ref, int level) =>
    ref.watch(wordRepositoryProvider).byLevel(level);
