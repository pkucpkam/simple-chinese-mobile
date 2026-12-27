import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/async_value_view.dart';
import '../core/widgets/centered_page.dart';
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
        AsyncData(value: true) => _AutoSync(child: child),
        // Navigator riêng: onboarding nằm phía trên router nên cần Navigator
        // để mở hộp thoại (chọn giờ).
        AsyncData(value: false) => Navigator(
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => const CenteredPage(maxWidth: 560, child: OnboardingScreen()),
            ),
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

/// Đồng bộ tiến độ qua mây khi mở/quay lại app và khi rời app (nếu đã đăng
/// nhập). Không làm gì khi bản build chưa cấu hình.
class _AutoSync extends ConsumerStatefulWidget {
  const _AutoSync({required this.child});

  final Widget child;

  @override
  ConsumerState<_AutoSync> createState() => _AutoSyncState();
}

class _AutoSyncState extends ConsumerState<_AutoSync> {
  /// Đóng tab trình duyệt có thể cắt ngang lần đồng bộ lúc rời trang, nên web
  /// đẩy dần trong lúc học. Điện thoại vẫn kịp đẩy khi app xuống nền.
  static const _webInterval = Duration(minutes: 1);

  late final AppLifecycleListener _lifecycle;
  Timer? _webTimer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _pullAndPush, onHide: _pushChanges);
    if (kIsWeb) _webTimer = Timer.periodic(_webInterval, (_) => _pushChanges());
    ref.read(accountProvider.future).then((_) {
      if (mounted) _pullAndPush();
    });
  }

  void _pullAndPush() => ref.read(accountProvider.notifier).autoSync();

  void _pushChanges() => ref.read(accountProvider.notifier).autoSync(onlyIfChanged: true);

  @override
  void dispose() {
    _webTimer?.cancel();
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
