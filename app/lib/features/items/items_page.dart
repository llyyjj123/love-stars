import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/mascot.dart';
import '../../core/theme/tokens.dart';
import '../../widgets/app_icon.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/state_view.dart';
import '../../widgets/gradient_scaffold.dart';
import 'item_art.dart';

class ItemsPage extends ConsumerStatefulWidget {
  const ItemsPage({super.key});

  @override
  ConsumerState<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends ConsumerState<ItemsPage> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider);
    final inbox = ref.watch(inboxRedemptionsProvider);

    return GradientScaffold(
      child: Column(
        children: [
          // 头部
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('我们的小确幸', style: AppText.pageTitle),
                      SizedBox(height: 2),
                      Text('用星星换一点小开心', style: AppText.caption),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _tab.animateTo(3),
                  child: const Text(
                    '兑换记录 ›',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.primaryDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 余额
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppCard(
              child: Row(
                children: [
                  SvgPicture.asset(
                    myMascotAsset(
                        ref.watch(sessionProvider).value?.user?.username),
                    width: 44,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: wallet.when(
                      data: (w) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('我的星星', style: AppText.caption),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text('${w.balance}', style: AppText.num28),
                                const SizedBox(width: 3),
                                const Text('颗', style: AppText.caption),
                              ],
                            ),
                          ),
                        ],
                      ),
                      loading: () => const _InlineLoading(),
                      error: (e, _) => GestureDetector(
                        onTap: () => ref.invalidate(walletProvider),
                        child: const Text(
                          '余额没取到，点此重试',
                          style: TextStyle(fontSize: 12, color: AppColors.coral),
                        ),
                      ),
                    ),
                  ),
                  inbox.when(
                    data: (list) => list.isEmpty
                        ? const SizedBox.shrink()
                        : BrutalTag(
                            label: '待我兑现 ${list.length}',
                            tone: BrutalTagTone.primary,
                            dot: true,
                          ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 三段 Tab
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
                labelPadding: EdgeInsets.zero,
                labelStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                unselectedLabelStyle: const TextStyle(fontSize: 12),
                tabs: [
                  const Tab(text: '可兑换'),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('待我兑现'),
                        if ((inbox.value?.length ?? 0) > 0) ...[
                          const SizedBox(width: 4),
                          Container(
                            constraints: const BoxConstraints(
                                minWidth: 15, minHeight: 15),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(AppRadius.full),
                              border: Border.all(
                                  color: AppColors.ink, width: 1),
                            ),
                            child: Center(
                              child: Text(
                                '${inbox.value!.length}',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.surface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Tab(text: '已兑现'),
                  const Tab(text: '兑换记录'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [
                _RedeemableTab(),
                _InboxTab(),
                _FulfilledTab(),
                _RecordsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- 可兑换 ----------
class _RedeemableTab extends ConsumerWidget {
  const _RedeemableTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider);
    final wallet = ref.watch(walletProvider);

    return items.when(
      data: (list) {
        if (list.isEmpty) {
          return StateView.empty(
            title: '还没有可兑换的物品',
            message: '等 TA 上架一点小心意，就能用星星换啦。',
            actionLabel: '去完成任务赚星星',
            onAction: () => context.go('/tasks'),
          );
        }

        final balance = wallet.value?.balance ?? 0;
        return LayoutBuilder(
          builder: (context, constraints) {
            // 卡片高度 = 列宽（方形插画）+ 文字区高度。
            // 固定值或固定宽高比都不行：手机和 Chrome 的列宽差很多，
            // 固定高度会把方形插画压扁，固定宽高比会把卡片撑到上千像素。
            const gap = 12.0;
            final colWidth = (constraints.maxWidth - 32 - gap) / 2;
            const textArea = 86.0;

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(itemsProvider);
                ref.invalidate(walletProvider);
                await ref.read(itemsProvider.future);
              },
              child: GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: gap,
                crossAxisSpacing: gap,
                mainAxisExtent: colWidth + textArea,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final it = list[i];
                final affordable = balance >= it.priceStars;
                return Opacity(
                  opacity: affordable ? 1 : 0.4,
                  child: AppCard(
                    padding: const EdgeInsets.all(10),
                    onTap: affordable ? () => _showRedeemSheet(context, ref, it, balance) : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 方形插画占满卡片宽度
                        Expanded(
                          child: SizedBox(
                            width: double.infinity,
                            child: ItemArt(item: it, radius: AppRadius.md),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          it.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.labelBold,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${it.priceStars} 颗',
                                  style: TextStyle(
                                    fontFamily: AppFont.display,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: affordable
                                        ? AppColors.primary
                                        : AppColors.text3,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: affordable
                                    ? AppColors.primary
                                    : AppColors.soft,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.tag),
                                border: Border.all(
                                  color: affordable
                                      ? AppColors.ink
                                      : AppColors.text3,
                                  width: AppStroke.thin,
                                ),
                                boxShadow: affordable ? AppShadow.tagList : null,
                              ),
                              child: Text(
                                '兑换',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: affordable
                                      ? AppColors.surface
                                      : AppColors.text3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            );
          },
        );
      },
      loading: () => const StateView.loading(),
      error: (e, _) => StateView.error(
        message: '物品没取到，点一下重试',
        onAction: () => ref.invalidate(itemsProvider),
      ),
    );
  }

  void _showRedeemSheet(BuildContext context, WidgetRef ref, Item item, int balance) {
    final qty = ValueNotifier<int>(1);
    final note = TextEditingController();
    var submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
              border: Border.all(color: AppColors.ink, width: AppStroke.base),
            ),
            // 弹层内容（插画 + 描述 + 数量 + 留言 + 余额预览）在小屏上会超过一屏，
            // 必须可滚动，否则会溢出。键盘弹出时用 bottomInset 让出空间。
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.9 - bottomInset,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 28 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                ItemArt(item: item, size: 96, radius: AppRadius.lg),
                const SizedBox(height: 14),
                Text('兑换「${item.name}」？', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
                const SizedBox(height: 6),
                if (item.description != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      item.description!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.text2),
                    ),
                  ),
                const SizedBox(height: 14),

                // 物品行
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(AppRadius.btn)),
                  child: Row(
                    children: [
                      ItemArt(item: item, size: 48, radius: AppRadius.md),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.text)),
                            const Text('可重复兑换 · 不限购', style: AppText.caption),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Text('${item.priceStars}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.sunnyDeep)),
                          const SizedBox(width: 2),
                          const Text('★', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.sunny)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 数量
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('数量', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
                          Text('不限购，可一次兑多份', style: AppText.caption),
                        ],
                      ),
                    ),
                    Container(
                      height: 36,
                      decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(AppRadius.tag), border: Border.all(color: AppColors.soft)),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const AppIcon(AppIcons.remove, size: 16),
                            onPressed: qty.value > 1 ? () => setState(() => qty.value--) : null,
                            constraints: const BoxConstraints(minWidth: 36),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text('${qty.value}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          IconButton(
                            icon: const AppIcon(AppIcons.add, size: 16),
                            onPressed: qty.value < 99 ? () => setState(() => qty.value++) : null,
                            constraints: const BoxConstraints(minWidth: 36),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 留言
                Align(alignment: Alignment.centerLeft, child: const Text('给 TA 留句话（选填）', style: AppText.caption)),
                const SizedBox(height: 6),
                TextField(
                  controller: note,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: '想喝三分糖，谢谢宝宝 ♥'),
                ),
                const SizedBox(height: 8),

                // 余额预览
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(AppRadius.btn)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('兑换后余额', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                            const Text('星星会立即销毁，不能退回', style: AppText.caption),
                          ],
                        ),
                      ),
                      Text('$balance', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text3)),
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text('→', style: TextStyle(fontSize: 13, color: AppColors.text3))),
                      Text('${balance - item.priceStars * qty.value}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: balance - item.priceStars * qty.value >= 0 ? AppColors.sunnyDeep : Colors.redAccent,
                          )),
                      const SizedBox(width: 2),
                      const Text('★', style: TextStyle(fontSize: 12, color: AppColors.sunny)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 积压提示
                Consumer(
                  builder: (ctx2, ref2, _) {
                    final inbox = ref2.watch(inboxRedemptionsProvider).hasValue
                        ? ref2.watch(inboxRedemptionsProvider).value ?? []
                        : <Redemption>[];
                    final walletAsync = ref2.watch(bothWalletsProvider);
                    final wallet = walletAsync.hasValue ? walletAsync.value : null;
                    final partnerPending = (wallet?['partnerPending'] as num?)?.toInt() ?? 0;
                    if (inbox.isEmpty && partnerPending == 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (inbox.isNotEmpty)
                            Row(
                              children: [
                                const AppIcon(AppIcons.infoOutline, size: 14, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  // inbox = fulfillBy 是我的兑换单，也就是「我欠 TA 的」
                                  child: Text('你还有 ${inbox.length} 件没兑现，记得抽空给 TA 补上。',
                                      style: const TextStyle(fontSize: 11, color: AppColors.text2)),
                                ),
                              ],
                            ),
                          if (partnerPending > 0) ...[
                            if (inbox.isNotEmpty) const SizedBox(height: 4),
                            Row(
                              children: [
                                const AppIcon(AppIcons.heart, size: 12, color: AppColors.coral),
                                const SizedBox(width: 6),
                                Expanded(
                                  // partnerPending = 对方作为兑现方、还没兑现的
                                  child: Text('TA 还有 $partnerPending 件没兑现，换之前想一想 TA 的负担。',
                                      style: const TextStyle(fontSize: 11, color: AppColors.text2)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),

                // 按钮
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('再想想'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: ElevatedButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                final total = item.priceStars * qty.value;
                                if (total > balance) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('还差 ${total - balance} 颗星，先去完成任务吧')),
                                  );
                                  return;
                                }
                                setState(() => submitting = true);
                                try {
                                  await ref.read(apiClientProvider).redeem(
                                        itemId: item.id,
                                        quantity: qty.value,
                                        note: note.text.trim().isEmpty ? null : note.text.trim(),
                                      );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  ref.invalidate(walletProvider);
                                  ref.invalidate(bothWalletsProvider);
                                  ref.invalidate(myRedemptionsProvider);
                                  ref.invalidate(pagedRedemptionsProvider);
                                  ref.invalidate(inboxRedemptionsProvider);
                                  ref.invalidate(weeklySummaryProvider);
                                  if (context.mounted) context.push('/items/success');
                                } catch (e) {
                                  setState(() => submitting = false);
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
                                  }
                                }
                              },
                        child: submitting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text('确认兑换 ${item.priceStars * qty.value} ★'),
                      ),
                    ),
                  ],
                ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------- 待我兑现 ----------
class _InboxTab extends ConsumerWidget {
  const _InboxTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(inboxRedemptionsProvider);

    return inbox.when(
      data: (list) {
        if (list.isEmpty) {
          return const StateView.empty(
            title: '还没有等你兑现的事',
            message: 'TA 用星星换了东西，就会出现在这里。',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            return AppCard(
              onTap: () => context.push('/items/redemption/${r.id}'),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(AppRadius.btn)),
                    child: Center(child: Text(r.itemEmoji ?? '★', style: const TextStyle(fontSize: 24))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.itemName, style: AppText.headline),
                        const SizedBox(height: 3),
                        Text('已等待 ${_ago(r.createdAt)}', style: AppText.caption),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              '${r.totalStars} ★ 已销毁 · 不限购',
                              style: const TextStyle(
                                fontFamily: AppFont.display,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.sunnyDeep,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.push('/items/fulfill/${r.id}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                        border: Border.all(
                            color: AppColors.ink, width: AppStroke.thin),
                        boxShadow: AppShadow.tagList,
                      ),
                      child: const Text(
                        '去兑现',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: () => const StateView.loading(),
      error: (e, _) => StateView.error(
        message: '没取到待兑现列表，点一下重试',
        onAction: () => ref.invalidate(inboxRedemptionsProvider),
      ),
    );
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inHours < 1) return '${d.inMinutes} 分钟';
    if (d.inDays < 1) return '${d.inHours} 小时';
    return '${d.inDays} 天';
  }
}

// ---------- 已兑现（兑现方视角） ----------
class _FulfilledTab extends ConsumerWidget {
  const _FulfilledTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fulfilled = ref.watch(pagedRedemptionsProvider('fulfilled'));

    return fulfilled.when(
      data: (page) {
        final list = page.items;
        if (list.isEmpty) {
          return const StateView.empty(
            title: '还没有已兑现的记录',
            message: '你兑现过的兑换会留在这里，照片也都在。',
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(pagedRedemptionsProvider('fulfilled'));
            await ref.read(pagedRedemptionsProvider('fulfilled').future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: list.length + (page.hasMore ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              if (i == list.length) {
                return _LoadMoreRow(
                  onTap: () =>
                      ref.read(pagedRedemptionsProvider('fulfilled').notifier).loadMore(),
                );
              }
              final r = list[i];
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => context.push('/items/redemption/${r.id}'),
                child: Row(
                  children: [
                    if (r.photoUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.btn),
                        child: Image.network(
                          r.photoUrl!,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                                color: AppColors.soft,
                                borderRadius: BorderRadius.circular(AppRadius.btn)),
                            child: Center(
                                child: Text(r.itemEmoji ?? '★',
                                    style: const TextStyle(fontSize: 18))),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          borderRadius: BorderRadius.circular(AppRadius.btn),
                        ),
                        child: Center(
                            child: Text(r.itemEmoji ?? '★',
                                style: const TextStyle(fontSize: 18))),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.itemName, style: AppText.bodyBold),
                          const SizedBox(height: 2),
                          Text(
                            r.fulfilledAt == null
                                ? '已兑现'
                                : '${r.fulfilledAt!.month} 月 ${r.fulfilledAt!.day} 日兑现',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '−${r.totalStars} ★',
                      style: const TextStyle(
                        fontFamily: AppFont.display,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const BrutalTag(label: '已兑现', tone: BrutalTagTone.done),
                  ],
                ),
              );
            },
          ),
        );
      },
      loading: () => const StateView.loading(),
      error: (e, _) => StateView.error(
        message: '已兑现记录没取到，点一下重试',
        onAction: () => ref.invalidate(pagedRedemptionsProvider('fulfilled')),
      ),
    );
  }
}

// ---------- 兑换记录 ----------
class _RecordsTab extends ConsumerWidget {
  const _RecordsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(pagedRedemptionsProvider('mine'));

    return mine.when(
      data: (page) {
        final list = page.items;
        if (list.isEmpty) {
          return const StateView.empty(
            title: '还没兑换过任何东西',
            message: '挑一个喜欢的，用星星换给 TA。',
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(pagedRedemptionsProvider('mine'));
            await ref.read(pagedRedemptionsProvider('mine').future);
          },
          child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: list.length + (page.hasMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            if (i == list.length) {
              return _LoadMoreRow(
                onTap: () =>
                    ref.read(pagedRedemptionsProvider('mine').notifier).loadMore(),
              );
            }
            final r = list[i];
            return AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => context.push('/items/redemption/${r.id}'),
              child: Row(
                children: [
                  // 已兑现且有照片 → 显示缩略图；否则显示 emoji
                  if (!r.isPending && r.photoUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.btn),
                      child: Image.network(
                        r.photoUrl!,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(AppRadius.btn)),
                          child: Center(child: Text(r.itemEmoji ?? '★', style: const TextStyle(fontSize: 18))),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: r.isPending ? AppColors.soft : AppColors.soft,
                        borderRadius: BorderRadius.circular(AppRadius.btn),
                      ),
                      child: Center(child: Text(r.itemEmoji ?? '★', style: const TextStyle(fontSize: 18))),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.itemName, style: AppText.bodyBold),
                        const SizedBox(height: 2),
                        Text(
                          '${r.createdAt.month} 月 ${r.createdAt.day} 日 · ${r.isPending ? "待兑现" : "已兑现"}',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '−${r.totalStars} ★',
                    style: const TextStyle(
                      fontFamily: AppFont.display,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                  BrutalTag(
                    label: r.isPending ? '待兑现' : '已兑现',
                    tone: r.isPending
                        ? BrutalTagTone.warn
                        : BrutalTagTone.done,
                  ),

                ],
              ),
            );
          },
        ),
        );
      },
      loading: () => const StateView.loading(),
      error: (e, _) => StateView.error(
        message: '记录没取到，点一下重试',
        onAction: () => ref.invalidate(pagedRedemptionsProvider('mine')),
      ),
    );
  }
}

/// 列表底部的「加载更多」行
class _LoadMoreRow extends StatelessWidget {
  final VoidCallback onTap;
  const _LoadMoreRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Text(
            '加载更多',
            style: TextStyle(fontSize: 13, color: AppColors.primaryDeep, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}


/// 卡片内的局部加载占位
class _InlineLoading extends StatelessWidget {
  const _InlineLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 10,
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 90,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ],
    );
  }
}
