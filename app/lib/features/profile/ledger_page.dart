import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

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

/// 星星账本：直接展示服务端分录，客户端不计算余额。
class LedgerPage extends ConsumerStatefulWidget {
  const LedgerPage({super.key});

  @override
  ConsumerState<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends ConsumerState<LedgerPage> {
  final _rows = <Map<String, dynamic>>[];
  String? _cursor;
  bool _loadingMore = false;
  bool _reachedEnd = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_reachedEnd) return;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    try {
      final page = await ref.read(apiClientProvider).ledger(cursor: _cursor);
      final items =
          (page['items'] as List<dynamic>).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _rows.addAll(items);
        _cursor = page['nextCursor'] as String?;
        _reachedEnd = _cursor == null;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _error = e;
      });
    }
  }

  static const _labels = {
    'opening': '开户礼',
    'checkin': '每日签到',
    'checkin_cycle': '连续签到奖励',
    'task_escrow': '发布任务 · 托管',
    'task_settle': '任务完成',
    'task_reward': '任务完成',
    'task_refund': '任务退回',
    'task_penalty': '超时赔偿',
    'gift': '送星星',
    'burn': '兑换物品',
    'adjust': '调整',
  };

  /// 分录类型 → 图标
  static const _icons = {
    'opening': AppIcons.gift,
    'checkin': AppIcons.calendar,
    'checkin_cycle': AppIcons.sparkle,
    'task_escrow': AppIcons.lock,
    'task_settle': AppIcons.check,
    'task_reward': AppIcons.check,
    'task_refund': AppIcons.arrowBack,
    'task_penalty': AppIcons.alert,
    'gift': AppIcons.heart,
    'burn': AppIcons.bag,
    'adjust': AppIcons.edit,
  };

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider);
    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '星星账本', onBack: () => popOrHome(context)),
          // 余额卡
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppCard(
              color: AppColors.soft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('当前余额', style: AppText.caption),
                  const SizedBox(height: 4),
                  wallet.when(
                    data: (w) => Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text('${w.balance}', style: AppText.num36),
                            const SizedBox(width: 4),
                            const Text('颗', style: AppText.label),
                          ],
                        ),
                        if (w.escrowed > 0)
                          BrutalTag(
                            label: '托管中 ${w.escrowed}',
                            tone: BrutalTagTone.warn,
                          ),
                      ],
                    ),
                    loading: () => const _InlineLoading(),
                    error: (e, _) => GestureDetector(
                      onTap: () => ref.invalidate(walletProvider),
                      child: const Text(
                        '余额没取到，点此重试',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.coral),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _rows.isEmpty && _loadingMore
                ? const StateView.loading()
                : _rows.isEmpty && _error != null
                    ? StateView.error(
                        message: '账本没取到，点一下重试',
                        onAction: _load,
                      )
                    : _rows.isEmpty
                        ? const StateView.empty(
                            title: '还没有星星记录',
                            message: '签个到就能拿到第一颗',
                            actionLabel: '去签到',
                          )
                        : ListView.builder(
                            padding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            itemCount: _rows.length + 1,
                            itemBuilder: (context, i) {
                              if (i == _rows.length) return _footer();
                              return _row(_rows[i], i);
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _footer() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: BrutalButton(
          label: '加载更多失败，点此重试',
          tone: BrutalButtonTone.secondary,
          height: 44,
          onPressed: _load,
        ),
      );
    }
    if (_reachedEnd) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text('没有更多了', style: AppText.caption)),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: _loadingMore
          ? const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : BrutalButton(
              label: '加载更多',
              tone: BrutalButtonTone.secondary,
              height: 44,
              onPressed: _load,
            ),
    );
  }

  Widget _row(Map<String, dynamic> e, int index) {
    final delta = (e['delta'] as num).toInt();
    final type = e['type']?.toString() ?? '';
    final isCredit = delta > 0;
    final created = DateTime.tryParse(e['createdAt']?.toString() ?? '');
    final label = type == 'gift'
        ? (isCredit ? 'TA 送我星星' : '送星星给 TA')
        : (_labels[type] ?? type);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            // 图标方块
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isCredit ? AppColors.mint : AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.tag),
                border:
                    Border.all(color: AppColors.ink, width: AppStroke.thin),
              ),
              child: Center(
                child: AppIcon(
                  _icons[type] ?? AppIcons.starLine,
                  size: 17,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppText.bodyBold),
                  if (e['memo'] != null &&
                      e['memo'].toString() != (_labels[type] ?? type))
                    Text(e['memo'].toString(), style: AppText.caption),
                  if (created != null)
                    Text(
                      '${created.month}月${created.day}日 '
                      '${created.hour.toString().padLeft(2, '0')}:'
                      '${created.minute.toString().padLeft(2, '0')}',
                      style: AppText.caption,
                    ),
                ],
              ),
            ),
            Text(
              '${isCredit ? '+' : ''}${delta}',
              style: TextStyle(
                fontFamily: AppFont.display,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isCredit ? AppColors.mint : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 卡片内局部加载占位
class _InlineLoading extends StatelessWidget {
  const _InlineLoading();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.tag),
          ),
        ),
      ],
    );
  }
}
