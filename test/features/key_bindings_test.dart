import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_chinese/app/theme/app_theme.dart';
import 'package:simple_chinese/core/audio/audio_service.dart';
import 'package:simple_chinese/data/models/custom_deck.dart';
import 'package:simple_chinese/features/practice/practice_models.dart';
import 'package:simple_chinese/features/practice/widgets/practice_choice.dart';

class SilentAudio implements AudioService {
  int plays = 0;

  @override
  Future<bool> play({required String text, String? assetPath, double speed = 1}) async {
    plays++;
    return true;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets('làm trắc nghiệm hoàn toàn bằng bàn phím', (tester) async {
    final answers = <bool>[];
    var continued = 0;
    final audio = SilentAudio();
    const word = CustomWord(deckId: 'd', id: 'w', hanzi: '你', pinyin: 'nǐ', meaningVi: 'bạn');

    await tester.pumpWidget(ProviderScope(
      overrides: [audioServiceProvider.overrideWithValue(audio)],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: PracticeChoice(
            question: ChoiceQuestion(
              PracticeMode.values.first,
              const DeckEntry(word, WordStat.empty),
              prompt: Face.hanzi,
              answerFace: Face.meaning,
              options: const ['tôi', 'bạn', 'anh ấy', 'cô ấy'],
              correctIndex: 1,
            ),
            onAnswer: (_, ok) => answers.add(ok),
            onContinue: () => continued++,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter); // chưa trả lời: không qua câu
    expect(continued, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(answers, [true]);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit1); // đã trả lời: không chọn lại
    expect(answers, [true]);

    final playsBefore = audio.plays;
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    expect(audio.plays, playsBefore + 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(continued, 1);
  });
}
