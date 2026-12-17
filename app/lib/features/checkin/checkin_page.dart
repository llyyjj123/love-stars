import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/mascot.dart';
import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';
import '../../widgets/state_view.dart';

/// 签到页
///
/// 结构：导航栏 → 页头 → 主卡（连签天数 + 第7天奖励 + 7个日期圈 + 签到按钮）→ 规则卡 → 底部提示
class CheckinPage extends ConsumerStatefulWidget {
  const CheckinPage({super.key});

  @override
  ConsumerState<CheckinPage> createState() => _CheckinPageState();
}

class _CheckinPageState extends ConsumerState<CheckinPage> {
  bool _loading = false;

  Future<void> _checkIn() async {
    setState(() => _loading = true);
    try {
      final r = await ref.read(apiClientProvider).checkIn();
      ref.invalidate(checkInStateProvider);
      ref.invalidate(walletProvider);
      ref.invalidate(bothWalletsProvider);
      ref.invalidate(weeklySummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('签到成功，+${r['gained']} 颗星')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(checkInStateProvider);

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '签到', onBack: () => popOrHome(context)),
          Expanded(
            child: state.when(
              data: (s) {
                final streak = (s['currentStreak'] as num?)?.toInt() ?? 0;
                final today = s['today'] as String? ?? '';
                final signedToday = s['lastDateKey'] == today;
                final nextDay = signedToday ? streak : (streak % 7) + 1;
                final reward = nextDay == 7 ? 5 : 1;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    // 页头
                    Row(
                      children: [
                        SvgPicture.asset(
                          myMascotAsset(
                            ref.watch(sessionProvider).valueOrNull?.user?.username,
                            pose: 'cheer',
                          ),
                          width: 56,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text('今天打个卡',
                                      style: AppText.pageTitle),
                                  const SizedBox(width: 6),
                                  SvgPicture.asset(
                                    'assets/stickers/sticker-heart.svg',
                                    width: 16,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text('每天 1 星 · 第 7 天 +5',
                                  style: AppText.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 主卡
                    AppCard(
                      color: AppColors.soft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const BrutalTag(
                                label: '每日签到',
                                tone: BrutalTagTone.warn,
                                dot: true,
                              ),
                              const Spacer(),
                              Text('本周第 $nextDay 天',
                                  style: AppText.caption),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text('$streak', style: AppText.num36),
                                    const SizedBox(width: 6),
                                    const Text('天',
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: AppColors.text2)),
                                  ],
                                ),
                              ),
                              // 第 7 天奖励预告（规则固定 +5）
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: AppColors.sunny,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppColors.ink,
                                      width: AppStroke.base),
                                  boxShadow: AppShadow.tagList,
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('第 7 天',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.ink)),
                                    Text(
                                      '+5★',
                                      style: TextStyle(
                                        fontFamily: AppFont.display,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // 7 个日期圈
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var i = 1; i <= 7; i++)
                                _dayCircle(
                                  i,
                                  signedToday
                                      ? i <= (streak % 7 == 0 ? 7 : streak % 7)
                                      : i <= (streak % 7),
                                  i == nextDay,
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          BrutalButton(
                            label: signedToday ? '今天已经签过啦' : '签到领 $reward★',
                            onPressed:
                                signedToday || _loading ? null : _checkIn,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 规则卡
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('签到规则', style: AppText.title),
                              const Spacer(),
                              Text('每 7 天循环一次',
                                  style: AppText.caption),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _rule('每天签到 +1 星', '零点刷新，别忘了',
                              AppIcons.check, AppColors.mint),
                          _rule('连续第 7 天额外 +5 星', '中断后从第 1 天重新计数',
                              AppIcons.sparkle, AppColors.sunny),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(_footerHint(streak, signedToday),
                          style: AppText.caption),
                    ),
                  ],
                );
              },
              loading: () => const StateView.loading(),
              error: (e, _) => StateView.error(
                message: '签到状态没取到，点一下重试',
                onAction: () => ref.invalidate(checkInStateProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _footerHint(int streak, bool signedToday) {
    final inCycle = streak % 7;
    final dayAfter = signedToday ? streak : inCycle + 1;
    final left = 7 - (dayAfter % 7 == 0 ? 7 : dayAfter % 7);
    if (signedToday && inCycle == 0 && streak > 0) return '满 7 天啦，明天开始新一轮';
    if (left == 0) return '满 7 天啦，明天开始新一轮';
    if (signedToday) return '已连签 $streak 天，还差 $left 天到第 7 天';
    if (dayAfter == 7) return '今天签完就满 7 天啦';
    return '今天签完是第 $dayAfter 天，还差 $left 天';
  }

  /// 日期圈：完成=实心莓红+白勾，今天=虚线描边+星星，未来=白底描边+数字
  Widget _dayCircle(int day, bool done, bool isToday) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? AppColors.primary
                : (isToday ? AppColors.surface : AppColors.surface),
            border: Border.all(
              color: isToday && !done
                  ? AppColors.primary
                  : (done ? AppColors.ink : AppColors.text3),
              width: isToday && !done ? AppStroke.base : AppStroke.thin,
            ),
            boxShadow: done ? AppShadow.tagList : null,
          ),
          child: Center(
            child: done
                ? const AppIcon(AppIcons.check,
                    size: 16, color: AppColors.surface)
                : (isToday
                    ? const AppIcon(AppIcons.starLine,
                        size: 15, color: AppColors.primary)
                    : Text(
                        '$day',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.text3),
                      )),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isToday ? '今天' : 'D$day',
          style: TextStyle(
            fontSize: 9,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
            color: isToday ? AppColors.primary : AppColors.text3,
          ),
        ),
      ],
    );
  }

  Widget _rule(String title, String sub, String icon, Color tone) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: tone,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.ink, width: AppStroke.thin),
            ),
            child: Center(
              child: AppIcon(icon, size: 15, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.labelBold),
                Text(sub, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
