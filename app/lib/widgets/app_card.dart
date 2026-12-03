import 'package:flutter/material.dart';

import '../core/theme/tokens.dart';

/// 基础卡片 —— 对应 Figma `Card/Base`
///
/// 新粗野样式：白底（或浅底）+ ink 描边 + 硬阴影 + 圆角 14。
/// 这是全站最常用的容器，改这里等于改所有卡片的外观。
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// 卡片底色。不传则用 [AppColors.surface]（纯白）
  final Color? color;

  /// 描边颜色。不传则用 [AppColors.ink]（墨色描边是默认语言）
  final Color? borderColor;

  /// 描边粗细。传 0 表示不要描边（例如全屏弹层内部）
  final double strokeWidth;

  /// 是否投影。默认投；列表内的紧凑行可以关掉避免视觉噪音
  final bool shadow;

  /// 投影样式，默认 [AppShadow.card] (3,3)
  final List<BoxShadow>? shadowStyle;

  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.x4),
    this.radius = AppRadius.card,
    this.color,
    this.borderColor,
    this.strokeWidth = AppStroke.base,
    this.shadow = true,
    this.shadowStyle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: strokeWidth > 0
          ? Border.all(
              color: borderColor ?? AppColors.ink,
              width: strokeWidth,
            )
          : null,
      boxShadow: shadow ? (shadowStyle ?? AppShadow.cardList) : null,
    );

    final content = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (onTap == null) return content;

    // 点击态：按下时整体右下位移 2px，阴影收缩到 (1,1)
    // —— 模拟「按进去」的物理感，是新粗野的标配交互
    return _PressableCard(
      radius: radius,
      color: color ?? AppColors.surface,
      strokeWidth: strokeWidth,
      borderColor: borderColor ?? AppColors.ink,
      shadow: shadow,
      onTap: onTap!,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _PressableCard extends StatefulWidget {
  final Widget child;
  final double radius;
  final Color color;
  final double strokeWidth;
  final Color borderColor;
  final bool shadow;
  final VoidCallback onTap;

  const _PressableCard({
    required this.child,
    required this.radius,
    required this.color,
    required this.strokeWidth,
    required this.borderColor,
    required this.shadow,
    required this.onTap,
  });

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(
          _pressed ? 2 : 0,
          _pressed ? 2 : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(widget.radius),
          border: widget.strokeWidth > 0
              ? Border.all(
                  color: widget.borderColor,
                  width: widget.strokeWidth,
                )
              : null,
          boxShadow: widget.shadow
              ? [
                  BoxShadow(
                    color: AppColors.ink,
                    offset: _pressed ? const Offset(1, 1) : const Offset(3, 3),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: widget.child,
      ),
    );
  }
}
