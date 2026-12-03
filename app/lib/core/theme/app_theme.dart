import 'package:flutter/material.dart';

import 'tokens.dart';

/// 全局主题
///
/// 新粗野 × 温馨卡通的规则（来自 Figma 令牌）：
///   - 描边默认 ink，彩色只用于填充
///   - 阴影恒为硬阴影（blurRadius = 0），右下偏移
///   - 背景是纯色纸面，不用渐变
///
/// 注意：Material 的 elevation 只能产生高斯柔光，做不出硬阴影，
/// 所以这里用自定义 ShapeBorder 画实心投影。
ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      surface: AppColors.surface,
      error: AppColors.coral,
    ),
    // 正文用系统无衬线；标题由 AppText 显式指定得意黑
    fontFamily: null,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: AppFont.display,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      iconTheme: IconThemeData(color: AppColors.ink),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        disabledBackgroundColor: AppColors.soft,
        disabledForegroundColor: AppColors.text3,
        minimumSize: const Size(double.infinity, 52),
        // 硬阴影靠 ShapeBorder 画，elevation 必须为 0
        elevation: 0,
        shape: const _HardShadowShape(
          radius: AppRadius.btn,
          strokeWidth: AppStroke.strong,
          strokeColor: AppColors.ink,
          shadow: AppShadow.button,
        ),
        textStyle: const TextStyle(
          fontFamily: AppFont.display,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.surface,
        disabledForegroundColor: AppColors.text3,
        minimumSize: const Size(double.infinity, 52),
        side: const BorderSide(color: AppColors.ink, width: AppStroke.strong),
        shape: const _HardShadowShape(
          radius: AppRadius.btn,
          strokeWidth: AppStroke.strong,
          strokeColor: AppColors.ink,
          shadow: AppShadow.tag,
        ),
        textStyle: const TextStyle(
          fontFamily: AppFont.display,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryDeep,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(fontSize: 15, color: AppColors.text3),
      // 默认态：base 描边
      border: _inputBorder(AppColors.ink, AppStroke.base),
      enabledBorder: _inputBorder(AppColors.ink, AppStroke.base),
      // 聚焦态：strong 描边 + ink 边
      focusedBorder: _inputBorder(AppColors.ink, AppStroke.strong),
      // 错误态：珊瑚色描边
      errorBorder: _inputBorder(AppColors.coral, AppStroke.base),
      focusedErrorBorder: _inputBorder(AppColors.coral, AppStroke.strong),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.soft,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(fontSize: 14, color: AppColors.surface),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.btn),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.ink, width: AppStroke.base),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: AppFont.display,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      contentTextStyle: const TextStyle(fontSize: 15, color: AppColors.text2),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        side: BorderSide(color: AppColors.ink, width: AppStroke.base),
      ),
    ),
  );
}

/// 输入框描边
OutlineInputBorder _inputBorder(Color color, double width) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.btn),
    borderSide: BorderSide(color: color, width: width),
  );
}

/// 硬阴影形状
///
/// Material 的 elevation 画的是高斯模糊阴影，做不出「纯色、零模糊、右下偏移」。
/// 这里重写 paint：先画偏移的实心色块（阴影），再画描边和填充。
class _HardShadowShape extends OutlinedBorder {
  final double radius;
  final double strokeWidth;
  final Color strokeColor;
  final BoxShadow shadow;

  const _HardShadowShape({
    required this.radius,
    required this.strokeWidth,
    required this.strokeColor,
    required this.shadow,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  ShapeBorder scale(double t) => _HardShadowShape(
        radius: radius * t,
        strokeWidth: strokeWidth * t,
        strokeColor: strokeColor,
        shadow: shadow,
      );

  @override
  OutlinedBorder copyWith({BorderSide? side}) => this;

  Path _path(Rect rect) {
    return Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(strokeWidth));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    // 1. 硬阴影：把形状右下偏移后填纯色。
    //    ★ 必须用 difference 减掉按钮本体，否则阴影会盖住整个按钮，
    //      只从左上角漏出一条底色（这是之前渲染成黑块的根因）。
    if (shadow.blurRadius == 0) {
      final shadowPath = _path(rect.shift(shadow.offset));
      final bodyPath = _path(rect);
      final visibleShadow = Path.combine(
        PathOperation.difference,
        shadowPath,
        bodyPath,
      );
      canvas.drawPath(visibleShadow, Paint()..color = shadow.color);
    }

    // 2. 描边（填充由 Material 的 backgroundColor 负责，这里不重复画）
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = strokeColor;
    canvas.drawPath(_path(rect.deflate(strokeWidth / 2)), strokePaint);
  }
}
