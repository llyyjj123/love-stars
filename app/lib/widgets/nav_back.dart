import 'package:flutter/material.dart';

import '../core/theme/tokens.dart';
import 'app_icon.dart';

/// 统一的返回按钮：40×40 描边方块 + 硬阴影
///
/// 所有子页导航栏都用它，避免每页重复写 IconButton + styleFrom。
class NavBack extends StatelessWidget {
  final VoidCallback? onTap;
  final String icon;

  const NavBack({super.key, this.onTap, this.icon = AppIcons.arrowBack});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.maybePop(context),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.btn),
          border: Border.all(color: AppColors.ink, width: AppStroke.base),
          boxShadow: AppShadow.tagList,
        ),
        child: Center(
          child: AppIcon(icon, size: 18, color: AppColors.ink),
        ),
      ),
    );
  }
}

/// 统一的子页导航栏：返回 + 居中标题 + 右侧占位
class NavHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  const NavHeader({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          NavBack(onTap: onBack),
          Expanded(
            child: Center(
              child: Text(
                title,
                style: AppText.navTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          SizedBox(width: 40, child: trailing),
        ],
      ),
    );
  }
}
