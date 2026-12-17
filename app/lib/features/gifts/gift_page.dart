import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';

/// 送星星 —— 星星只是从我的账户转到 TA 的账户，不发行、不销毁。
/// 附带一张「小纸条」，会同时进「我的 → 小纸条」列表。
class GiftPage extends ConsumerStatefulWidget {
  const GiftPage({super.key});

  @override
  ConsumerState<GiftPage> createState() => _GiftPageState();
}

class _GiftPageState extends ConsumerState<GiftPage> {
  static const _presets = [1, 5, 10, 20];
  final _note = TextEditingController();
  final _custom = TextEditingController();
  int _amount = 5;
  bool _customMode = false;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _custom.dispose();
    super.dispose();
  }

  int _currentAmount() {
    if (!_customMode) return _amount;
    final v = int.tryParse(_custom.text.trim()) ?? 0;
    return v;
  }

  Future<void> _send(int balance) async {
    final amount = _currentAmount();
    if (amount <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('先填一个要送的数量')));
      return;
    }
    if (amount > balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('你现在只有 ${balance} 颗，送不了 ${amount} 颗')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).sendGift(
            amount: amount,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      ref.invalidate(walletProvider);
      ref.invalidate(bothWalletsProvider);
      ref.invalidate(weeklySummaryProvider);
      ref.invalidate(giftsSentProvider);
      ref.invalidate(giftsReceivedProvider);
      if (!mounted) return;
      context.pushReplacement('/me/gift/success?amount=${amount}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${e}')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider);
    final session = ref.watch(sessionProvider).valueOrNull;
    final balance = wallet.valueOrNull?.balance ?? 0;
    final partnerName = session?.partner?.displayName ?? 'TA';
    final after = balance - _currentAmount();

    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '送 TA 星星', onBack: () => popOrHome(context)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Center(
                  child: Column(
                    children: [
                      SvgPicture.asset(
                        'assets/stickers/sticker-star.svg',
                        width: 72,
                      ),
                      const SizedBox(height: 12),
                      Text('给 ${partnerName} 几颗星星',
                          style: AppText.title, textAlign: TextAlign.center),
                      const SizedBox(height: 4),
                      const Text('星星只是从你账上转给 TA，不会凭空多出来',
                          style: AppText.caption, textAlign: TextAlign.center),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final v in _presets)
                      _chip(v, '${v} 颗', !_customMode && _amount == v, () {
                        setState(() {
                          _customMode = false;
                          _amount = v;
                        });
                      }),
                    _chip(-1, '自定义', _customMode,
                        () => setState(() => _customMode = true)),
                  ],
                ),
                if (_customMode) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _custom,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: '输入要送的颗数',
                      suffixText: '颗',
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Text('附一张小纸条（选填）', style: AppText.caption),
                const SizedBox(height: 6),
                TextField(
                  controller: _note,
                  maxLines: 3,
                  maxLength: 100,
                  decoration:
                      const InputDecoration(hintText: '今天辛苦啦，买杯奶茶吧 ♥'),
                ),
                const SizedBox(height: 8),
                AppCard(
                  color: AppColors.soft,
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('送出后余额', style: AppText.labelBold),
                            Text('转给 TA 后不可撤回', style: AppText.caption),
                          ],
                        ),
                      ),
                      Text('${balance}',
                          style: const TextStyle(
                              fontFamily: AppFont.display,
                              fontSize: 16,
                              color: AppColors.text3)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('→',
                            style: TextStyle(
                                fontSize: 14, color: AppColors.text3)),
                      ),
                      Text(
                        '${after}',
                        style: TextStyle(
                          fontFamily: AppFont.display,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: after >= 0
                              ? AppColors.primary
                              : AppColors.coral,
                        ),
                      ),
                      const SizedBox(width: 3),
                      SvgPicture.asset(
                          'assets/stickers/sticker-star.svg', width: 12),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: BrutalButton(
                        label: '再想想',
                        tone: BrutalButtonTone.secondary,
                        onPressed: _busy ? null : () => popOrHome(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: BrutalButton(
                        label: _busy ? '送出中…' : '送 ${_currentAmount()} 颗星',
                        onPressed: _busy ? null : () => _send(balance),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Text('单日最多送 50 颗', style: AppText.caption),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(int value, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.btn),
          border: Border.all(
            color: AppColors.ink,
            width: active ? AppStroke.base : AppStroke.thin,
          ),
          boxShadow: active ? AppShadow.tagList : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppFont.display,
            fontSize: 14,
            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
            color: active ? AppColors.surface : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
