import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_stars/core/theme/app_theme.dart';
import 'package:love_stars/core/theme/tokens.dart';
import 'package:love_stars/data/models/models.dart';
import 'package:love_stars/data/models/paged_result.dart';
import 'package:love_stars/data/providers/providers.dart';
import 'package:love_stars/features/tasks/tasks_page.dart';

class _EmptyDoneNotifier extends DoneTasksNotifier {
  @override
  Future<PagedResult<Task>> build() async =>
      const PagedResult<Task>(items: [], nextCursor: null, total: 0);
}

void main() {
  Widget buildTasks(Size size) {
    Task mk(String id, String title, int reward, String status) => Task(
          id: id,
          origin: 'custom',
          publisherId: 'user-a',
          assigneeId: 'user-a',
          title: title,
          reward: reward,
          status: status,
        );
    return ProviderScope(
      overrides: [
        walletProvider.overrideWith(
          (ref) async => const Wallet(balance: 99999, escrowed: 999),
        ),
        systemTaskProvider.overrideWith((ref) async => null),
        checkInStateProvider.overrideWith(
          (ref) async => {'currentStreak': 99, 'today': '2026-12-04', 'lastDateKey': '2026-12-03'},
        ),
        pendingConfirmProvider.overrideWith((ref) async => [
          mk('p1', '一个非常非常长的任务标题用来测试窄屏溢出情况', 999, 'submitted'),
        ]),
        doneTasksProvider.overrideWith(() => _EmptyDoneNotifier()),
        tasksProvider.overrideWith(
          (ref, scope) async => scope == 'assigned'
              ? [mk('t1', '同样很长的任务标题用来测试省略号', 99, 'accepted')]
              : scope == 'published'
                  ? [mk('t3', '我发布的超长任务标题测试', 88, 'submitted')]
                  : <Task>[],
        ),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: MediaQuery(
              data: MediaQueryData(size: size),
              child: const TasksPage(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('任务中心窄屏 320 不溢出', (tester) async {
    tester.view.physicalSize = const Size(640, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildTasks(const Size(320, 1500)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('任务中心宽屏 600 不溢出', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildTasks(const Size(600, 1500)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
