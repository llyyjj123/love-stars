import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/state_view.dart';

/// 启动页：恢复会话（读取本地 token → /me）期间短暂显示。
///
/// 之前启动时先闪一下登录页再跳首页，这里给一个安静的等待页。
class BootPage extends StatelessWidget {
  const BootPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('我们的小家', style: AppText.display),
            const SizedBox(height: 10),
            const Text('正在回家…', style: AppText.caption),
            const SizedBox(height: 18),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}

/// 启动时网络失败页：保留登录态，点重试重新 bootstrap。
class OfflinePage extends ConsumerStatefulWidget {
  const OfflinePage({super.key});

  @override
  ConsumerState<OfflinePage> createState() => _OfflinePageState();
}

class _OfflinePageState extends ConsumerState<OfflinePage> {
  bool _retrying = false;

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await ref.read(sessionProvider.notifier).bootstrap();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StateView.offline(
              title: '网络开小差了',
              message: '登录状态已经保留，连上网再试一次就好。',
              actionLabel: _retrying ? '重试中…' : '重新连接',
              onAction: _retrying ? null : _retry,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _retrying
                  ? null
                  : () async {
                      await ref.read(sessionProvider.notifier).logout();
                    },
              child: const Text(
                '退出登录',
                style: TextStyle(color: AppColors.text3, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
