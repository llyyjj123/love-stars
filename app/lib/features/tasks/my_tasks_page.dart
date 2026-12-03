import 'package:flutter/material.dart';
import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';
import 'tasks_page.dart';

/// 「我的任务」—— 从我的页进入的任务中心（带返回箭头）
class MyTasksPage extends StatelessWidget {
  const MyTasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '我的任务', onBack: () => popOrHome(context)),
          const Expanded(child: TasksPage(embedded: true)),
        ],
      ),
    );
  }
}
