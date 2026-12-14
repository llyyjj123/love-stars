import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme/tokens.dart';

/// SVG 图标组件
///
/// 替换 Material Icons，统一描边语言（24 网格 / 线宽 2.2 / 圆角端点）。
/// 图标用 `currentColor` 着色，这里通过 colorFilter 注入颜色。
///
/// 用法：
/// ```dart
/// AppIcon(Icons2.home, size: 22, color: AppColors.primary)
/// ```
class AppIcon extends StatelessWidget {
  /// 资源名，不含路径和扩展名，例如 'ic-home'
  final String name;
  final double size;
  final Color? color;

  const AppIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        color ?? AppColors.ink,
        BlendMode.srcIn,
      ),
    );
  }
}

/// Material Icons → SVG 资源名 的映射
///
/// 页面里替换时用 `Icon(Icons.home)` → `AppIcon(AppIcons.home)`。
class AppIcons {
  // ---------- 导航 ----------
  static const home = 'ic-home';
  static const homeOutlined = 'ic-home';
  static const task = 'ic-task';
  static const gift = 'ic-gift';
  static const giftOutlined = 'ic-gift';
  static const me = 'ic-me';
  static const person = 'ic-me';
  static const personOutlined = 'ic-me';

  // ---------- 操作 ----------
  static const add = 'ic-plus';
  static const addCircleOutline = 'ic-plus';
  static const remove = 'ic-minus';
  static const arrowBack = 'ic-arrow-left';
  static const arrowForward = 'ic-arrow-right';
  static const chevronRight = 'ic-chevron-right';
  static const close = 'ic-close';
  static const check = 'ic-check';
  static const checkCircle = 'ic-check';
  static const checkCircleOutline = 'ic-check';
  static const expandMore = 'ic-expand-down';
  static const expandLess = 'ic-expand-down';
  static const edit = 'ic-edit';
  static const trash = 'ic-trash';
  static const more = 'ic-more';

  // ---------- 内容 ----------
  static const calendar = 'ic-calendar';
  static const calendarToday = 'ic-calendar';
  static const send = 'ic-send';
  static const ledger = 'ic-ledger';
  static const receiptLong = 'ic-ledger';
  static const settings = 'ic-settings';
  static const settingsOutlined = 'ic-settings';
  static const notes = 'ic-notes';
  static const stickyNote = 'ic-notes';
  static const checklist = 'ic-checklist';
  static const bag = 'ic-bag';
  static const camera = 'ic-camera';
  static const photoCamera = 'ic-camera';
  static const addAPhoto = 'ic-camera';
  static const photoLibrary = 'ic-library';
  static const library = 'ic-library';
  static const clock = 'ic-clock';
  static const schedule = 'ic-clock';
  static const trophy = 'ic-trophy';
  static const flame = 'ic-flame';
  static const moon = 'ic-moon';

  // ---------- 状态 ----------
  static const info = 'ic-info';
  static const infoOutline = 'ic-info';
  static const alert = 'ic-alert';
  static const errorOutline = 'ic-alert';
  static const heart = 'ic-heart';
  static const favorite = 'ic-heart';
  static const favoriteBorder = 'ic-heart';
  static const sparkle = 'ic-sparkle';
  static const autoAwesome = 'ic-sparkle';
  static const starLine = 'ic-star-line';
  static const brokenImage = 'ic-broken-image';
  static const brokenImageOutlined = 'ic-broken-image';
  // 密码框右侧的显示 / 隐藏切换：隐藏密码时显示眼睛（点按查看），显示密码时显示斜杠眼睛（点按隐藏）
  static const eye = 'ic-eye';
  static const eyeOff = 'ic-eye-off';
  static const lock = 'ic-lock';
  static const lockOutline = 'ic-lock';
  static const user = 'ic-user';
}
