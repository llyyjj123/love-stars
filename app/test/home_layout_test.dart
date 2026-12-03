import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_stars/core/theme/app_theme.dart';
import 'package:love_stars/core/theme/tokens.dart';
import 'package:love_stars/data/models/models.dart';
import 'package:love_stars/data/providers/providers.dart';
import 'package:love_stars/features/home/home_page.dart';

/// 窄屏与长文案下不能溢出
void main() {
  Widget buildHome({required Size size, required Task pending, required Task task}) {
    return ProviderScope(
      overrides: [
        bothWalletsProvider.overrideWith(
          (ref) async => {'mine': 99999, 'partner': 99999, 'weekGain': 999},
        ),
        systemTaskProvider.overrideWith((ref) async => null),
        pendingConfirmProvider.overrideWith((ref) async => [pending]),
        tasksProvider.overrideWith(
          (ref, scope) async => scope == 'assigned' ? [task] : <Task>[],
        ),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: MediaQuery(
              data: MediaQueryData(size: size),
              child: const HomePage(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('窄屏 320 不溢出', (tester) async {
    tester.view.physicalSize = const Size(640, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildHome(
      size: const Size(320, 700),
      pending: Task(
        id: 't2',
        origin: 'custom',
        publisherId: 'a',
        assigneeId: 'b',
        title: '一个非常非常长的任务标题用来测试溢出情况',
        reward: 999,
        status: 'submitted',
      ),
      task: Task(
        id: 't1',
        origin: 'custom',
        assigneeId: 'a',
        title: '同样很长的任务标题用来测试列表行的省略',
        reward: 99,
        status: 'accepted',
      ),
    ));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 有 overflow 会抛异常，测试自然失败
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏 600 不溢出', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildHome(
      size: const Size(600, 700),
      pending: Task(
        id: 't2',
        origin: 'custom',
        publisherId: 'a',
        assigneeId: 'b',
        title: '洗碗',
        reward: 5,
        status: 'submitted',
      ),
      task: Task(
        id: 't1',
        origin: 'custom',
        assigneeId: 'a',
        title: '倒垃圾',
        reward: 3,
        status: 'accepted',
      ),
    ));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
  });
}
