import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../core/widgets/hanzi_text.dart';
import '../../core/widgets/pinyin_text.dart';
import 'widgets/record_panel.dart';

/// Ghi âm giọng người học rồi nghe xen kẽ với audio mẫu.
///
/// Chưa chấm điểm tự động (cần nhận dạng cao độ / thanh điệu offline — để
/// sau); hiện tại hiển thị dạng sóng độ to để người học thấy độ dài và nhịp
/// so với mẫu, rồi tự so sánh bằng tai.
class RecordCompareScreen extends StatelessWidget {
  const RecordCompareScreen({super.key, required this.hanzi, required this.pinyin});

  final String hanzi;
  final String pinyin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text(S.recordCompare)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  HanziText(hanzi, size: 72),
                  const SizedBox(height: 4),
                  PinyinText(
                    pinyin,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            S.recordTip,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          RecordPanel(sampleText: hanzi),
        ],
      ),
    );
  }
}
