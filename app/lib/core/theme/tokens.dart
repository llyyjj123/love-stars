import 'package:flutter/material.dart';

/// 设计令牌 —— 与 Figma「LS2」变量集一一对应
///
/// 命名对照：
///   Figma `color/paper`   → `AppColors.paper`
///   Figma `stroke/base`   → `AppStroke.base`
///   Figma `shadow/card`   → `AppShadow.card`
///   Figma `radius/card`   → `AppRadius.card`
///   Figma `text/title`    → `AppText.title`
///
/// 换肤只改本文件，页面不要写死色值 / 圆角 / 阴影。
class AppColors {
  // ---------- 纸面 / 表面 ----------
  /// 页面纸面背景（替代旧的粉渐变）
  static const paper = Color(0xFFFFF6EE);

  /// 卡片、输入框、弹层
  static const surface = Color(0xFFFFFFFF);

  /// 浅底、选中块、标签底
  static const soft = Color(0xFFFDEEE9);

  // ---------- 墨色 ----------
  /// 描边、硬阴影、主文字（暖棕黑，不用纯黑）
  static const ink = Color(0xFF2E2622);

  // ---------- 主色 ----------
  static const primary = Color(0xFFE8627B);
  static const primaryDeep = Color(0xFFC14A60);

  // ---------- 点缀 ----------
  /// 星星、奖励、徽章
  static const sunny = Color(0xFFF6C453);

  /// 星星的深色版（数字、图标），保证在浅底上够对比
  static const sunnyDeep = Color(0xFFC9922F);

  /// 完成、签到、成功
  static const mint = Color(0xFF7FBF9B);

  /// 信息、次要强调（少量）
  static const sky = Color(0xFF8EC5E8);

  /// 错误、危险操作
  static const coral = Color(0xFFE5604F);

  // ---------- 文字 ----------
  static const text2 = Color(0xFF6B5D57);
  static const text3 = Color(0xFFA89A93);

  // ============================================================
  // 旧皮肤常量（保留以兼容尚未改造的页面）
  //
  // 这些值指向新色板，语义近似但不等价。改造过程中逐页替换成
  // 上面的新令牌，全部替换完后删除本节。
  // ============================================================

  /// @deprecated 用 [paper]
  static const bgTop = paper;

  /// @deprecated 用 [paper]
  static const bgMid = paper;

  /// @deprecated 用 [paper]
  static const bgBottom = paper;

  /// @deprecated 用 [soft]
  static const subtle = soft;

  /// @deprecated 用 [soft]
  static const tintSoft = soft;

  /// @deprecated 用 [ink]
  static const border = soft;

  /// @deprecated 用 [ink]
  static const borderStrong = text3;

  /// @deprecated 用 [ink]
  static const text = ink;

  /// @deprecated 用 [primary]
  static const brand = primary;

  /// @deprecated 用 [primaryDeep]
  static const brandDeep = primaryDeep;

  /// @deprecated 用 [surface]
  static const onBrand = surface;

  /// @deprecated 用 [soft]
  static const tint = soft;

  /// @deprecated 用 [sunny]
  static const gold = sunny;

  /// @deprecated 用 [sunnyDeep]
  static const goldDeep = sunnyDeep;

  /// @deprecated 用 [soft]
  static const goldBg = soft;

  /// @deprecated 用 [mint]
  static const green = mint;

  /// @deprecated 用 [soft]
  static const greenBg = soft;

  /// @deprecated 用 [primary]
  static const pink = primary;

  /// @deprecated 用 [soft]
  static const pinkSoft = soft;
}

/// 描边粗细 —— 对应 Figma `stroke/thin | base | strong`
class AppStroke {
  /// 标签、次要描边
  static const thin = 1.5;

  /// 卡片、输入框
  static const base = 2.0;

  /// 主按钮、头像、主卡片
  static const strong = 2.5;
}

/// 硬阴影 —— 对应 Figma `shadow/*`
///
/// 关键：blurRadius 恒为 0，纯色 ink，右下偏移。
/// 不要用高斯柔光，那是旧皮肤的做法。
class AppShadow {
  /// 卡片 (3,3)
  static const card = BoxShadow(
    color: AppColors.ink,
    offset: Offset(3, 3),
    blurRadius: 0,
  );

  /// 主按钮 (4,4)
  static const button = BoxShadow(
    color: AppColors.ink,
    offset: Offset(4, 4),
    blurRadius: 0,
  );

  /// 标签、小贴纸 (2,2)
  static const tag = BoxShadow(
    color: AppColors.ink,
    offset: Offset(2, 2),
    blurRadius: 0,
  );

  /// 卡片阴影列表（BoxDecoration.boxShadow 需要 List）
  static const cardList = [card];
  static const buttonList = [button];
  static const tagList = [tag];
}

/// 圆角 —— 对应 Figma `radius/*`
class AppRadius {
  /// 徽章、小标签
  static const tag = 8.0;

  /// 按钮
  static const btn = 12.0;

  /// 卡片
  static const card = 14.0;

  /// 底部弹层
  static const sheet = 22.0;

  /// 全圆
  static const full = 999.0;

  // ---------- 旧别名（兼容，改造完删除） ----------
  /// @deprecated 用 [tag]
  static const sm = tag;

  /// @deprecated 用 [btn]
  static const md = btn;

  /// @deprecated 用 [card]
  static const lg = card;

  /// @deprecated 用 [card]
  static const xl = card;
}

class AppSpacing {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
}

/// 字体族 —— 标题用得意黑，正文用系统无衬线
class AppFont {
  /// 得意黑 Smiley Sans（pubspec 已声明，OFL 1.1）
  static const display = 'SmileySans';

  /// 正文用系统字体，传 null 表示跟随 ThemeData
  static const body = null;
}

/// 字号 / 字重 —— 对应 Figma `text/*`
///
/// 标题（display / title / headline）用得意黑；
/// 正文（body / label / caption）用系统无衬线。
class AppText {
  /// 30px，大标题（首页问候、页面主标题）
  static const display = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.25,
  );

  /// 20px，次级标题（卡片标题、导航栏标题）
  static const title = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );

  /// 16px，小标题（卡片内标题、按钮文字）
  static const headline = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.35,
  );

  /// 15px，正文
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
    height: 1.45,
  );

  /// 15px，正文加粗
  static const bodyBold = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.45,
  );

  /// 13px，标签
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.text2,
    height: 1.4,
  );

  /// 13px，标签加粗
  static const labelBold = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.4,
  );

  /// 11px，说明 / 弱化
  static const caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.text3,
    height: 1.4,
  );

  // ---------- 数字专用（余额、奖励星数） ----------
  // 得意黑对数字的表现更稳，比系统字体更有辨识度

  /// 36px 大数字（账本余额）
  static const num36 = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.1,
  );

  /// 28px 数字（首页余额、物品价格）
  static const num28 = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.1,
  );

  /// 22px 数字（奖励星数、小标题数字）
  static const num22 = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.15,
  );

  // ---------- 页面标题 ----------

  /// 24px 页面主标题（首页、任务中心、物品页、我的）
  static const pageTitle = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.25,
  );

  /// 20px 导航栏标题（详情、账本、设置等子页）
  static const navTitle = TextStyle(
    fontFamily: AppFont.display,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );
}

/// 背景 —— 旧皮肤是渐变，新皮肤是纯色纸面
///
/// 保留常量名避免改动调用点，值改成纯色。
const kBgGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [AppColors.paper, AppColors.paper],
);
