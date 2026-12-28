import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../core/audio/play_audio.dart';
import '../../core/audio/speech_speed.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/hanzi_text.dart';
import '../../core/widgets/pinyin_text.dart';
import '../../core/widgets/session_scaffold.dart';
import '../../core/widgets/speech_speed_picker.dart';
import '../../data/models/lesson.dart';
import '../../data/providers.dart';
import '../path/path_providers.dart';
import '../pronunciation/widgets/record_panel.dart';

/// Đóng vai hội thoại của một bài: app đọc vai kia, người học nói vai của mình.
class ShadowingScreen extends ConsumerStatefulWidget {
  const ShadowingScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<ShadowingScreen> createState() => _ShadowingScreenState();
}

class _ShadowingScreenState extends ConsumerState<ShadowingScreen> {
  static const _xpPerLine = 5;

  /// Null = chưa chọn vai.
  String? _role;
  int _index = 0;
  DateTime _startedAt = DateTime.now();
  bool _recording = false;
  bool _showLine = false;

  /// Các câu đã ghi âm được trong lượt này.
  final Set<int> _spoken = {};

  void _start(String role, List<DialogueLine> lines) {
    setState(() {
      _role = role;
      _index = 0;
      _startedAt = DateTime.now();
      _showLine = false;
      _spoken.clear();
    });
    _playPartnerLine(lines);
  }

  void _next(List<DialogueLine> lines) {
    setState(() {
      _index++;
      _showLine = false;
    });
    _index >= lines.length ? _finish() : _playPartnerLine(lines);
  }

  Future<void> _finish() async {
    // Chỉ bấm Tiếp mà không nói câu nào thì không cộng điểm.
    if (_spoken.isEmpty) return;
    final seconds = DateTime.now().difference(_startedAt).inSeconds;
    await ref
        .read(statsRepositoryProvider)
        .add(xp: _spoken.length * _xpPerLine, minutes: (seconds / 60).ceil());
  }

  void _playPartnerLine(List<DialogueLine> lines) {
    final line = lines[_index];
    if (line.speaker != _role) _play(line);
  }

  Future<void> _play(DialogueLine line) => playAudio(ref, context,
      text: line.hanzi, speed: ref.read(speechSpeedControllerProvider).factor);

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(lessonDetailProvider(widget.lessonId));
    final lines = detail.value?.dialogue ?? const <DialogueLine>[];
    final running = _role != null && _index < lines.length;
    return SessionScaffold(
      title: detail.value?.lesson.title ?? S.shadowing,
      running: running,
      progress: lines.isEmpty ? null : _index / lines.length,
      counter: running ? '${_index + 1}/${lines.length}' : null,
      body: AsyncValueView(
        value: detail,
        data: (_) {
          if (lines.isEmpty) return const NothingToPractice(message: S.shadowingEmpty);
          if (_role == null) return _rolePicker(lines);
          return running ? _conversation(lines) : _summary(lines);
        },
      ),
    );
  }

  Widget _rolePicker(List<DialogueLine> lines) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        for (final line in lines)
          _Bubble(line: line, mine: false, onTap: () => _play(line)),
        const SizedBox(height: 16),
        const SpeechSpeedPicker(),
        const SizedBox(height: 16),
        Text(S.chooseRole, textAlign: TextAlign.center, style: theme.textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(spacing: 12, children: [
          for (final speaker in {for (final l in lines) l.speaker})
            Expanded(
              child: FilledButton(
                onPressed: () => _start(speaker, lines),
                child: Text(S.playRole(speaker)),
              ),
            ),
        ]),
      ],
    );
  }

  Widget _conversation(List<DialogueLine> lines) {
    final line = lines[_index];
    final myTurn = line.speaker == _role;
    return Column(children: [
      Expanded(
        // Cuộn ngược: câu mới nhất luôn nằm sát phần đang nói.
        child: ListView(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          children: [
            _currentLine(line, myTurn),
            for (final past in lines.take(_index).toList().reversed)
              _Bubble(line: past, mine: past.speaker == _role, onTap: () => _play(past)),
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              // Đang ghi mà sang câu khác thì micro vẫn mở, nên phải dừng ghi trước.
              onPressed: _recording ? null : () => _next(lines),
              child: const Text(S.continueLabel),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _currentLine(DialogueLine line, bool myTurn) {
    final theme = Theme.of(context);
    final speed = ref.watch(speechSpeedControllerProvider).factor;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(children: [
        Text(myTurn ? S.yourTurn : S.theirTurn, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        if (!myTurn)
          _Bubble(line: line, mine: false, onTap: () => _play(line))
        else ...[
          Text(line.vi, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
          TextButton.icon(
            onPressed: () => setState(() => _showLine = !_showLine),
            icon: Icon(_showLine ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            label: Text(_showLine ? S.hideLine : S.showLine),
          ),
          if (_showLine) ...[
            HanziText(line.hanzi, size: 26, serif: false, textAlign: TextAlign.center),
            PinyinText(line.pinyin, textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium),
          ],
          const SizedBox(height: 12),
          RecordPanel(
            key: ValueKey(_index),
            sampleText: line.hanzi,
            speed: speed,
            maxDuration: const Duration(seconds: 10),
            onRecordingChanged: (recording) => setState(() => _recording = recording),
            // Nói xong mới hiện chữ, để tự nhớ ra câu trước.
            onTake: () => setState(() {
              _spoken.add(_index);
              _showLine = true;
            }),
          ),
        ],
      ]),
    );
  }

  Widget _summary(List<DialogueLine> lines) {
    final mine = lines.where((l) => l.speaker == _role).length;
    final other = lines.map((l) => l.speaker).where((s) => s != _role).firstOrNull;
    return SessionSummary(
      title: S.shadowingDone,
      stats: [
        (S.linesSpoken, '${_spoken.length}/$mine', Icons.mic_rounded),
        (S.xpEarned, '+${_spoken.length * _xpPerLine}', Icons.bolt_rounded),
      ],
      details: [
        if (other != null) ...[
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _start(other, lines),
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text(S.swapRole),
          ),
        ],
      ],
      onAgain: () => _start(_role!, lines),
    );
  }
}

/// Một câu thoại; chạm để nghe lại.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.line, required this.mine, required this.onTap});

  final DialogueLine line;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Material(
          color: mine
              ? theme.colorScheme.primary.withValues(alpha: 0.12)
              : theme.cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                HanziText('${line.speaker}: ${line.hanzi}', size: 20, serif: false),
                PinyinText(line.pinyin),
                Text(line.vi, style: theme.textTheme.bodySmall),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
