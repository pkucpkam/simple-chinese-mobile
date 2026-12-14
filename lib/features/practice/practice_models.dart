import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../data/models/custom_deck.dart';

/// Một "mặt" của từ: thứ được hỏi hoặc thứ để chọn.
enum Face { hanzi, pinyin, meaning, audio }

/// Các cách luyện một bộ từ tự tạo.
enum PracticeMode {
  flashcard(S.modeFlashcard, S.modeFlashcardHint, Icons.style_rounded),
  hanziToMeaning(S.modeHanziToMeaning, S.modeHanziToMeaningHint, Icons.translate_rounded),
  meaningToHanzi(S.modeMeaningToHanzi, S.modeMeaningToHanziHint, Icons.text_fields_rounded),
  hanziToPinyin(S.modeHanziToPinyin, S.modeHanziToPinyinHint, Icons.music_note_rounded),
  pinyinToHanzi(S.modePinyinToHanzi, S.modePinyinToHanziHint, Icons.abc_rounded),
  listenToHanzi(S.modeListenToHanzi, S.modeListenToHanziHint, Icons.hearing_rounded),
  typePinyin(S.modeTypePinyin, S.modeTypePinyinHint, Icons.keyboard_rounded),
  dictation(S.modeDictation, S.modeDictationHint, Icons.record_voice_over_rounded),
  buildHanzi(S.modeBuildHanzi, S.modeBuildHanziHint, Icons.extension_rounded),
  matchMeaning(S.modeMatchMeaning, S.modeMatchMeaningHint, Icons.join_inner_rounded),
  matchPinyin(S.modeMatchPinyin, S.modeMatchPinyinHint, Icons.join_full_rounded),
  mixed(S.modeMixed, S.modeMixedHint, Icons.shuffle_rounded);

  const PracticeMode(this.title, this.hint, this.icon);
  final String title;
  final String hint;
  final IconData icon;

  bool get isMatching => this == matchMeaning || this == matchPinyin;

  /// Dạng nối cặp cần ít nhất 2 từ trong lượt.
  int get minWords => isMatching ? 2 : 1;
}

/// Một câu hỏi trong lượt luyện.
sealed class PracticeQuestion {
  const PracticeQuestion(this.mode);

  /// Dạng bài thực tế của câu (với `mixed` là dạng được chọn cho từ này).
  final PracticeMode mode;

  /// Các từ được chấm trong câu này.
  List<DeckEntry> get entries;
}

/// Lật thẻ, tự đánh giá.
final class FlashQuestion extends PracticeQuestion {
  const FlashQuestion(this.entry) : super(PracticeMode.flashcard);
  final DeckEntry entry;

  @override
  List<DeckEntry> get entries => [entry];
}

/// Trắc nghiệm: hỏi mặt [prompt], chọn mặt [answerFace].
final class ChoiceQuestion extends PracticeQuestion {
  const ChoiceQuestion(
    super.mode,
    this.entry, {
    required this.prompt,
    required this.answerFace,
    required this.options,
    required this.correctIndex,
  });

  final DeckEntry entry;
  final Face prompt;
  final Face answerFace;

  /// Nội dung các lựa chọn (chữ Hán / pinyin / nghĩa tuỳ [answerFace]).
  final List<String> options;
  final int correctIndex;

  @override
  List<DeckEntry> get entries => [entry];
}

/// Gõ pinyin số thanh; [listen] = nghe rồi gõ (không hiện chữ Hán).
final class TypePinyinQuestion extends PracticeQuestion {
  const TypePinyinQuestion(this.entry, {this.listen = false})
      : super(listen ? PracticeMode.dictation : PracticeMode.typePinyin);
  final DeckEntry entry;
  final bool listen;

  @override
  List<DeckEntry> get entries => [entry];
}

/// Ghép chữ Hán từ các ô chữ (đáp án + chữ nhiễu, đã trộn).
final class BuildHanziQuestion extends PracticeQuestion {
  const BuildHanziQuestion(this.entry, this.tiles) : super(PracticeMode.buildHanzi);
  final DeckEntry entry;
  final List<String> tiles;

  /// Các chữ của đáp án theo thứ tự.
  List<String> get answer => entry.word.hanzi.runes.map(String.fromCharCode).toList();

  @override
  List<DeckEntry> get entries => [entry];
}

/// Nối cặp chữ Hán ↔ [right] (nghĩa hoặc pinyin).
final class MatchQuestion extends PracticeQuestion {
  const MatchQuestion(super.mode, this.entries, this.right);

  @override
  final List<DeckEntry> entries;
  final Face right;
}
