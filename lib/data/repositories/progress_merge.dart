import 'dart:math';

import '../models/daily_plan.dart';
import 'settings_repository.dart';

typedef ProgressRow = Map<String, dynamic>;
typedef ProgressTables = Map<String, dynamic>;

/// Gộp tiến độ của hai máy (điện thoại và web) thành một, không làm mất lượt
/// học của bên nào. Đầu vào/đầu ra là phần `tables` của file sao lưu.
///
/// - Thẻ: cùng từ + kỹ năng thì giữ bản được ôn GẦN NHẤT.
/// - Lịch sử ôn: lấy hợp của hai bên, bỏ dòng trùng.
/// - Bài học: giữ điểm cao nhất. Thống kê ngày: lấy số lớn hơn.
/// - Lịch ôn câu, thống kê phản xạ: giữ bản mới nhất.
/// - Cài đặt: ưu tiên bản trên mây, riêng kỷ lục lấy số cao hơn.
///
/// Id thẻ của máy này được giữ nguyên, vì phiên ôn đang mở tham chiếu thẻ
/// theo id; chỉ thẻ mới từ mây mới được cấp id mới.
ProgressTables mergeProgress({required ProgressTables local, required ProgressTables cloud}) {
  final cards = <String, ProgressRow>{};
  final localCardIds = <Object?, int>{};
  for (final card in _rows(local, 'cards')) {
    cards[_cardKey(card)] = card;
    localCardIds[card['id']] = card['id'] as int;
  }

  var nextCardId = _nextId(cards.values);
  final cloudCardIds = <Object?, int>{};
  for (final card in _rows(cloud, 'cards')) {
    final key = _cardKey(card);
    final mine = cards[key];
    final id = mine == null ? nextCardId++ : mine['id'] as int;
    cloudCardIds[card['id']] = id;
    if (mine == null || _isNewer(card, mine)) cards[key] = {...card, 'id': id};
  }

  return {
    'cards': cards.values.toList(),
    'review_logs': _mergeLogs(local, localCardIds, cloud, cloudCardIds),
    'lesson_progress': _mergeBy(local, cloud, 'lesson_progress', (r) => '${r['lessonId']}', _bestLesson),
    'daily_stats': _mergeBy(local, cloud, 'daily_stats', (r) => '${r['date']}', _maxDay),
    'settings': _mergeBy(local, cloud, 'settings', (r) => '${r['key']}', _pickSetting),
    'custom_word_stats': _mergeBy(
      local,
      cloud,
      'custom_word_stats',
      (r) => '${r['deckId']}|${r['wordId']}',
      (mine, theirs) => _time(theirs['lastSeen']) > _time(mine['lastSeen']) ? theirs : mine,
    ),
    'sentence_cards': _mergeBy(
      local,
      cloud,
      'sentence_cards',
      (r) => '${r['sentenceKey']}|${r['skill']}',
      (mine, theirs) => _isNewer(theirs, mine) ? theirs : mine,
    ),
    'word_reflexes': _mergeBy(
      local,
      cloud,
      'word_reflexes',
      (r) => '${r['wordId']}',
      (mine, theirs) => _time(theirs['lastSeen']) > _time(mine['lastSeen']) ? theirs : mine,
    ),
  };
}

List<ProgressRow> _rows(ProgressTables tables, String name) =>
    (tables[name] as List? ?? const []).cast<ProgressRow>();

String _cardKey(ProgressRow card) => '${card['wordId']}|${card['skill']}';

int _time(Object? millis) => millis as int? ?? 0;

int _nextId(Iterable<ProgressRow> rows) =>
    rows.fold(0, (highest, r) => max(highest, r['id'] as int)) + 1;

bool _isNewer(ProgressRow theirs, ProgressRow mine) {
  final byTime = _time(theirs['lastReview']).compareTo(_time(mine['lastReview']));
  return byTime != 0 ? byTime > 0 : (theirs['reps'] as int) > (mine['reps'] as int);
}

List<ProgressRow> _mergeLogs(
  ProgressTables local,
  Map<Object?, int> localCardIds,
  ProgressTables cloud,
  Map<Object?, int> cloudCardIds,
) {
  final localLogs = _rows(local, 'review_logs');
  final merged = <String, ProgressRow>{};
  var nextLogId = _nextId(localLogs);

  void add(ProgressRow log, int? cardId, int Function() logId) {
    if (cardId == null) return; // log mồ côi: không còn thẻ để tham chiếu
    final key = '$cardId|${log['reviewedAt']}|${log['rating']}';
    merged.putIfAbsent(key, () => {...log, 'id': logId(), 'cardId': cardId});
  }

  for (final log in localLogs) {
    add(log, localCardIds[log['cardId']], () => log['id'] as int);
  }
  for (final log in _rows(cloud, 'review_logs')) {
    add(log, cloudCardIds[log['cardId']], () => nextLogId++);
  }
  return merged.values.toList();
}

List<ProgressRow> _mergeBy(
  ProgressTables local,
  ProgressTables cloud,
  String table,
  String Function(ProgressRow) keyOf,
  ProgressRow Function(ProgressRow mine, ProgressRow theirs) pick,
) {
  final merged = {for (final row in _rows(local, table)) keyOf(row): row};
  for (final row in _rows(cloud, table)) {
    merged.update(keyOf(row), (mine) => pick(mine, row), ifAbsent: () => row);
  }
  return merged.values.toList();
}

ProgressRow _pickSetting(ProgressRow mine, ProgressRow theirs) {
  final key = mine['key'] as String;
  if (key.startsWith(SettingsRepository.reflexBestPrefix)) {
    int score(ProgressRow r) => int.tryParse('${r['value']}') ?? 0;
    return score(mine) > score(theirs) ? mine : theirs;
  }
  if (key == SettingsRepository.dailyPlanKey) {
    final merged = DailyPlan.parse(mine['value'] as String?)
        .merge(DailyPlan.parse(theirs['value'] as String?));
    return {...theirs, 'value': merged.encode()};
  }
  return theirs;
}

ProgressRow _bestLesson(ProgressRow mine, ProgressRow theirs) {
  // Giữ lần hoàn thành sớm nhất, để ngày hoàn thành không nhảy theo máy.
  final completed = [mine['completedAt'], theirs['completedAt']].whereType<int>();
  return {
    ...mine,
    'bestScore': max(mine['bestScore'] as int, theirs['bestScore'] as int),
    'completedAt': completed.isEmpty ? null : completed.reduce(min),
  };
}

/// Lấy số lớn hơn chứ không cộng: hai bên thường đã chứa chung phần đồng bộ
/// trước đó, cộng lại sẽ tính đôi.
ProgressRow _maxDay(ProgressRow mine, ProgressRow theirs) => {
      ...mine,
      for (final field in const ['xp', 'reviews', 'newCards', 'minutes'])
        field: max(mine[field] as int, theirs[field] as int),
    };
