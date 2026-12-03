import 'package:flutter/material.dart';

import '../core/theme/tokens.dart';

/// 标签色调 —— 对应 Figma `Tag/tone`
enum BrutalTagTone {
  /// 待确认：阳光黄
  warn,

  /// 已完成：薄荷绿
  done,

  /// 进行中：天空蓝
  info,

  /// 待接受：浅底
  soft,

  /// 待我确认：实心莓红（最醒目，用于核心入口）
  primary,
}

/// 新粗野风格标签 / 徽章
///
/// 浅底 + 细描边 + (2,2) 硬阴影，圆角 8。
/// `primary` 是实心填充，用于「待我确认」这种必须抢眼的场景。
class BrutalTag extends StatelessWidget {
  final String label;
  final BrutalTagTone tone;

  /// 左侧小圆点（红点提醒用）
  final bool dot;

  const BrutalTag({
    super.key,
    required this.label,
    this.tone = BrutalTagTone.soft,
    this.dot = false,
  });

  Color get _bg {
    switch (tone) {
      case BrutalTagTone.warn:
        return AppColors.sunny;
      case BrutalTagTone.done:
        return AppColors.mint;
      case BrutalTagTone.info:
        return AppColors.sky;
      case BrutalTagTone.soft:
        return AppColors.soft;
      case BrutalTagTone.primary:
        return AppColors.primary;
    }
  }

  Color get _fg =>
      tone == BrutalTagTone.primary ? AppColors.surface : AppColors.ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(AppRadius.tag),
        border: Border.all(
          color: tone == BrutalTagTone.soft
              ? AppColors.text3
              : AppColors.ink,
          width: AppStroke.thin,
        ),
        boxShadow: AppShadow.tagList,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: _fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _fg,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
