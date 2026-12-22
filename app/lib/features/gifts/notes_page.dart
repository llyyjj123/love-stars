import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/mascot.dart';
import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../core/time_format.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';
import '../../widgets/state_view.dart';

/// 小纸条 —— 所有送星星时写下的留言，送出和收到的都在这里
class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sent = ref.watch(giftsSentProvider);
    final received = ref.watch(giftsReceivedProvider);

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(
            title: '小纸条',
            onBack: () => popOrHome(context),
            trailing: GestureDetector(
              onTap: () => context.push('/me/gift'),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.btn),
                  border:
                      Border.all(color: AppColors.ink, width: AppStroke.base),
                  boxShadow: AppShadow.tagList,
                ),
                child: Center(
                  child: AppIcon(AppIcons.heart,
                      size: 18, color: AppColors.primary),
                ),
              ),
            ),
          ),
          // 描边胶囊 Tab
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 40,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.btn),
                border: Border.all(color: AppColors.ink, width: AppStroke.thin),
              ),
              child: TabBar(
                controller: _tab,
                indicator: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.ink, width: 1),
                  boxShadow: AppShadow.tagList,
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: AppColors.ink,
                unselectedLabelColor: AppColors.text2,
                labelStyle:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                unselectedLabelStyle: const TextStyle(fontSize: 13),
                tabs: const [
                  Tab(text: '我收到的'),
                  Tab(text: '我送出的'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _list(received, true),
                _list(sent, false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(AsyncValue<List<Gift>> async, bool incoming) {
    return async.when(
      data: (list) {
        if (list.isEmpty) {
          return StateView.empty(
            illustration: myMascotAsset(
              ref.watch(sessionProvider).valueOrNull?.user?.username,
              pose: 'rest',
            ),
            title: incoming ? '还没有收到小纸条' : '还没有送过小纸条',
            message: incoming
                ? 'TA 送星星时写的留言或拍的照片会出现在这里'
                : '送星星时写一句话、附张照片，TA 就会收到',
            actionLabel: incoming ? null : '去送星星',
            onAction: incoming ? null : () => context.push('/me/gift'),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(giftsSentProvider);
            ref.invalidate(giftsReceivedProvider);
            await ref.read(
                (incoming ? giftsReceivedProvider : giftsSentProvider).future);
          },
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _noteCard(list[i], incoming),
          ),
        );
      },
      loading: () => const StateView.loading(),
      error: (e, _) => StateView.error(
        message: '小纸条没取到，点一下重试',
        onAction: () {
          ref.invalidate(giftsSentProvider);
          ref.invalidate(giftsReceivedProvider);
        },
      ),
    );
  }

  Widget _noteCard(Gift g, bool incoming) {
    final hasNote = g.note != null && g.note!.isNotEmpty;
    final hasPhoto = g.photoUrl != null && g.photoUrl!.isNotEmpty;
    return AppCard(
      color: incoming ? AppColors.soft : AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 左侧贴纸
              SvgPicture.asset(
                incoming
                    ? 'assets/stickers/sticker-heart.svg'
                    : 'assets/stickers/sticker-gift.svg',
                width: 18,

              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  incoming ? '收到 ${g.amount} 颗星' : '送出 ${g.amount} 颗星',
                  style: AppText.labelBold,
                ),
              ),
              Text(_fmt(g.createdAt), style: AppText.caption),
            ],
          ),
          const SizedBox(height: 10),
          if (hasPhoto) ...[
            GestureDetector(
              onTap: () => _openPhoto(context, g.photoUrl!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.tag),
                child: Image.network(
                  g.photoUrl!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 180,
                      color: AppColors.surface,
                      child: const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (_, __, ___) => Container(
                    height: 180,
                    color: AppColors.surface,
                    child: const Center(
                      child: AppIcon(AppIcons.brokenImage,
                          size: 26, color: AppColors.text3),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (hasNote)
            Text('「${g.note}」', style: AppText.body)
          else if (!hasPhoto)
            const Text('（没有留言）', style: AppText.caption),
        ],
      ),
    );
  }

  /// 点开小纸条照片看大图
  void _openPhoto(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  height: 180,
                  alignment: Alignment.center,
                  color: AppColors.soft,
                  child: const AppIcon(AppIcons.brokenImage,
                      size: 28, color: AppColors.text3),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ink, width: AppStroke.thin),
                  ),
                  child: const Center(
                    child: AppIcon(AppIcons.close, size: 16, color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime t) => formatMonthDayTime(t);
}
