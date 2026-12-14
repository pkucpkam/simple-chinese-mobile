import 'word.dart';

/// Bộ từ tự tạo (quản lý trên trang admin, đồng bộ từ Firestore).
class CustomDeck {
  const CustomDeck({
    required this.id,
    required this.title,
    this.description = '',
    this.order = 0,
    this.total = 0,
    this.known = 0,
    this.weak = 0,
  });

  final String id;
  final String title;
  final String description;
  final int order;

  /// Số từ trong bộ / số từ đã thuộc / số từ đang sai.
  final int total;
  final int known;
  final int weak;

  double get progress => total == 0 ? 0 : known / total;
}

/// Một từ trong bộ từ tự tạo.
class CustomWord {
  const CustomWord({
    required this.deckId,
    required this.id,
    required this.hanzi,
    required this.pinyin,
    required this.meaningVi,
    this.hanViet = '',
    this.note = '',
    this.order = 0,
  });

  final String deckId;
  final String id;
  final String hanzi;
  final String pinyin;
  final String meaningVi;
  final String hanViet;
  final String note;
  final int order;

  /// Chuyển sang [Word] để dùng lại các widget hiển thị / phản hồi có sẵn.
  /// id gắn thêm deckId để không trùng với từ HSK hay từ của bộ khác.
  Word toWord() => Word(
        id: '$deckId/$id',
        hanzi: hanzi,
        pinyin: pinyin,
        hanViet: hanViet,
        meaningVi: meaningVi,
        level: 0,
        lessonId: deckId,
        mustWrite: false,
      );
}

/// Mức nhớ của một từ, suy ra từ kết quả luyện tập.
enum Mastery {
  /// Chưa luyện lần nào.
  fresh,

  /// Lần gần nhất trả lời sai.
  weak,

  /// Đúng 1–2 lần liên tiếp.
  learning,

  /// Đúng từ [WordStat.knownStreak] lần liên tiếp trở lên.
  known,
}

/// Kết quả luyện tập của một từ.
class WordStat {
  const WordStat({this.correct = 0, this.wrong = 0, this.streak = 0, this.lastSeen});

  static const empty = WordStat();

  /// Số lần đúng liên tiếp để coi là đã thuộc.
  static const knownStreak = 3;

  final int correct;
  final int wrong;
  final int streak;
  final DateTime? lastSeen;

  int get seen => correct + wrong;

  Mastery get mastery {
    if (seen == 0) return Mastery.fresh;
    if (streak == 0) return Mastery.weak;
    if (streak < knownStreak) return Mastery.learning;
    return Mastery.known;
  }
}

/// Từ kèm kết quả luyện tập — đơn vị dùng trong màn bộ từ và phiên luyện.
class DeckEntry {
  const DeckEntry(this.word, this.stat);
  final CustomWord word;
  final WordStat stat;
}
