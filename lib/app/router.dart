import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/flowly_bottom_nav.dart';
import '../features/expenses/presentation/money_screen.dart';
import '../features/habits/presentation/habits_screen.dart';
import '../features/notes/presentation/notes_screen.dart';
import '../features/quick_add/presentation/quick_add_sheet.dart';
import '../features/reminders/presentation/reminders_screen.dart';
import '../features/settings/presentation/more_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/subscriptions/presentation/subscriptions_screen.dart';
import '../features/tasks/presentation/tasks_screen.dart';
import '../features/today/presentation/today_screen.dart';
import '../features/updater/presentation/update_dialog.dart';
import '../features/work/presentation/work_screen.dart';
import 'providers.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

CustomTransitionPage<void> _flowlyPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/today',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _FlowlyShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/today',
              pageBuilder: (c, s) => _flowlyPage(s, const TodayScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/tasks',
              pageBuilder: (c, s) => _flowlyPage(s, const TasksScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/money',
              pageBuilder: (c, s) => _flowlyPage(s, const MoneyScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/work',
              pageBuilder: (c, s) => _flowlyPage(s, const WorkScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/more',
              pageBuilder: (c, s) => _flowlyPage(s, const MoreScreen()),
              routes: [
                GoRoute(
                  path: 'notes',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (c, s) => _flowlyPage(s, const NotesScreen()),
                ),
                GoRoute(
                  path: 'reminders',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (c, s) =>
                      _flowlyPage(s, const RemindersScreen()),
                ),
                GoRoute(
                  path: 'subscriptions',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (c, s) =>
                      _flowlyPage(s, const SubscriptionsScreen()),
                ),
                GoRoute(
                  path: 'habits',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (c, s) => _flowlyPage(s, const HabitsScreen()),
                ),
                GoRoute(
                  path: 'settings',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (c, s) => _flowlyPage(s, const SettingsScreen()),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

class _FlowlyShell extends ConsumerStatefulWidget {
  const _FlowlyShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<_FlowlyShell> createState() => _FlowlyShellState();
}

class _FlowlyShellState extends ConsumerState<_FlowlyShell> {
  bool _checkedUpdate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdateOnce());
  }

  Future<void> _checkForUpdateOnce() async {
    if (_checkedUpdate || !mounted) return;
    _checkedUpdate = true;
    try {
      final db = ref.read(databaseProvider);
      final skipped = await db.getSetting('skipped_update_version');
      final update = await ref
          .read(updateServiceProvider)
          .checkForUpdate(skippedVersion: skipped.isEmpty ? null : skipped);
      if (update != null && mounted) {
        await showUpdateAvailableSheet(context, update);
      }
    } catch (_) {
      // Offline-first: never disturb user if update check fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: widget.navigationShell,
      bottomNavigationBar: FlowlyBottomNav(
        currentIndex: widget.navigationShell.currentIndex,
        onSelect: (index) {
          widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          );
        },
        onQuickAdd: () => showQuickAddSheet(context),
      ),
    );
  }
}
