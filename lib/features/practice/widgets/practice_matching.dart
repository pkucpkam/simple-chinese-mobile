import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/strings.dart';
import '../../../core/audio/play_audio.dart';
import '../../../core/utils/haptics.dart';
import '../../../data/models/custom_deck.dart';
import '../../../data/srs/srs_scheduler.dart';
import '../../review/exercises/answer_feedback.dart';
import '../practice_models.dart';
import 'practice_common.dart';

/// Nối cặp: cột trái chữ Hán, cột phải nghĩa hoặc pinyin (đã trộn).
/// Mỗi từ được chấm đúng nếu nối được mà không lần nào bị nối sai.
class PracticeMatching extends ConsumerStatefulWidget {
  const PracticeMatching({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.onContinue,
  });

  final MatchQuestion question;
  final AnswerCallback onAnswer;
  final VoidCallback onContinue;

  @override
  ConsumerState<PracticeMatching> createState() => _PracticeMatchingState();
}

class _PracticeMatchingState extends ConsumerState<PracticeMatching> {
  late final List<DeckEntry> _left = List.of(widget.question.entries)..shuffle(_rng);
  late final List<DeckEntry> _right = List.of(widget.question.entries)..shuffle(_rng);
  static final _rng = Random();

  final _matched = <String>{};
  final _missed = <String>{};
  String? _selLeft;
  String? _selRight;

  /// Cặp vừa nối sai (để nháy đỏ).
  (String, String)? _flash;
  int _mistakes = 0;

  bool get _done => _matched.length == widget.question.entries.length;

  String _rightText(CustomWord w) =>
      widget.question.right == Face.pinyin ? w.pinyin : w.meaningVi;

  void _tapLeft(DeckEntry e) {
    if (_matched.contains(e.word.id)) return;
    Haptics.tap();
    playAudio(ref, context, text: e.word.hanzi);
    setState(() => _selLeft = e.word.id);
    _tryPair();
  }

  void _tapRight(DeckEntry e) {
    if (_matched.contains(e.word.id)) return;
    Haptics.tap();
    setState(() => _selRight = e.word.id);
    _tryPair();
  }

  void _tryPair() {
    final l = _selLeft, r = _selRight;
    if (l == null || r == null) return;
    if (l == r) {
      Haptics.correct();
      setState(() {
        _matched.add(l);
        _selLeft = _selRight = null;
      });
      final entry = widget.question.entries.firstWhere((e) => e.word.id == l);
      widget.onAnswer(entry, !_missed.contains(l));
    } else {
      Haptics.wrong();
      setState(() {
        _mistakes++;
        // Từ ở cột trái là từ bị nhớ nhầm → tính sai cho từ đó.
        _missed.add(l);
        _flash = (l, r);
        _selLeft = _selRight = null;
      });
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _flash = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              const PracticeInstruction(S.matchPrompt),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(children: [
                      for (final e in _left)
                        _Tile(
                          face: Face.hanzi,
                          text: e.word.hanzi,
                          state: _stateOf(e.word.id, left: true),
                          onTap: () => _tapLeft(e),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(children: [
                      for (final e in _right)
                        _Tile(
                          face: widget.question.right,
                          text: _rightText(e.word),
                          state: _stateOf(e.word.id, left: false),
                          onTap: () => _tapRight(e),
                        ),
                    ]),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_done)
          AnswerFeedback(
            rating: _mistakes == 0 ? Rating.good : Rating.hard,
            title: '${S.matchDone} ${S.matchMistakes(_mistakes)}',
            onContinue: widget.onContinue,
          ),
      ],
    );
  }

  _TileState _stateOf(String id, {required bool left}) {
    if (_matched.contains(id)) return _TileState.matched;
    final f = _flash;
    if (f != null && (left ? f.$1 : f.$2) == id) return _TileState.wrong;
    if ((left ? _selLeft : _selRight) == id) return _TileState.selected;
    return _TileState.idle;
  }
}

enum _TileState { idle, selected, wrong, matched }

class _Tile extends StatelessWidget {
  const _Tile({
    required this.face,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final Face face;
  final String text;
  final _TileState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (state) {
      _TileState.selected => scheme.primary,
      _TileState.wrong => scheme.error,
      _TileState.matched => kCorrectColor,
      _TileState.idle => scheme.outlineVariant,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        opacity: state == _TileState.matched ? 0.35 : 1,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: state == _TileState.idle
              ? Theme.of(context).cardTheme.color
              : color.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: color, width: state == _TileState.idle ? 1 : 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: state == _TileState.matched ? null : onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: FaceText(face, text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
