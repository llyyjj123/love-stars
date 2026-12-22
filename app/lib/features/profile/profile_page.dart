import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/couple.dart';
import '../../core/theme/tokens.dart';
import '../../widgets/app_icon.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final both = ref.watch(bothWalletsProvider);

    return GradientScaffold(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(bothWalletsProvider);
          ref.invalidate(myRedemptionsProvider);
          ref.invalidate(pagedRedemptionsProvider);
          ref.invalidate(daysTogetherProvider);
          ref.invalidate(togetherSinceProvider);
          ref.invalidate(weeklySummaryProvider);
          await ref.read(bothWalletsProvider.future);
        },
        child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('我们', style: AppText.pageTitle),
              ),
              GestureDetector(
                onTap: () => context.push('/me/settings'),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                    border: Border.all(
                        color: AppColors.ink, width: AppStroke.base),
                    boxShadow: AppShadow.tagList,
                  ),
                  child: Center(
                    child: AppIcon(AppIcons.settings,
                        size: 19, color: AppColors.ink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // 情侣卡
          AppCard(
            color: AppColors.soft,
            child: Column(
              children: [
                Row(
                  children: [
                    const BrutalTag(
                      label: '我们',
                      tone: BrutalTagTone.primary,
                      dot: true,
                    ),
                    const Spacer(),
                    Text(_daysTogetherLabel(ref), style: AppText.caption),
                  ],
                ),
                if (_milestone(ref) != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.sunny,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                      border: Border.all(color: AppColors.ink, width: AppStroke.thin),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIcon(AppIcons.sparkle, size: 12, color: AppColors.ink),
                        const SizedBox(width: 4),
                        Text(_milestone(ref)!, style: AppText.labelBold),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _avatar(session?.user?.displayName ?? '我', true),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: SvgPicture.asset(
                        'assets/stickers/sticker-heart.svg',
                        width: 26,
                      ),
                    ),
                    _avatar(session?.partner?.displayName ?? 'TA', false),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('把普通的一天，过成我们的小日子。', style: AppText.label),
                const SizedBox(height: 16),
                const Divider(height: 1, color: AppColors.soft),
                const SizedBox(height: 12),
                both.when(
                  data: (w) => Row(
                    children: [
                      Expanded(child: _stat('我的小星星', '${w['mine']}', '颗')),
                      Expanded(child: _stat('TA 的小星星', '${w['partner']}', '颗')),
                      Expanded(child: _stat('本周我', _weekGain(ref), '', color: AppColors.sunnyDeep)),
                    ],
                  ),
                  loading: () => const _StatLoading(),
                  error: (e, _) => GestureDetector(
                    onTap: () => ref.invalidate(bothWalletsProvider),
                    child: const Text(
                      '数据没取到，点此重试',
                      style: TextStyle(fontSize: 12, color: AppColors.coral),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 本周小结（只显示本周数字）
          const _WeeklyCard(),
          const SizedBox(height: 14),

          // 送星星 / 账本
          BrutalButton(
            label: '送 TA 星星',
            icon: Icons.favorite,
            onPressed: () => context.push('/me/gift'),
          ),
          const SizedBox(height: 10),
          BrutalButton(
            label: '星星账本',
            tone: BrutalButtonTone.secondary,
            onPressed: () => context.push('/me/ledger'),
          ),
          const SizedBox(height: 14),

          // 菜单
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _menuItem(context, AppIcons.stickyNote, '小纸条', '送星星时写下的话或照片', '/me/notes'),
                const Divider(height: 1, color: AppColors.soft),
                _menuItem(context, AppIcons.receiptLong, '星星账本', '每一颗都有来处', '/me/ledger'),
                const Divider(height: 1, color: AppColors.soft),
                _menuItem(context, AppIcons.checklist, '我的任务', '我发布的和我在做的', '/me/tasks'),
                const Divider(height: 1, color: AppColors.soft),
                _menuItem(context, AppIcons.gift, '我的兑换', '用星星换的小确幸', '/items'),
                const Divider(height: 1, color: AppColors.soft),
                _menuItem(context, AppIcons.photoLibrary, '回忆相册', '兑现照片和任务里的合照', '/me/memories'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          const SizedBox(height: 16),

          Center(
            child: TextButton(
              onPressed: () async {
                await ref.read(sessionProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              child: const Text(
                '退出登录',
                style: TextStyle(color: AppColors.text3, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// 在一起的天数：纪念日由服务端 `/me` 的 togetherSince 给出，
  /// 客户端只做天数换算，不写死日期。
  String _daysTogetherLabel(WidgetRef ref) {
    final days = ref.watch(daysTogetherProvider).valueOrNull ?? 0;
    return days > 0 ? '在一起 $days 天' : '还没设置纪念日';
  }

  /// 里程碑文案：100/200/365/520/1000 天与每个周年；不是特别的日子返回 null
  String? _milestone(WidgetRef ref) {
    final days = ref.watch(daysTogetherProvider).valueOrNull ?? 0;
    return milestoneText(days);
  }

  /// 本周获得的星星（服务端 /wallets 返回 weekGain）
  String _weekGain(WidgetRef ref) {
    final w = ref.watch(bothWalletsProvider).valueOrNull;
    final g = (w?['weekGain'] as num?)?.toInt() ?? 0;
    return g > 0 ? '+$g' : '$g';
  }

  Widget _avatar(String name, bool isMe) {
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: isMe ? AppColors.sunny : AppColors.soft,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: AppStroke.strong),
            boxShadow: AppShadow.tagList,
          ),
          child: Center(
            child: Text(
              name.isEmpty ? '★' : name.substring(0, 1),
              style: const TextStyle(
                fontFamily: AppFont.display,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(isMe ? '我' : 'TA', style: AppText.caption),
      ],
    );
  }

  Widget _stat(String label, String value, String unit, {Color? color}) {
    return Column(
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontFamily: AppFont.display,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color ?? AppColors.ink,
                ),
              ),
              if (unit.isNotEmpty) Text(unit, style: AppText.caption),
            ],
          ),
        ),
      ],
    );
  }

  Widget _menuItem(BuildContext context, String icon, String title, String sub, String route) {
    return InkWell(
      onTap: () => context.push(route),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.tag),
                border:
                    Border.all(color: AppColors.ink, width: AppStroke.thin),
              ),
              child: Center(
                child: AppIcon(icon, size: 17, color: AppColors.ink),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.labelBold),
                  const SizedBox(height: 1),
                  Text(sub, style: AppText.caption),
                ],
              ),
            ),
            const AppIcon(AppIcons.chevronRight, size: 16, color: AppColors.text3),
          ],
        ),
      ),
    );
  }
}



/// 本周小结：赚星 / 花星 / 完成任务 / 兑换次数 + 等我兑现
class _WeeklyCard extends ConsumerWidget {
  const _WeeklyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(weeklySummaryProvider);

    return AppCard(
      child: summary.when(
        data: (s) {
          final earned = (s['earned'] as num?)?.toInt() ?? 0;
          final spent = (s['spent'] as num?)?.toInt() ?? 0;
          final tasksDone = (s['tasksDone'] as num?)?.toInt() ?? 0;
          final redemptions = (s['redemptions'] as num?)?.toInt() ?? 0;
          final pendingInbox = (s['pendingInbox'] as num?)?.toInt() ?? 0;
          final weekStart = s['weekStart'] as String? ?? '';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('本周小结', style: AppText.title),
                  const Spacer(),
                  if (weekStart.isNotEmpty)
                    Text('从 $weekStart 起', style: AppText.caption),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _weeklyStat('赚了', '+$earned', AppColors.sunnyDeep)),
                  Expanded(child: _weeklyStat('花了', '$spent', AppColors.primary)),
                  Expanded(child: _weeklyStat('完成任务', '$tasksDone', AppColors.ink)),
                  Expanded(child: _weeklyStat('兑换', '$redemptions', AppColors.ink)),
                ],
              ),
              if (pendingInbox > 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const AppIcon(AppIcons.infoOutline, size: 13, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('现在还有 $pendingInbox 件等你兑现',
                          style: AppText.caption),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
        loading: () => const SizedBox(
          height: 92,
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        error: (e, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('本周小结', style: AppText.title),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => ref.invalidate(weeklySummaryProvider),
              child: const Text('本周小结没取到，点此重试',
                  style: TextStyle(fontSize: 12, color: AppColors.coral)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weeklyStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontFamily: AppFont.display,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// 统计区加载占位
class _StatLoading extends StatelessWidget {
  const _StatLoading();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 36,
                  height: 18,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
