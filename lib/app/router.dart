import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/widgets/centered_page.dart';
import '../data/models/sentence.dart';
import '../features/daily/daily_screen.dart';
import '../features/dictionary/dictionary_screen.dart';
import '../features/dictionary/word_detail_screen.dart';
import '../features/lesson/lesson_screen.dart';
import '../features/path/path_screen.dart';
import '../features/practice/deck_detail_screen.dart';
import '../features/practice/decks_screen.dart';
import '../features/practice/practice_models.dart';
import '../features/practice/practice_session_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/pronunciation/drill/drill_builder.dart';
import '../features/pronunciation/drill/drill_screen.dart';
import '../features/pronunciation/pinyin_chart_screen.dart';
import '../features/pronunciation/pronunciation_screen.dart';
import '../features/pronunciation/record_compare_screen.dart';
import '../features/reflex/reflex_screen.dart';
import '../features/review/review_screen.dart';
import '../features/review/review_session_screen.dart';
import '../features/review/session/session_builder.dart';
import '../features/sentence/sentence_session_screen.dart';
import '../features/sentence/sentence_task.dart';
import '../features/shadowing/shadowing_list_screen.dart';
import '../features/shadowing/shadowing_screen.dart';
import '../features/writing/writing_screen.dart';
import 'routes.dart';
import 'strings.dart';

part 'router.g.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.learn,
    // Web: tải lại trang giữa phiên học thì về màn chính. Mở thẳng màn con sẽ
    // không có màn nào phía dưới để nút đóng quay về.
    overridePlatformDefaultLocation: kIsWeb,
    routes: [
      // 4 tab, mỗi tab giữ stack điều hướng riêng (IndexedStack).
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.learn, builder: (_, _) => const PathScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.review, builder: (_, _) => const ReviewScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.dictionary,
              builder: (_, _) => const DictionaryScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.me, builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),
      // Màn toàn màn hình, nằm trên bottom nav.
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.wordPattern,
        builder: (_, state) => CenteredPage(child: WordDetailScreen(wordId: state.pathParameters['id']!)),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.sessionPattern,
        builder: (_, state) => CenteredPage(child: ReviewSessionScreen(
          mode: SessionMode.values.byName(state.pathParameters['mode']!),
          limit: int.tryParse(state.uri.queryParameters['limit'] ?? ''),
        )),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.lessonPattern,
        builder: (_, state) => CenteredPage(child: LessonScreen(lessonId: state.pathParameters['id']!)),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.writePattern,
        builder: (_, state) => CenteredPage(child: WritingScreen(wordId: state.pathParameters['id']!)),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.daily,
        builder: (_, _) => const CenteredPage(child: DailyScreen()),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.reflex,
        builder: (_, _) => const CenteredPage(child: ReflexScreen()),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.sentencesPattern,
        builder: (_, state) => CenteredPage(child: SentenceSessionScreen(
          skill: SentenceSkill.values.byName(state.pathParameters['skill']!),
          level: SentenceLevel.values.asNameMap()[state.uri.queryParameters['level']] ??
              SentenceLevel.auto,
          size: int.tryParse(state.uri.queryParameters['size'] ?? '') ??
              SentenceSessionScreen.defaultSize,
        )),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.shadowing,
        builder: (_, _) => const CenteredPage(child: ShadowingListScreen()),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.shadowingPattern,
        builder: (_, state) => CenteredPage(child: ShadowingScreen(lessonId: state.pathParameters['id']!)),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.decks,
        builder: (_, _) => const CenteredPage(child: DecksScreen()),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.deckPattern,
        builder: (_, state) => CenteredPage(child: DeckDetailScreen(deckId: state.pathParameters['id']!)),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.practicePattern,
        builder: (_, state) => CenteredPage(child: PracticeSessionScreen(
          deckId: state.pathParameters['id']!,
          mode: PracticeMode.values.byName(state.pathParameters['mode']!),
          limit: int.tryParse(state.uri.queryParameters['limit'] ?? ''),
          weakOnly: state.uri.queryParameters['weak'] == '1',
        )),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.pronunciation,
        builder: (_, _) => const CenteredPage(child: PronunciationScreen()),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.pinyinChart,
        builder: (_, _) => const CenteredPage(maxWidth: 1100, child: PinyinChartScreen()),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.drillPattern,
        builder: (_, state) => CenteredPage(child: DrillScreen(kind: DrillKind.parse(state.pathParameters['kind']!))),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: Routes.recordPath,
        builder: (_, state) => CenteredPage(child: RecordCompareScreen(
          hanzi: state.uri.queryParameters['hanzi'] ?? '',
          pinyin: state.uri.queryParameters['pinyin'] ?? '',
        )),
      ),
    ],
  );
}

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.shell});

  final StatefulNavigationShell shell;

  /// Từ bề ngang này trở lên thì đặt menu bên trái thay vì dưới đáy.
  static const _railBreakpoint = 840.0;
  static const _railLabelBreakpoint = 1100.0;

  static const _tabs = [
    (Icons.route_outlined, Icons.route_rounded, S.tabLearn),
    (Icons.style_outlined, Icons.style_rounded, S.tabReview),
    (Icons.search_rounded, Icons.manage_search_rounded, S.tabDictionary),
    (Icons.person_outline_rounded, Icons.person_rounded, S.tabMe),
  ];

  void _open(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= _railBreakpoint) return _wideLayout(extended: width >= _railLabelBreakpoint);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _open,
        destinations: [
          for (final (icon, selectedIcon, label) in _tabs)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selectedIcon),
              label: label,
            ),
        ],
      ),
    );
  }

  Widget _wideLayout({required bool extended}) => Scaffold(
        body: Row(children: [
          NavigationRail(
            extended: extended,
            minExtendedWidth: 200,
            labelType: extended ? null : NavigationRailLabelType.all,
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _open,
            destinations: [
              for (final (icon, selectedIcon, label) in _tabs)
                NavigationRailDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(selectedIcon),
                  label: Text(label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: CenteredPage(maxWidth: 860, child: shell)),
        ]),
      );
}
