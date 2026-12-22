import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../core/time_format.dart';
import '../../data/models/models.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';
import '../../widgets/state_view.dart';

/// 回忆相册：兑现照片 + 任务提交照片 + 带图小纸条。
/// 顶部分类 Tab（全部 / 兑换 / 任务 / 小纸条），照片按时间倒序的两列网格。
/// 点开大图：标题、类型、日期，任务类显示任务内容，小纸条显示写的话。
class MemoriesPage extends ConsumerStatefulWidget {
  const MemoriesPage({super.key});

  @override
  ConsumerState<MemoriesPage> createState() => _MemoriesPageState();
}

class _MemoriesPageState extends ConsumerState<MemoriesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: _tabs.length, vsync: this);

  static const _tabs = ['全部', '兑换', '任务', '小纸条'];

  /// 与 _tabs 一一对应；null 表示不过滤
  static const _kinds = <String?>[null, 'redemption', 'task', 'gift'];

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memories = ref.watch(memoriesProvider);

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '回忆相册', onBack: () => popOrHome(context)),
          // 分类胶囊 Tab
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
                tabs: [for (final t in _tabs) Tab(text: t)],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: memories.when(
              loading: () => const StateView.loading(),
              error: (e, _) => StateView.error(
                message: '相册没取到，点一下重试',
                onAction: () => ref.invalidate(memoriesProvider),
              ),
              data: (list) => TabBarView(
                controller: _tab,
                children: [
                  for (final kind in _kinds)
                    _grid(
                      kind: kind,
                      list: kind == null
                          ? list
                          : list.where((m) => m.kind == kind).toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid({required String? kind, required List<Memorial> list}) {
    if (list.isEmpty) return _empty(kind);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(memoriesProvider);
        await ref.read(memoriesProvider.future);
      },
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.82,
        ),
        itemCount: list.length,
        itemBuilder: (context, i) => _MemoryTile(
          memory: list[i],
          // 全部分类里用角标标出来源；具体分类 Tab 里不用重复
          showKind: kind == null,
        ),
      ),
    );
  }

  Widget _empty(String? kind) {
    switch (kind) {
      case 'redemption':
        return const StateView.empty(
          title: '还没有兑换照片',
          message: 'TA 兑现后拍的照片会收在这里。',
        );
      case 'task':
        return const StateView.empty(
          title: '还没有任务照片',
          message: '任务提交时附上的照片会收在这里。',
        );
      case 'gift':
        return const StateView.empty(
          title: '还没有带照片的小纸条',
          message: '送星星时写的话、附的照片，都会收在这里。',
        );
      default:
        return const StateView.empty(
          title: '相册还是空的',
          message: 'TA 兑现后拍的照片、任务里附的照片、带照片的小纸条，都会收在这里。',
        );
    }
  }
}

class _MemoryTile extends StatelessWidget {
  final Memorial memory;
  final bool showKind;

  const _MemoryTile({required this.memory, this.showKind = true});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.ink, width: AppStroke.base),
          boxShadow: AppShadow.cardList,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    memory.photoUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: AppColors.soft,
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
                      color: AppColors.soft,
                      child: const Center(
                        child: AppIcon(AppIcons.brokenImage,
                            size: 26, color: AppColors.text3),
                      ),
                    ),
                  ),
                  if (showKind)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: _KindBadge(kind: memory.kind),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    memory.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelBold,
                  ),
                  const SizedBox(height: 2),
                  Text(_dateLine(memory.at), style: AppText.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.card)),
                child: Image.network(
                  memory.photoUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 180,
                    color: AppColors.soft,
                    alignment: Alignment.center,
                    child: const AppIcon(AppIcons.brokenImage,
                        size: 28, color: AppColors.text3),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _KindBadge(kind: memory.kind),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(memory.title, style: AppText.title),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_dateLine(memory.at)} · ${memory.byName}',
                      style: AppText.caption,
                    ),
                    // 任务类：展示任务内容（描述）
                    if (memory.kind == 'task' && _filled(memory.content)) ...[
                      const SizedBox(height: 12),
                      const Text('任务内容', style: AppText.caption),
                      const SizedBox(height: 4),
                      Text(memory.content!, style: AppText.body),
                    ],
                    // 兑换保持原样：直接展示「留言」；任务/小纸条带来源说明
                    if (_filled(memory.note)) ...[
                      const SizedBox(height: 12),
                      if (memory.kind != 'redemption') ...[
                        Text(
                          memory.kind == 'gift' ? '小纸条上写的' : '提交附言',
                          style: AppText.caption,
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text('「${memory.note}」', style: AppText.body),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('关闭'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _filled(String? s) => s != null && s.trim().isNotEmpty;

  String _dateLine(DateTime t) => formatFullDate(t);
}

/// 照片来源角标：兑换 / 任务 / 小纸条
class _KindBadge extends StatelessWidget {
  final String kind;
  const _KindBadge({required this.kind});

  @override
  Widget build(BuildContext context) {
    final label = switch (kind) {
      'redemption' => '兑换',
      'task' => '任务',
      'gift' => '小纸条',
      _ => '回忆',
    };
    final bg = switch (kind) {
      'redemption' => AppColors.sunny,
      'task' => AppColors.sky,
      'gift' => AppColors.soft,
      _ => AppColors.soft,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.ink, width: 1),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.2,
        ),
      ),
    );
  }
}
