import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/realtime_service.dart';
import '../core/theme/tokens.dart';
import '../data/providers/providers.dart';
import '../widgets/app_icon.dart';

/// 底部四个 Tab：首页 / 任务 / 物品 / 我的
///
/// 红点规则：
///   任务 → 有待我确认的任务
///   物品 → 有待我兑现的兑换
///
/// 新粗野样式：顶部 ink 2px 分隔线；激活项图标+文字外套 soft 药丸 + ink 描边 + 硬阴影。
class AppShell extends ConsumerWidget {
  final Widget child;
  final String location;

  const AppShell({super.key, required this.child, required this.location});

  int get _index {
    if (location.startsWith('/tasks')) return 1;
    if (location.startsWith('/items')) return 2;
    if (location.startsWith('/me')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingTasks = ref.watch(pendingConfirmProvider).valueOrNull?.length ?? 0;
    final pendingRedemptions =
        ref.watch(inboxRedemptionsProvider).valueOrNull?.length ?? 0;
    final realtime = ref.watch(realtimeProvider);

    return Scaffold(
      body: child,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 实时连接断开时，底部 Tab 栏上方显示一条细横幅；恢复（收到 hello）后自动消失
          ValueListenableBuilder<bool>(
            valueListenable: realtime.connected,
            builder: (_, connected, __) {
              if (connected) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: AppColors.sunny,
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
                child: const Text(
                  '实时连接断开，正在重连…',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              );
            },
          ),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.ink, width: 2)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 64,
                child: Row(
                  children: [
                    _tab(context, 0, '首页', AppIcons.homeOutlined, AppIcons.home, 0),
                    _tab(context, 1, '任务', AppIcons.checkCircleOutline,
                        AppIcons.checkCircle, pendingTasks),
                    _tab(context, 2, '物品', AppIcons.giftOutlined, AppIcons.gift,
                        pendingRedemptions),
                    _tab(context, 3, '我的', AppIcons.personOutlined,
                        AppIcons.person, 0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int i,
    String label,
    String icon,
    String activeIcon,
    int badge,
  ) {
    final active = _index == i;
    final color = active ? AppColors.ink : AppColors.text3;

    return Expanded(
      child: InkWell(
        onTap: () {
          switch (i) {
            case 0:
              context.go('/');
              break;
            case 1:
              context.go('/tasks');
              break;
            case 2:
              context.go('/items');
              break;
            case 3:
              context.go('/me');
              break;
          }
        },
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: active
                ? BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.btn),
                    border: Border.all(
                        color: AppColors.ink, width: AppStroke.thin),
                    boxShadow: AppShadow.tagList,
                  )
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 图标 + 右上角红点
                SizedBox(
                  width: 30,
                  height: 22,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Center(
                        child: AppIcon(
                          active ? activeIcon : icon,
                          size: 21,
                          color: color,
                        ),
                      ),
                      if (badge > 0)
                        Positioned(
                          right: -4,
                          top: -3,
                          child: Container(
                            constraints: const BoxConstraints(
                                minWidth: 15, minHeight: 15),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: AppColors.coral,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                              border: Border.all(
                                  color: AppColors.surface, width: 1.5),
                            ),
                            child: Center(
                              child: Text(
                                badge > 9 ? '9+' : '$badge',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.surface,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
