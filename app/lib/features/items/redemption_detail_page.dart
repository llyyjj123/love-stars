import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';
import '../../widgets/state_view.dart';

/// 兑换详情 —— 看兑现照片、留言、时间
class RedemptionDetailPage extends ConsumerWidget {
  final String redemptionId;
  const RedemptionDetailPage({super.key, required this.redemptionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myRedemptionsProvider);
    final inbox = ref.watch(inboxRedemptionsProvider);
    final myId = ref.watch(sessionProvider).value?.user?.id;

    Redemption? r;
    bool inMine = false;
    bool inInbox = false;
    for (final x in mine.value ?? const <Redemption>[]) {
      if (x.id == redemptionId) {
        r = x;
        inMine = true;
        break;
      }
    }
    if (r == null) {
      for (final x in inbox.value ?? const <Redemption>[]) {
        if (x.id == redemptionId) {
          r = x;
          inInbox = true;
          break;
        }
      }
    }

    // 角色决定文案：我是兑换人 → 「我留的话」/「TA 说」
    final iAmRedeemer = inMine || (!inInbox && myId != null);
    final myNoteLabel = iAmRedeemer ? '我留的话' : 'TA 留的话';
    final theirNoteLabel = iAmRedeemer ? 'TA 说' : '我说';

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '兑换详情', onBack: () => popOrHome(context)),
          Expanded(
            child: r == null
                ? const StateView.empty(
                    title: '记录不存在',
                    message: '这笔兑换可能已被清理',
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      // 物品头
                      AppCard(
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.soft,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.card),
                                border: Border.all(
                                    color: AppColors.ink,
                                    width: AppStroke.thin),
                              ),
                              child: Center(
                                child: Text(r.itemEmoji ?? '★',
                                    style: const TextStyle(fontSize: 26)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.itemName, style: AppText.title),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${r.createdAt.month} 月 ${r.createdAt.day} 日兑换 · ${r.quantity} 件',
                                    style: AppText.caption,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${r.totalStars} ★',
                                  style: const TextStyle(
                                    fontFamily: AppFont.display,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.sunnyDeep,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                BrutalTag(
                                  label: r.isPending ? '待兑现' : '已兑现',
                                  tone: r.isPending
                                      ? BrutalTagTone.warn
                                      : BrutalTagTone.done,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 兑现照片
                      if (r.isPending)
                        Container(
                          height: 160,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(
                                color: AppColors.primary,
                                width: AppStroke.base),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const AppIcon(AppIcons.photoCamera,
                                    size: 32, color: AppColors.primary),
                                const SizedBox(height: 8),
                                Text(
                                  iAmRedeemer ? '等 TA 拍一张照片' : '轮到你拍一张照片',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  iAmRedeemer ? '兑现后照片会出现在这里' : '去「待我兑现」里拍照兑现',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (r.photoUrl != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(left: 4, bottom: 8),
                              child: Row(
                                children: [
                                  AppIcon(AppIcons.heart,
                                      size: 11, color: AppColors.primary),
                                  SizedBox(width: 4),
                                  Text('兑现照片', style: AppText.labelBold),
                                ],
                              ),
                            ),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.card),
                              child: Image.network(
                                r.photoUrl!,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return Container(
                                    height: 240,
                                    color: AppColors.soft,
                                    child: const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stack) =>
                                    Container(
                                  height: 180,
                                  decoration: BoxDecoration(
                                    color: AppColors.soft,
                                    borderRadius: BorderRadius.circular(
                                        AppRadius.card),
                                  ),
                                  child: const Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        AppIcon(AppIcons.brokenImage,
                                            size: 28,
                                            color: AppColors.text3),
                                        SizedBox(height: 6),
                                        Text('照片加载失败',
                                            style: AppText.caption),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (r.fulfilledAt != null)
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 8, left: 4),
                                child: Text(
                                  '兑现于 ${r.fulfilledAt!.month} 月 ${r.fulfilledAt!.day} 日',
                                  style: AppText.caption,
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(height: 14),

                      // 我留的言
                      if (r.note != null && r.note!.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 6),
                          child: Text(myNoteLabel, style: AppText.labelBold),
                        ),
                        AppCard(
                          color: AppColors.soft,
                          child: Text('「${r.note}」', style: AppText.body),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // TA 的留言
                      if (r.fulfillNote != null &&
                          r.fulfillNote!.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 6),
                          child: Text(theirNoteLabel, style: AppText.labelBold),
                        ),
                        AppCard(
                          color: AppColors.soft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SvgPicture.asset(
                                'assets/stickers/sticker-heart.svg',
                                width: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('「${r.fulfillNote}」',
                                    style: AppText.body),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      const SizedBox(height: 16),
                      const Center(
                        child: Text('兑换后星星已销毁，不能退回',
                            style: AppText.caption),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
