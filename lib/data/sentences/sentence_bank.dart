import '../../core/pinyin/pinyin.dart';
import '../models/sentence.dart';
import '../models/word.dart';

final _notHanziOrAlnum = RegExp(r'[^\u4e00-\u9fff0-9A-Za-z]');

/// Bỏ dấu câu và khoảng trắng, để "你好！" và "你好" là một.
String normalizeHanzi(String text) => text.replaceAll(_notHanziOrAlnum, '');

/// Pinyin chỉ còn chữ cái: bỏ dấu thanh, số thanh, khoảng cách, dấu câu.
String normalizePinyin(String text) =>
    stripTones(text.toLowerCase()).replaceAll(RegExp('[^a-z]'), '');

/// Nghĩa Việt để nhận ra hai câu Trung khác nhau có cùng bản dịch.
String normalizeMeaning(String vi) => vi.toLowerCase().replaceAll(RegExp(r'[.!?…\s]+'), ' ').trim();

/// Câu thô lấy từ nội dung; [tokens] có sẵn với câu của bài sắp xếp.
class RawSentence {
  const RawSentence({
    required this.hanzi,
    required this.vi,
    required this.lessonId,
    this.pinyin = '',
    this.tokens,
  });

  final String hanzi;
  final String pinyin;
  final String vi;
  final String lessonId;
  final List<String>? tokens;
}

/// Gom câu thô thành kho câu: tách từ, bỏ câu trùng, bỏ câu chỉ có một từ
/// (không có gì để ghép hay dịch).
class SentenceBank {
  SentenceBank(Iterable<Word> words) {
    for (final w in words) {
      _dictionary.putIfAbsent(w.hanzi, () => w);
      if (w.hanzi.length > _longestWord) _longestWord = w.hanzi.length;
    }
  }

  final Map<String, Word> _dictionary = {};
  int _longestWord = 1;

  static const minTokens = 2;

  List<Sentence> build(Iterable<RawSentence> raws) {
    final byKey = <String, RawSentence>{};
    for (final raw in raws) {
      final key = normalizeHanzi(raw.hanzi);
      if (key.isEmpty) continue;
      final known = byKey[key];
      // Câu lặp lại: giữ bản có pinyin, và cách tách từ soạn tay nếu có.
      byKey[key] = known == null
          ? raw
          : RawSentence(
              hanzi: known.pinyin.isEmpty ? raw.hanzi : known.hanzi,
              pinyin: known.pinyin.isEmpty ? raw.pinyin : known.pinyin,
              vi: known.vi,
              lessonId: known.lessonId,
              tokens: known.tokens ?? raw.tokens,
            );
    }
    return [
      for (final MapEntry(:key, value: raw) in byKey.entries)
        if (_toSentence(key, raw) case final s when s.tokens.length >= minTokens) s,
    ];
  }

  Sentence _toSentence(String key, RawSentence raw) {
    final texts = raw.tokens?.map(normalizeHanzi).where((t) => t.isNotEmpty) ?? segment(key);
    final tokens = [
      for (final t in texts) SentenceToken(t, pinyin: _dictionary[t]?.pinyin ?? ''),
    ];
    final complete = tokens.every((t) => t.inDictionary);
    return Sentence(
      key: key,
      hanzi: raw.hanzi,
      pinyin: raw.pinyin.isNotEmpty || !complete
          ? raw.pinyin
          : tokens.map((t) => t.pinyin).join(' '),
      vi: raw.vi,
      tokens: tokens,
      lessonId: _furthestLesson(raw.lessonId, tokens),
    );
  }

  /// Id bài học ("hsk2-l03") so theo chữ cái trùng với thứ tự lộ trình.
  String _furthestLesson(String own, List<SentenceToken> tokens) => tokens
      .map((t) => _dictionary[t.hanzi]?.lessonId ?? '')
      .fold(own, (furthest, id) => id.compareTo(furthest) > 0 ? id : furthest);

  /// Tách từ bằng cách lấy từ dài nhất có trong từ điển. Phần không có trong
  /// từ điển (tên riêng...) gom thành một mảnh.
  List<String> segment(String text) {
    final tokens = <String>[];
    var unknown = '';
    void flush() {
      if (unknown.isNotEmpty) tokens.add(unknown);
      unknown = '';
    }

    var i = 0;
    while (i < text.length) {
      final word = _longestMatch(text, i);
      if (word == null) {
        unknown += text[i++];
      } else {
        flush();
        tokens.add(word);
        i += word.length;
      }
    }
    flush();
    return tokens;
  }

  String? _longestMatch(String text, int start) {
    for (var length = _longestWord; length > 0; length--) {
      if (start + length > text.length) continue;
      final part = text.substring(start, start + length);
      if (_dictionary.containsKey(part)) return part;
    }
    return null;
  }
}
