import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';

/// 兑换成功
class RedeemSuccessPage extends ConsumerWidget {
  const RedeemSuccessPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myRedemptionsProvider);
    final latest = mine.valueOrNull?.isNotEmpty == true ? mine.valueOrNull!.first : null;
    final wallet = ref.watch(walletProvider);

    return GradientScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: NavBack(
              icon: AppIcons.close,
              onTap: () => context.go('/items'),
            ),
          ),
          const SizedBox(height: 30),

          // 大图标 + 散落贴纸
          Center(
            child: SizedBox(
              height: 160,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.sunny,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppColors.ink, width: AppStroke.strong),
                      boxShadow: AppShadow.cardList,
                    ),
                    child: Center(
                      child: Text(
                        latest?.itemEmoji ?? '★',
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 8,
                    child: SvgPicture.asset(
                      'assets/stickers/sticker-star.svg',
                      width: 26,
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 20,
                    child: SvgPicture.asset(
                      'assets/stickers/sticker-heart.svg',
                      width: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Center(
            child: Text('${latest?.itemName ?? "兑换"}好啦',
                style: AppText.display, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 6),
          Center(
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: AppText.label,
                children: [
                  const TextSpan(text: '用 '),
                  TextSpan(
                    text: '${latest?.totalStars ?? 0} 颗星',
                    style: const TextStyle(
                      fontFamily: AppFont.display,
                      color: AppColors.sunnyDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(text: ' 换的，已经告诉 TA 啦'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: BrutalTag(label: '已通知 TA 来兑现', tone: BrutalTagTone.done),
          ),
          const SizedBox(height: 26),

          // 余额对比
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: _col('兑换前',
                      '${{(wallet.valueOrNull?.balance ?? 0) + (latest?.totalStars ?? 0)}}'),
                ),
                SvgPicture.asset(
                  'assets/stickers/sticker-heart.svg',
                  width: 24,
                ),
                Expanded(
                  child: _col('兑换后', '${wallet.valueOrNull?.balance ?? 0}',
                      highlight: true, delta: latest?.totalStars),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 兑换卡
          if (latest != null)
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(AppRadius.btn),
                      border: Border.all(
                          color: AppColors.ink, width: AppStroke.thin),
                    ),
                    child: Center(
                      child: Text(latest.itemEmoji ?? '★',
                          style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${latest.itemName} · 待兑现',
                            style: AppText.labelBold),
                        const Text('TA 兑现后记得拍张照', style: AppText.caption),
                      ],
                    ),
                  ),
                  Text(
                    '${latest.totalStars} ★',
                    style: const TextStyle(
                      fontFamily: AppFont.display,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.sunnyDeep,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const BrutalTag(label: '待兑现', tone: BrutalTagTone.warn),
                ],
              ),
            ),
          const SizedBox(height: 20),

          BrutalButton(
            label: '好啦',
            onPressed: () => context.go('/items'),
          ),
          const SizedBox(height: 10),
          Center(
            child: GestureDetector(
              onTap: () => context.go('/items'),
              child: const Text(
                '查看我的兑换 ›',
                style: TextStyle(fontSize: 13, color: AppColors.primaryDeep),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Center(
            child: Text('星星已销毁，但心意会留下', style: AppText.caption),
          ),
        ],
      ),
    );
  }

  Widget _col(String label, String value,
      {bool highlight = false, int? delta}) {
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
              Text(value, style: AppText.num22),
              const Text('颗', style: AppText.caption),
              if (delta != null) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                    border: Border.all(
                        color: AppColors.ink, width: AppStroke.thin),
                  ),
                  child: Text('-$delta',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.primary)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
