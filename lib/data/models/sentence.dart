import 'srs_card.dart';

/// Kỹ năng luyện trên một câu, mỗi kỹ năng có lịch ôn riêng.
enum SentenceSkill {
  /// Đọc nghĩa Việt, tự ra câu Trung.
  translate,

  /// Nghe câu Trung, hiểu hoặc chép lại.
  listen,
}

/// Một câu trong kho câu, gom từ ví dụ, ngữ pháp và hội thoại.
class Sentence {
  const Sentence({
    required this.key,
    required this.hanzi,
    required this.pinyin,
    required this.vi,
    required this.tokens,
    required this.lessonId,
  });

  /// Câu bỏ dấu câu; dùng làm khoá lịch ôn và để so đáp án.
  final String key;
  final String hanzi;

  /// Rỗng khi nội dung không có pinyin và không suy ra được từ từ điển.
  final String pinyin;
  final String vi;
  final List<SentenceToken> tokens;

  /// Bài học xa nhất trong lộ trình mà câu này cần tới.
  final String lessonId;
}

/// Một từ trong câu. [pinyin] rỗng khi từ không có trong từ điển của app.
class SentenceToken {
  const SentenceToken(this.hanzi, {this.pinyin = ''});

  final String hanzi;
  final String pinyin;

  bool get inDictionary => pinyin.isNotEmpty;
}

/// Câu kèm lịch ôn của kỹ năng đang luyện.
class SentenceItem {
  const SentenceItem({required this.sentence, required this.skill, required this.card});

  final Sentence sentence;
  final SentenceSkill skill;

  /// Dùng chung model với thẻ từ để chạy cùng bộ lập lịch FSRS; `wordId` là
  /// khoá câu, còn `id` và `skill` của thẻ không có ý nghĩa ở đây.
  final SrsCard card;
}

/// Số câu cho màn chọn cách luyện.
class SentenceCounts {
  const SentenceCounts({required this.unlocked, required this.due, required this.fresh});

  final int unlocked;
  final int due;
  final int fresh;
}
