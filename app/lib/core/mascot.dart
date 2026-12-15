/// 我的吉祥物
///
/// 两个人各有一个形象：lyj 是小熊，另一位是小兔。
/// 判断依据是 username —— 服务端 /me 和登录接口都已经返回，
/// 不需要新增接口或数据库字段。
///
/// 三种姿态与熊一一对应：
///   star  抱星（余额卡）
///   rest  睡觉（空态插画）
///   cheer 欢呼（签到页头）
library;

/// 吉祥物资源路径
///
/// [username] 为要显示的那位：我 → 自己的 username，TA → partner.username。
/// [pose] 取 'star' | 'rest' | 'cheer' | 'peek' | 'hopeful' | 'sad' | 'happy'
String myMascotAsset(String? username, {String pose = 'star'}) {
  final isBear = username == 'lyj';
  final animal = isBear ? 'bear' : 'bunny';
  return 'assets/illustrations/$animal-$pose.svg';
}

/// 按账号取「TA 的」吉祥物（待确认卡等 TA 视角的插画用）
String partnerMascotAsset(String? partnerUsername, {String pose = 'star'}) =>
    myMascotAsset(partnerUsername, pose: pose);
