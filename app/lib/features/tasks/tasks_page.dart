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
import '../../widgets/brutal_button.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/state_view.dart';
import '../../widgets/gradient_scaffold.dart';

class TasksPage extends ConsumerWidget {
  final bool embedded;
  const TasksPage({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final assigned = ref.watch(tasksProvider('assigned'));
    final published = ref.watch(tasksProvider('published'));
    final pending = ref.watch(pendingConfirmProvider);
    final done = ref.watch(doneTasksProvider);
    final ciState = ref.watch(checkInStateProvider);
    final systemTask = ref.watch(systemTaskProvider);

    // 抽卡：先弹预览，用户确认后才写入「我在做」
    final seen = <String>[];

    Future<void> drawTask() async {
      final api = ref.read(apiClientProvider);
      Task? task;
      try {
        task = await api.drawSystemTask(exclude: seen);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        return;
      }
      if (task == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('任务库暂时抽不到新任务了')));
        }
        return;
      }
      if (!context.mounted) return;
      final picked = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _DrawPreviewSheet(task: task!),
      );
      if (picked == null) return;   // 用户点了「算了」

      if (picked == 'join') {
        // 加入我的任务
        try {
          await api.joinSystemTask(task.id);
          seen.clear();
          ref.invalidate(systemTaskProvider);
          ref.invalidate(tasksProvider);
          ref.invalidate(doneTasksProvider);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已加入「我在做」：${task.title}')));
          }
        } catch (e) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        }
      } else if (picked == 'reshuffle') {
        // 换一个：记下看过的，递归抽下一张
        seen.add(task.id);
        if (context.mounted) await drawTask();
      }
    }

    return GradientScaffold(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletProvider);
          ref.invalidate(tasksProvider);
          ref.invalidate(doneTasksProvider);
          ref.invalidate(pendingConfirmProvider);
          ref.invalidate(checkInStateProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // 标题 + 发布
            Row(
              children: [
                Expanded(
                  child: Text(
                    embedded ? '' : '我们的小任务',
                    style: AppText.pageTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                BrutalButton(
                  label: '发布',
                  icon: Icons.add,
                  expand: false,
                  width: 88,
                  height: 38,
                  onPressed: () => context.push('/tasks/new'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 余额卡
            AppCard(
              child: Row(
                children: [
                  SvgPicture.asset(
                    myMascotAsset(
                        ref.watch(sessionProvider).valueOrNull?.user?.username),
                    width: 44,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: wallet.when(
                      data: (w) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('我的小星星', style: AppText.caption),
                          const SizedBox(height: 2),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text('${w.balance}', style: AppText.num28),
                                    const SizedBox(width: 3),
                                    const Text('颗', style: AppText.caption),
                                  ],
                                ),
                              ),
                              if (w.escrowed > 0)
                                BrutalTag(
                                  label: '托管中 ${w.escrowed}',
                                  tone: BrutalTagTone.warn,
                                ),
                            ],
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
                  GestureDetector(
                    onTap: () => context.push('/me/ledger'),
                    child: const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Text(
                        '账本 ›',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // 系统任务：完成或放弃当前任务后才能再抽，避免反复刷奖励。
            systemTask.when(
              data: (task) => AppCard(
                color: AppColors.soft,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: task == null
                    ? null
                    : () => context.push('/tasks/${task.id}'),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.sunny,
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                        border: Border.all(
                            color: AppColors.ink, width: AppStroke.thin),
                      ),
                      child: Center(
                        child: AppIcon(AppIcons.sparkle,
                            size: 18, color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task == null ? '不知道做什么？抽一个小任务' : task.title,
                            style: AppText.labelBold,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            task == null
                                ? '今日的小任务，完成后等 TA 确认'
                                : '完成 +${task.reward} 星',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    if (task == null)
                      GestureDetector(
                        onTap: drawTask,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppRadius.tag),
                            border: Border.all(
                                color: AppColors.ink, width: AppStroke.base),
                            boxShadow: AppShadow.tagList,
                          ),
                          child: const Text(
                            '抽一个',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      )
                    else
                      Text(
                        '+${task.reward}★',
                        style: const TextStyle(
                          fontFamily: AppFont.display,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
              loading: () => const _SectionLoading(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),

            // 签到卡
            AppCard(
              color: AppColors.soft,
              onTap: () => context.push('/checkin'),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.sunny,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                      border:
                          Border.all(color: AppColors.ink, width: AppStroke.thin),
                    ),
                    child: Center(
                      child: AppIcon(AppIcons.calendar,
                          size: 18, color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ciState.when(
                      data: (s) {
                        final streak = (s['currentStreak'] as num?)?.toInt() ?? 0;
                        final today = s['today'] as String? ?? '';
                        final signedToday = s['lastDateKey'] == today;
                        final next = (streak % 7) + 1;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              signedToday ? '今天已签到 · 连续 $streak 天' : '连续 $streak 天，今天第 $next 天',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              signedToday ? '明天记得再来' : '签到可得 +${next == 7 ? 5 : 1} 颗星',
                              style: const TextStyle(fontSize: 11, color: AppColors.text2),
                            ),
                          ],
                        );
                      },
                      loading: () => const Text('签到状态加载中…', style: AppText.caption),
                      error: (e, _) => const Text('签到状态不可用', style: AppText.caption),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Text(
                      '去签到 ›',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 待我确认
            pending.when(
              data: (list) {
                if (list.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('等我确认', list.length),
                    const SizedBox(height: 8),
                    for (final t in list) ...[
                      AppCard(
                        color: AppColors.soft,
                        padding: const EdgeInsets.all(14),
                        onTap: () => context.push('/tasks/${t.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const BrutalTag(
                                  label: '待我确认',
                                  tone: BrutalTagTone.primary,
                                  dot: true,
                                ),
                                const Spacer(),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '+${t.reward} ★',
                                          style: const TextStyle(
                                            fontFamily: AppFont.display,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        SvgPicture.asset(
                                          partnerMascotAsset(
                                            ref.watch(sessionProvider).valueOrNull?.partner?.username,
                                            pose: 'hopeful',
                                          ),
                                          width: 32,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('TA 完成了「${t.title}」',
                                style: AppText.headline),
                            const SizedBox(height: 4),
                            const Text('你点头，星星就归 TA 啦',
                                style: AppText.caption),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // 我在做
            assigned.when(
              data: (list) => list.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('我在做', list.length),
                        const SizedBox(height: 8),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < list.length; i++) ...[
                                if (i > 0) const Divider(height: 1, color: AppColors.soft),
                                _row(context, list[i]),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
              loading: () => const _SectionLoading(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // 我发布的
            published.when(
              data: (list) => list.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('我发布的', list.length),
                        const SizedBox(height: 8),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < list.length; i++) ...[
                                if (i > 0) const Divider(height: 1, color: AppColors.soft),
                                _row(context, list[i], showStatus: true),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
              loading: () => const _SectionLoading(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // 已完成（折叠，默认不展开；分页加载）
            done.when(
              data: (page) => page.items.isEmpty
                  ? const SizedBox.shrink()
                  : _DoneSection(
                      tasks: page.items,
                      total: page.total,
                      hasMore: page.hasMore,
                      onLoadMore: () {
                        ref.read(doneTasksProvider.notifier).loadMore();
                      },
                    ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // 空状态
            if (assigned.valueOrNull?.isEmpty == true && published.valueOrNull?.isEmpty == true && pending.valueOrNull?.isEmpty == true && (done.valueOrNull?.items.isEmpty ?? true))
              SizedBox(
                height: 320,
                child: StateView.empty(
                  illustration: myMascotAsset(
                    ref.watch(sessionProvider).valueOrNull?.user?.username,
                    pose: 'rest',
                  ),
                  title: '今天还没有小任务',
                  message: '先派一件小事给 TA，或者从模板挑一个。',
                  actionLabel: '发布第一件小事',
                  onAction: () => context.push('/tasks/new'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, int count) {
    return Row(
      children: [
        Text(text, style: AppText.title),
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
                '$count',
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

  Widget _row(BuildContext context, Task t, {bool showStatus = false}) {
    return InkWell(
      onTap: () => context.push('/tasks/${t.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.ink, width: AppStroke.base),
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
                  Text(t.title, style: AppText.bodyBold),
                  const SizedBox(height: 2),
                  Text(t.statusLabel, style: AppText.caption),
                ],
              ),
            ),
            Row(
              children: [
                Text(
                  '+${t.reward}',
                  style: const TextStyle(
                    fontFamily: AppFont.display,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 2),
                SvgPicture.asset('assets/stickers/sticker-star.svg', width: 12),
              ],
            ),
            if (showStatus) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: t.status == 'accepted' ? AppColors.soft : AppColors.soft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  t.statusLabel,
                  style: TextStyle(fontSize: 10, color: t.status == 'accepted' ? AppColors.mint : AppColors.sunnyDeep),
                ),
              ),
            ],
            const AppIcon(AppIcons.chevronRight, size: 14, color: AppColors.text3),
          ],
        ),
      ),
    );
  }
}

/// 抽卡预览：加入 / 换一个 / 算了
///
/// 返回值为选中的 Task（加入），或 _reshuffle（换一个），或 null（算了）。
class _DrawPreviewSheet extends StatelessWidget {
  final Task task;
  const _DrawPreviewSheet({required this.task});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        border: Border.all(color: AppColors.ink, width: AppStroke.base),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, 28 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // 头部：图标 + 说明 + 奖励
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.sunny,
                  borderRadius: BorderRadius.circular(AppRadius.tag),
                  border:
                      Border.all(color: AppColors.ink, width: AppStroke.thin),
                ),
                child: Center(
                  child: AppIcon(AppIcons.sparkle,
                      size: 20, color: AppColors.ink),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('抽到一个小任务', style: AppText.caption),
              ),
              Text(
                '+${task.reward} ★',
                style: const TextStyle(
                  fontFamily: AppFont.display,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.sunnyDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(task.title, style: AppText.title),
          if (task.description != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border:
                    Border.all(color: AppColors.ink, width: AppStroke.thin),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('完成标准', style: AppText.caption),
                  const SizedBox(height: 6),
                  Text(task.description!, style: AppText.label),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Text('加入后会出现在「我在做」，完成并等 TA 确认才能拿到星星。',
              style: AppText.caption),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: BrutalButton(
                  label: '算了',
                  tone: BrutalButtonTone.secondary,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: BrutalButton(
                  label: '换一个',
                  tone: BrutalButtonTone.secondary,
                  onPressed: () => Navigator.pop(context, 'reshuffle'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BrutalButton(
            label: '加入我的任务',
            onPressed: () => Navigator.pop(context, 'join'),
          ),
        ],
      ),
    );
  }
}

/// 已完成任务：默认折叠，点开才显示，不占首页空间
class _DoneSection extends StatefulWidget {
  final List<Task> tasks;
  final int total;
  final bool hasMore;
  final VoidCallback onLoadMore;
  const _DoneSection({
    required this.tasks,
    required this.total,
    required this.hasMore,
    required this.onLoadMore,
  });

  @override
  State<_DoneSection> createState() => _DoneSectionState();
}

class _DoneSectionState extends State<_DoneSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                AppIcon(AppIcons.expandMore, size: 18, color: AppColors.text3),
                const SizedBox(width: 4),
                Text('已完成 ${widget.total} 个', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text2)),
              ],
            ),
          ),
        ),
        if (_open)
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < widget.tasks.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.soft),
                  // 归档任务也要能点开看完成详情（照片、附言、谁确认的）
                  InkWell(
                    onTap: () => context.push('/tasks/${widget.tasks[i].id}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          const AppIcon(AppIcons.checkCircle, size: 18, color: AppColors.mint),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.tasks[i].title, style: const TextStyle(fontSize: 14, color: AppColors.text)),
                                Text(
                                  widget.tasks[i].origin == 'system' ? '系统任务 · 已完成' : '一起做 · 已完成',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                          Text('+${widget.tasks[i].reward}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text3)),
                          const SizedBox(width: 2),
                          const Text('★', style: TextStyle(fontSize: 11, color: AppColors.text3)),
                          const SizedBox(width: 4),
                          const AppIcon(AppIcons.chevronRight, size: 14, color: AppColors.text3),
                        ],
                      ),
                    ),
                  ),
                ],
                if (widget.hasMore)
                  InkWell(
                    onTap: widget.onLoadMore,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          '加载更多',
                          style: TextStyle(fontSize: 13, color: AppColors.primaryDeep, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}


/// 卡片内的局部加载占位（骨架条），不要用整页的 StateView.loading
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


/// 区块级加载骨架（三条骨架条）
class _SectionLoading extends StatelessWidget {
  const _SectionLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 80,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.tag),
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 180,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
