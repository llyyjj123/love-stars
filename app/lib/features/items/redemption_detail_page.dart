import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/nav.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/time_format.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_button.dart';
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
    final myId = ref.watch(sessionProvider).valueOrNull?.user?.id;
    final detail = ref.watch(redemptionByIdProvider(redemptionId));

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '兑换详情', onBack: () => popOrHome(context)),
          Expanded(
            child: detail.when(
              loading: () => const StateView.loading(),
              error: (e, _) {
                // 404 = 真的不存在；其他（网络/服务端）给出重试
                final notFound = e is ApiException && e.code == 'REDEMPTION_NOT_FOUND';
                if (notFound) {
                  return const StateView.empty(
                    title: '记录不存在',
                    message: '这笔兑换可能已被清理',
                  );
                }
                return StateView.error(
                  title: '详情没取到',
                  message: '网络开小差了，点一下重试',
                  onAction: () => ref.invalidate(redemptionByIdProvider(redemptionId)),
                );
              },
              data: (r) {
                // 角色决定文案：我是兑换人 → 「我留的话」/「TA 说」
                final iAmRedeemer = r.redeemerId == myId ||
                    (r.redeemerId == null && r.fulfillBy != myId);
                final myNoteLabel = iAmRedeemer ? '我留的话' : 'TA 留的话';
                final theirNoteLabel = iAmRedeemer ? 'TA 说' : '我说';
                return _buildBody(context, ref, r, iAmRedeemer, myNoteLabel, theirNoteLabel);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, Redemption r,
      bool iAmRedeemer, String myNoteLabel, String theirNoteLabel) {
    return ListView(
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
                                    '${formatMonthDay(r.createdAt)}兑换 · ${r.quantity} 件',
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
                                  '兑现于 ${formatMonthDay(r.fulfilledAt!)}',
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

                      // 催一催：只有兑换人、待兑现时出现；24 小时内按钮置灰
                      if (iAmRedeemer && r.isPending) ...[
                        const SizedBox(height: 18),
                        BrutalButton(
                          label: _nudgeLabel(r),
                          icon: Icons.notifications_active_outlined,
                          onPressed: r.canNudge == false
                              ? null
                              : () => _nudge(context, ref, r),
                        ),
                      ],

                      const SizedBox(height: 16),
                      const Center(
                        child: Text('兑换后星星已销毁，不能退回',
                            style: AppText.caption),
                      ),
                    ],
    );
  }

  String _nudgeLabel(Redemption r) {
    if (r.canNudge == true) return '催一催 TA';
    return '已催过';
  }

  Future<void> _nudge(BuildContext context, WidgetRef ref, Redemption r) async {
    try {
      await ref.read(apiClientProvider).nudge(r.id);
      ref.invalidate(redemptionByIdProvider(r.id));
      ref.invalidate(myRedemptionsProvider);
      ref.invalidate(pagedRedemptionsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已提醒 TA 来兑现')),
        );
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.code == 'NUDGE_TOO_FREQUENT') {
        ref.invalidate(redemptionByIdProvider(r.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('今天已经催过啦，明天再来')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('催一催失败：${e.message}')),
        );
      }
    }
  }
}