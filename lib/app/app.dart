import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/async_value_view.dart';
import '../core/widgets/hanzi_text.dart';
import '../data/providers.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_providers.dart';
import 'router.dart';
import 'strings.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode_controller.dart';
import '../features/account/account_controller.dart';

class SimpleChineseApp extends ConsumerWidget {
  const SimpleChineseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeControllerProvider).value ?? ThemeMode.system;
    return MaterialApp.router(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // Chặn UI cho tới khi import nội dung xong (lần đầu mở app).
      builder: (context, child) => _ContentGate(child: child!),
    );
  }
}

class _ContentGate extends ConsumerWidget {
  const _ContentGate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(contentBootstrapProvider);
    if (bootstrap.hasValue) {
      // Khởi tạo lịch nhắc học (hẹn lại nếu đang bật).
      ref.watch(reminderControllerProvider);
      // Đồng bộ Firestore chạy nền, không chặn UI; lỗi mạng chỉ hiện ở màn
      // Bộ từ của tôi, app vẫn dùng dữ liệu đã có.
      ref.listen(remoteSyncProvider, (_, _) {});
      final onboarded = ref.watch(onboardingDoneProvider);
      return switch (onboarded) {
        AsyncData(value: true) => _AutoBackup(child: child),
        // Navigator riêng: onboarding nằm phía trên router nên cần Navigator
        // để mở hộp thoại (chọn giờ).
        AsyncData(value: false) => Navigator(
            onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => const OnboardingScreen()),
          ),
        _ => const Material(child: _Splash()),
      };
    }
    return Material(
      child: bootstrap.hasError
          ? AsyncValueView(
              value: bootstrap,
              onRetry: () => ref.invalidate(contentBootstrapProvider),
              data: (_) => child,
            )
          : const _Splash(),
    );
  }
}

/// Sao lưu tiến độ lên mây mỗi khi app chuyển xuống nền (nếu đã đăng nhập
/// và tiến độ có thay đổi). Không làm gì khi bản build chưa cấu hình.
class _AutoBackup extends ConsumerStatefulWidget {
  const _AutoBackup({required this.child});

  final Widget child;

  @override
  ConsumerState<_AutoBackup> createState() => _AutoBackupState();
}

class _AutoBackupState extends ConsumerState<_AutoBackup> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(accountProvider.notifier).autoBackup(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Giữ provider sống để trạng thái đăng nhập được nạp sẵn.
    ref.watch(accountProvider);
    return widget.child;
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HanziText('汉语', size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(S.loadingContent, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
