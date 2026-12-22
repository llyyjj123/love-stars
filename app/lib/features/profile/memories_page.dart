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

/// 回忆相册：兑现照片 + 任务提交照片，按时间倒序的网格。
/// 点开大图、标题、日期、留言。
class MemoriesPage extends ConsumerWidget {
  const MemoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = ref.watch(memoriesProvider);

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '回忆相册', onBack: () => popOrHome(context)),
          Expanded(
            child: memories.when(
              loading: () => const StateView.loading(),
              error: (e, _) => StateView.error(
                message: '相册没取到，点一下重试',
                onAction: () => ref.invalidate(memoriesProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const StateView.empty(
                    title: '相册还是空的',
                    message: 'TA 兑现后拍的照片、任务里附的照片，都会收在这里。',
                  );
                }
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
                    itemBuilder: (context, i) => _MemoryTile(memory: list[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryTile extends StatelessWidget {
  final Memorial memory;

  const _MemoryTile({required this.memory});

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
              child: Image.network(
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
                    Text(memory.title, style: AppText.title),
                    const SizedBox(height: 4),
                    Text(
                      '${_dateLine(memory.at)} · ${memory.byName}',
                      style: AppText.caption,
                    ),
                    if (memory.note != null && memory.note!.isNotEmpty) ...[
                      const SizedBox(height: 10),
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

  String _dateLine(DateTime t) => formatFullDate(t);
}