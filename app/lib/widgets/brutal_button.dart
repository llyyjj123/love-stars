import 'package:flutter/material.dart';

import '../core/theme/tokens.dart';

/// 按钮变体 —— 对应 Figma `Button/Primary | Secondary | Danger`
enum BrutalButtonTone {
  /// 主按钮：莓红填充 + ink 描边 + (4,4) 硬阴影
  primary,

  /// 次按钮：白底 + ink 描边 + (2,2) 硬阴影
  secondary,

  /// 危险按钮：白底 + 珊瑚描边 + 珊瑚阴影
  danger,
}

/// 新粗野风格按钮
///
/// 与 Material 的 ElevatedButton 的区别：
///   - 硬阴影（零模糊）而不是高斯柔光
///   - 按下时整体右下位移，阴影收缩，有物理按压感
///   - 描边是 ink 或 coral，不是「无边框」
///
/// 全宽按钮传 `expand: true`；需要固定宽度直接给 `width`。
class BrutalButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final BrutalButtonTone tone;
  final IconData? icon;

  /// 撑满父容器宽度
  final bool expand;

  /// 固定宽度（expand 为 false 时生效）
  final double? width;

  /// 固定高度，默认 52
  final double height;

  const BrutalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = BrutalButtonTone.primary,
    this.icon,
    this.expand = true,
    this.width,
    this.height = 52,
  });

  @override
  State<BrutalButton> createState() => _BrutalButtonState();
}

class _BrutalButtonState extends State<BrutalButton> {
  bool _pressed = false;

  bool get _disabled => widget.onPressed == null;

  Color get _fill {
    if (_disabled) return AppColors.soft;
    switch (widget.tone) {
      case BrutalButtonTone.primary:
        return AppColors.primary;
      case BrutalButtonTone.secondary:
      case BrutalButtonTone.danger:
        return AppColors.surface;
    }
  }

  Color get _stroke {
    if (_disabled) return AppColors.text3;
    return widget.tone == BrutalButtonTone.danger
        ? AppColors.coral
        : AppColors.ink;
  }

  Color get _text {
    if (_disabled) return AppColors.text3;
    switch (widget.tone) {
      case BrutalButtonTone.primary:
        return AppColors.surface;
      case BrutalButtonTone.secondary:
        return AppColors.ink;
      case BrutalButtonTone.danger:
        return AppColors.coral;
    }
  }

  /// 主按钮阴影最大 (4,4)，其余 (2,2)；按下统一收缩到 1
  Offset get _shadowOffset {
    if (_disabled || !_pressed) {
      return widget.tone == BrutalButtonTone.primary
          ? const Offset(4, 4)
          : const Offset(2, 2);
    }
    return const Offset(1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      onTapDown: _disabled ? null : (_) => setState(() => _pressed = true),
      onTapUp: _disabled ? null : (_) => setState(() => _pressed = false),
      onTapCancel: _disabled ? null : () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        height: widget.height,
        width: widget.expand ? double.infinity : widget.width,
        transform: Matrix4.translationValues(
          _pressed ? 2 : 0,
          _pressed ? 2 : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: _fill,
          borderRadius: BorderRadius.circular(AppRadius.btn),
          border: Border.all(color: _stroke, width: AppStroke.strong),
          boxShadow: _disabled
              ? null
              : [
                  BoxShadow(
                    color: widget.tone == BrutalButtonTone.danger
                        ? AppColors.coral
                        : AppColors.ink,
                    offset: _shadowOffset,
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18, color: _text),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: AppFont.display,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _text,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return btn;
  }
}
