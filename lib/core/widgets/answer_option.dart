import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

enum AnswerStatus { idle, correct, wrong, dimmed }

/// Ô đáp án trắc nghiệm, đổi màu theo kết quả.
class AnswerOption extends StatelessWidget {
  const AnswerOption({super.key, required this.text, required this.status, required this.onTap});

  final String text;
  final AnswerStatus status;
  final VoidCallback onTap;

  /// Trạng thái của [option] sau khi người học chọn [picked] (null = chưa chọn).
  static AnswerStatus statusOf<T>(T option, {required T answer, required bool answered, T? picked}) {
    if (!answered) return AnswerStatus.idle;
    if (option == answer) return AnswerStatus.correct;
    return option == picked ? AnswerStatus.wrong : AnswerStatus.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = status == AnswerStatus.correct || status == AnswerStatus.wrong;
    final color = switch (status) {
      AnswerStatus.correct => AppColors.correct,
      AnswerStatus.wrong => theme.colorScheme.error,
      _ => theme.colorScheme.outlineVariant,
    };
    return AnimatedOpacity(
      opacity: status == AnswerStatus.dimmed ? 0.45 : 1,
      duration: const Duration(milliseconds: 150),
      child: Material(
        color: highlighted ? color.withValues(alpha: 0.12) : theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: color, width: highlighted ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: status == AnswerStatus.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Text(text, style: theme.textTheme.titleMedium),
          ),
        ),
      ),
    );
  }
}
