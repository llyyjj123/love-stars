import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/mascot.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/state_view.dart';

/// 首页
///
/// 布局对照 Figma「01 首页 · v2」：
///   问候卡 → 余额卡 → 抽卡卡 → 四格入口 → 今天的小事 → 我正在做
///
/// 数据全部走现有 provider，不新增接口。
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final both = ref.watch(bothWalletsProvider);
    final systemTask = ref.watch(systemTaskProvider);
    final pending = ref.watch(pendingConfirmProvider);
    final tasks = ref.watch(tasksProvider('assigned'));

    return GradientScaffold(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletProvider);
          ref.invalidate(bothWalletsProvider);
          ref.invalidate(tasksProvider);
          ref.invalidate(doneTasksProvider);
          ref.invalidate(pendingConfirmProvider);
          ref.invalidate(systemTaskProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _GreetingCard(
              myName: session?.user?.displayName ?? '',
              partnerName: session?.partner?.displayName ?? '',
            ),
            const SizedBox(height: 12),
            both.when(
              data: (w) => _BalanceCard(
                mine: '${w["mine"] ?? 0}',
                partner: '${w["partner"] ?? 0}',
                weekGain: '${w["weekGain"] ?? 0}',
                mascot: myMascotAsset(session?.user?.username),
                onLedger: () => context.push('/me/ledger'),
              ),
              loading: () => const SizedBox(
                height: 104,
                child: StateView.loading(),
              ),
              error: (e, _) => SizedBox(
                height: 104,
                child: StateView.error(
                  message: '余额没取到，下拉试试',
                  onAction: () => ref.invalidate(bothWalletsProvider),
                ),
              ),
            ),
            const SizedBox(height: 12),
            systemTask.when(
              data: (task) => _SystemTaskCard(
                task: task,
                onTap: () {
                  if (task == null) {
                    context.go('/tasks');
                  } else {
                    context.push('/tasks/${task.id}');
                  }
                },
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _quickEntry(context, '签到', AppIcons.calendar,
                    () => context.push('/checkin')),
                const SizedBox(width: 12),
                _quickEntry(context, '发布', AppIcons.addCircleOutline,
                    () => context.push('/tasks/new')),
                const SizedBox(width: 12),
                _quickEntry(context, '物品', AppIcons.gift,
                    () => context.go('/items')),
                const SizedBox(width: 12),
                _quickEntry(context, '送星星', AppIcons.favorite,
                    () => context.push('/me/gift')),
              ],
            ),
            const SizedBox(height: 20),
            pending.when(
              data: (list) => list.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(title: '今天的小事', count: list.length),
                        const SizedBox(height: 8),
                        for (final t in list.take(2)) ...[
                          _PendingCard(
                            task: t,
                            partnerUsername: session?.partner?.username,
                            onTap: () => context.push('/tasks/${t.id}'),
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 12),
                      ],
                    ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            tasks.when(
              data: (list) => list.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(title: '我正在做', count: list.length),
                        const SizedBox(height: 8),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0;
                                  i < list.length && i < 3;
                                  i++) ...[
                                if (i > 0)
                                  const Divider(
                                      height: 1, color: AppColors.soft),
                                _TaskRow(task: list[i]),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickEntry(
    BuildContext context,
    String label,
    String icon,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 10),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.tag),
                border: Border.all(
                  color: AppColors.ink,
                  width: AppStroke.thin,
                ),
              ),
              child: Center(
                child: AppIcon(icon, size: 18, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.text2),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 问候卡：头像 + 名字 + 副标题 + 熊兔吉祥物
// ============================================================
class _GreetingCard extends StatelessWidget {
  final String myName;
  final String partnerName;

  const _GreetingCard({required this.myName, required this.partnerName});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.soft,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.ink, width: AppStroke.strong),
            ),
            child: Center(
              child: Text(
                myName.isEmpty ? '我' : myName.substring(0, 1),
                style: AppText.title,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '我们的小家',
                        style: AppText.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    SvgPicture.asset(
                      'assets/stickers/sticker-star.svg',
                      width: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const AppIcon(AppIcons.favorite,
                        size: 11, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${myName} 和 ${partnerName} · 今天也一起攒星星',
                        style: AppText.caption,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SvgPicture.asset(
            'assets/illustrations/mascot-pair-happy.svg',
            width: 76,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 余额卡：双方余额 + 本周我 + 账本入口
// ============================================================
class _BalanceCard extends StatelessWidget {
  final String mine;
  final String partner;
  final String weekGain;
  final String mascot;
  final VoidCallback onLedger;

  const _BalanceCard({
    required this.mine,
    required this.partner,
    required this.weekGain,
    required this.mascot,
    required this.onLedger,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        children: [
          Row(
            children: [
              SvgPicture.asset(mascot, width: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('我的小星星', style: AppText.caption),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(mine, style: AppText.num28),
                          const SizedBox(width: 3),
                          const Text('颗', style: AppText.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.soft),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TA 的小星星', style: AppText.caption),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(partner, style: AppText.num28),
                          const SizedBox(width: 3),
                          const Text('颗', style: AppText.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.soft),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('本周我 +${weekGain}', style: AppText.caption),
              const Spacer(),
              GestureDetector(
                onTap: onLedger,
                child: const Text(
                  '星星账本 ›',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.primaryDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 抽卡卡：无系统任务时引导抽卡，有则显示当前任务
// ============================================================
class _SystemTaskCard extends StatelessWidget {
  final Task? task;
  final VoidCallback onTap;

  const _SystemTaskCard({required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.soft,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.sunny,
              borderRadius: BorderRadius.circular(AppRadius.tag),
              border: Border.all(color: AppColors.ink, width: AppStroke.thin),
            ),
            child: Center(
              child: AppIcon(AppIcons.sparkle, size: 18, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task == null ? '不知道做什么？抽一个小任务' : task!.title,
                  style: AppText.labelBold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  task == null
                      ? '今日的小任务，完成后等 TA 确认'
                      : '完成 +${task!.reward} 星',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.tag),
              border: Border.all(color: AppColors.ink, width: AppStroke.base),
              boxShadow: AppShadow.tagList,
            ),
            child: Text(
              task == null ? '抽一个' : '查看',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 区块标题：标题 + 计数徽章
// ============================================================
class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: AppText.title),
        if (count > 0) ...[
          const SizedBox(width: 8),
          Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${count}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.surface,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ============================================================
// 待确认卡：标签 + 任务名 + 奖励 + 探头小兔
// ============================================================
class _PendingCard extends StatelessWidget {
  final Task task;
  final String? partnerUsername;
  final VoidCallback onTap;

  const _PendingCard({
    required this.task,
    required this.partnerUsername,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.soft,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrutalTag(label: '待确认', tone: BrutalTagTone.warn),
              const Spacer(),
              Text(
                '+${task.reward} ★',
                style: const TextStyle(
                  fontFamily: AppFont.display,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 4),
              SvgPicture.asset(
                partnerMascotAsset(partnerUsername, pose: 'peek'),
                width: 32,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('TA 完成了「${task.title}」', style: AppText.headline),
          const SizedBox(height: 4),
          const Text('你点头，星星就归 TA 啦', style: AppText.caption),
        ],
      ),
    );
  }
}

// ============================================================
// 任务行：勾选圆点 + 标题 + 状态 + 奖励
// ============================================================
class _TaskRow extends StatelessWidget {
  final Task task;

  const _TaskRow({required this.task});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/tasks/${task.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.ink,
                  width: AppStroke.base,
                ),
              ),
              child: Center(
                child: AppIcon(AppIcons.check, size: 12, color: AppColors.ink),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title, style: AppText.bodyBold),
                  const SizedBox(height: 2),
                  Text(task.statusLabel, style: AppText.caption),
                ],
              ),
            ),
            Text(
              '+${task.reward}',
              style: const TextStyle(
                fontFamily: AppFont.display,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 2),
            SvgPicture.asset('assets/stickers/sticker-star.svg', width: 12),
            const SizedBox(width: 6),
            const AppIcon(AppIcons.chevronRight,
                size: 14, color: AppColors.text3),
          ],
        ),
      ),
    );
  }
}
