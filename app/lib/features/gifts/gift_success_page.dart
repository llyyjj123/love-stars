import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brutal_button.dart';
import '../../widgets/gradient_scaffold.dart';

/// 送星星成功
class GiftSuccessPage extends ConsumerWidget {
  final int amount;
  const GiftSuccessPage({super.key, this.amount = 0});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final partnerName = session?.partner?.displayName ?? 'TA';
    final wallet = ref.watch(walletProvider);
    final balance = wallet.valueOrNull?.balance ?? 0;

    return GradientScaffold(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            children: [
              const Spacer(),
              SizedBox(
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/illustrations/mascot-pair-happy.svg',
                      width: 200,
                    ),
                    Positioned(
                      left: 20,
                      top: 10,
                      child: SvgPicture.asset(
                        'assets/stickers/sticker-star.svg',
                        width: 22,
                      ),
                    ),
                    Positioned(
                      right: 24,
                      top: 26,
                      child: SvgPicture.asset(
                        'assets/stickers/sticker-heart.svg',
                        width: 18,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('送出 ${amount} 颗', style: AppText.display),
              const SizedBox(height: 8),
              Text('${partnerName} 已经收到你的小心意',
                  style: AppText.label, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Text('送出前', style: AppText.caption),
                          const SizedBox(height: 4),
                          Text('${balance + amount}', style: AppText.num22),
                        ],
                      ),
                    ),
                    SvgPicture.asset(
                      'assets/stickers/sticker-heart.svg',
                      width: 22,
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Text('送出后', style: AppText.caption),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text('${balance}', style: AppText.num22),
                              const SizedBox(width: 4),
                              Text('-${amount}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              BrutalButton(
                label: '回到首页',
                onPressed: () => context.go('/'),
              ),
              const SizedBox(height: 10),
              BrutalButton(
                label: '看看小纸条',
                tone: BrutalButtonTone.secondary,
                onPressed: () => context.pushReplacement('/me/notes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
