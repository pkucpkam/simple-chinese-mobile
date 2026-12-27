import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Các phím số chọn đáp án, theo thứ tự lựa chọn trên màn hình.
const answerKeys = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
];

/// Phím tắt cho bài tập khi học trên máy tính.
///
/// Dùng Focus thay vì lắng nghe bàn phím toàn cục: hộp thoại hoặc ô nhập đang
/// được focus thì phím tắt tự nhường. Lồng nhau được: phím mà lớp trong không
/// xử lý sẽ chuyển ra lớp ngoài.
class KeyBindings extends StatefulWidget {
  const KeyBindings({super.key, required this.bindings, required this.child});

  final Map<LogicalKeyboardKey, VoidCallback> bindings;
  final Widget child;

  @override
  State<KeyBindings> createState() => _KeyBindingsState();
}

class _KeyBindingsState extends State<KeyBindings> {
  final _node = FocusNode(debugLabel: 'KeyBindings', skipTraversal: true);

  @override
  void initState() {
    super.initState();
    // Không dùng autofocus: lúc chuyển câu, câu cũ còn đang giữ focus trong
    // hiệu ứng mờ dần nên autofocus của câu mới sẽ bị bỏ qua.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node.requestFocus();
    });
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final action = widget.bindings[event.logicalKey];
    if (action == null) return KeyEventResult.ignored;
    // Giữ phím không được tính là bấm nhiều lần.
    if (event is KeyDownEvent) action();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, onKeyEvent: _onKey, child: widget.child);
}

/// Dòng nhắc phím tắt, chỉ hiện trên web.
class ShortcutHint extends StatelessWidget {
  const ShortcutHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
