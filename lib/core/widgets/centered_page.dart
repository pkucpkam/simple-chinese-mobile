import 'package:flutter/material.dart';

/// Giới hạn bề ngang nội dung trên màn hình rộng: giao diện thiết kế cho điện
/// thoại, kéo giãn hết màn máy tính sẽ khó đọc. Màn hẹp không bị ảnh hưởng.
class CenteredPage extends StatelessWidget {
  const CenteredPage({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      );
}
