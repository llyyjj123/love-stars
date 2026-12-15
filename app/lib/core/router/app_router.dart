import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/providers/providers.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/boot_page.dart';
import '../../features/gifts/gift_page.dart';
import '../../features/gifts/gift_success_page.dart';
import '../../features/gifts/notes_page.dart';
import '../../features/checkin/checkin_page.dart';
import '../../features/home/home_page.dart';
import '../../features/items/fulfill_page.dart';
import '../../features/items/items_page.dart';
import '../../features/items/redeem_success_page.dart';
import '../../features/items/redemption_detail_page.dart';
import '../../features/profile/ledger_page.dart';
import '../../features/profile/memories_page.dart';
import '../../features/profile/profile_page.dart';
import '../../features/profile/settings_page.dart';
import '../../features/shell.dart';
import '../../features/tasks/my_tasks_page.dart';
import '../../features/tasks/publish_task_page.dart';
import '../../features/tasks/task_detail_page.dart';
import '../../features/tasks/tasks_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // 初始值必须是空串：首帧重定向会先按「恢复中」把页面送到 /boot，
  // 若初始就写成 'out'，bootstrap 完成后进入未登录态时 key 仍是 'out'，
  // refreshListenable 不会通知，路由永远停在 /boot（表现为卡在「正在回家…」）。
  final notifier = ValueNotifier<String>('');
  String stateKeyOf(AsyncValue<Session> s) => s.isLoading
      ? 'loading'
      : s.hasError
          ? 'error'
          : (s.hasValue && s.value!.isLoggedIn) ? 'in' : 'out';
  ref.listen(sessionProvider, (prev, next) {
    // 登录态或 loading/error 状态变化都要通知路由重新判断
    final key = stateKeyOf(next);
    if (notifier.value != key) notifier.value = key;
  });

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final here = state.matchedLocation;
      final goingToLogin = here == '/login';
      final goingToOffline = here == '/offline';
      final goingToBoot = here == '/boot';

      // 启动恢复中：先停在启动页，避免闪一下登录页。
      // 登录提交时的 loading 不算启动恢复，不能把人送去 /boot。
      final restoring = ref.read(sessionProvider.notifier).restoring;
      if (session.isLoading && restoring) {
        // 离线页重试时保持原地（页面自己有「重试中」状态）
        if (goingToOffline || goingToBoot) return null;
        return '/boot';
      }

      // 启动时网络/服务端错误：保留 token，展示离线重试页。
      // 登录失败（error 也一样）不能跳离线页，要让登录页自己显示错误。
      final startupFailed = ref.read(sessionProvider.notifier).startupFailed;
      if (session.hasError && startupFailed) {
        return goingToOffline ? null : '/offline';
      }

      final logged = session.hasValue && session.value!.isLoggedIn;
      if (!logged && !goingToLogin) return '/login';
      if (logged && (goingToLogin || goingToOffline || goingToBoot)) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/boot', builder: (_, __) => const BootPage()),
      GoRoute(path: '/offline', builder: (_, __) => const OfflinePage()),

      // 带底部 Tab 的主框架
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child, location: state.uri.path),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const HomePage()),
          GoRoute(path: '/tasks', builder: (_, __) => const TasksPage()),
          GoRoute(path: '/items', builder: (_, __) => const ItemsPage()),
          GoRoute(path: '/me', builder: (_, __) => const ProfilePage()),
        ],
      ),

      // 全屏页（无 Tab）
      GoRoute(path: '/checkin', builder: (_, __) => const CheckinPage()),
      GoRoute(path: '/tasks/new', builder: (_, __) => const PublishTaskPage()),
      GoRoute(
        path: '/tasks/:id',
        builder: (_, state) => TaskDetailPage(taskId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/items/success', builder: (_, __) => const RedeemSuccessPage()),
      GoRoute(
        path: '/items/fulfill/:id',
        builder: (_, state) => FulfillPage(redemptionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/items/redemption/:id',
        builder: (_, state) => RedemptionDetailPage(redemptionId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/me/ledger', builder: (_, __) => const LedgerPage()),
      GoRoute(path: '/me/memories', builder: (_, __) => const MemoriesPage()),
      GoRoute(path: '/me/gift', builder: (_, __) => const GiftPage()),
      GoRoute(
        path: '/me/gift/success',
        builder: (_, state) => GiftSuccessPage(
          amount: int.tryParse(state.uri.queryParameters['amount'] ?? '') ?? 0,
        ),
      ),
      GoRoute(path: '/me/notes', builder: (_, __) => const NotesPage()),
      GoRoute(path: '/me/tasks', builder: (_, __) => const MyTasksPage()),
      GoRoute(path: '/me/settings', builder: (_, __) => const SettingsPage()),
    ],
  );
});
