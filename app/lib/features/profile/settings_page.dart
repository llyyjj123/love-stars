import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/couple.dart';
import '../../core/nav.dart';
import '../../core/theme/tokens.dart';
import '../../data/providers/providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/brutal_tag.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/nav_back.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  String _daysTogetherLabel(WidgetRef ref) {
    final days = ref.watch(daysTogetherProvider).value ?? 0;
    return days > 0 ? '$days 天' : '还没设置';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    return GradientScaffold(
      child: Column(
        children: [
          NavHeader(title: '情侣设置', onBack: () => popOrHome(context)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                // 情侣卡
                AppCard(
                  color: AppColors.soft,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const BrutalTag(
                            label: '已绑定',
                            tone: BrutalTagTone.done,
                            dot: true,
                          ),
                          const Spacer(),
                          Text('在一起 ${_daysTogetherLabel(ref)}',
                              style: AppText.caption),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _avatar(session?.user?.displayName ?? '我', true),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: SvgPicture.asset(
                              'assets/stickers/sticker-heart.svg',
                              width: 24,
                            ),
                          ),
                          _avatar(session?.partner?.displayName ?? 'TA', false),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text('这个家，只有我们两个人',
                          style: AppText.caption),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 资料
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('我们的资料', style: AppText.title),
                      const SizedBox(height: 12),
                      _row(AppIcons.person, '我的昵称',
                          session?.user?.displayName ?? '我'),
                      const Divider(height: 20, color: AppColors.soft),
                      _row(AppIcons.person, 'TA 的昵称',
                          session?.partner?.displayName ?? 'TA'),
                      const Divider(height: 20, color: AppColors.soft),
                      _row(AppIcons.calendar, '我们在一起',
                          _daysTogetherLabel(ref)),
                      const Divider(height: 20, color: AppColors.soft),
                      _row(AppIcons.lock, '绑定状态', '已绑定'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 提醒
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('提醒', style: AppText.title),
                          const Spacer(),
                          Text('只在这台手机上', style: AppText.caption),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _toggle(AppIcons.alert, '任务待确认', 'TA 完成、等我点头时', true),
                      _toggle(AppIcons.calendar, '兑换待兑现', 'TA 换了好东西时', true),
                      _toggle(AppIcons.sparkle, '每日签到', '每天提醒我打卡', false),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 关于
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('关于', style: AppText.title),
                      const SizedBox(height: 10),
                      _VersionRow(),
                      const Divider(height: 20, color: AppColors.soft),
                      _row(AppIcons.starLine, '星星规则', '签到 + 任务'),
                      const Divider(height: 20, color: AppColors.soft),
                      _row(AppIcons.bag, '兑换规则', '即销毁，不退款'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(String name, bool isMe) {
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: isMe ? AppColors.sunny : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: AppStroke.strong),
            boxShadow: AppShadow.tagList,
          ),
          child: Center(
            child: Text(
              name.isEmpty ? '★' : name.substring(0, 1),
              style: const TextStyle(
                fontFamily: AppFont.display,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(name, style: AppText.caption),
      ],
    );
  }

  Widget _row(String icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.all(color: AppColors.ink, width: AppStroke.thin),
          ),
          child: Center(
            child: AppIcon(icon, size: 14, color: AppColors.ink),
          ),
        ),
        const SizedBox(width: 10),
        Text(label, style: AppText.label),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: AppText.labelBold,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _toggle(String icon, String label, String sub, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.tag),
              border: Border.all(color: AppColors.ink, width: AppStroke.thin),
            ),
            child: Center(
              child: AppIcon(icon, size: 15, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.labelBold),
                Text(sub, style: AppText.caption),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (_) {},
            activeThumbColor: AppColors.surface,
            activeTrackColor: AppColors.primary,
            inactiveThumbColor: AppColors.surface,
            inactiveTrackColor: AppColors.soft,
          ),
        ],
      ),
    );
  }
}

/// 版本号：从安装包读取
class _VersionRow extends StatefulWidget {
  const _VersionRow();

  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  String _text = '—';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() => _text = info.version == info.buildNumber
          ? info.version
          : '${info.version} (${info.buildNumber})');
    }).catchError((_) {
      if (mounted) setState(() => _text = '未知');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.all(color: AppColors.ink, width: AppStroke.thin),
          ),
          child: const Center(
            child: AppIcon(AppIcons.info, size: 14, color: AppColors.ink),
          ),
        ),
        const SizedBox(width: 10),
        const Text('版本', style: AppText.label),
        const Spacer(),
        Text(_text, style: AppText.labelBold),
      ],
    );
  }
}
