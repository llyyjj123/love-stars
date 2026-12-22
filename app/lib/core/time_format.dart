/// 时间展示工具 —— 固定按北京时间（UTC+8）显示。
///
/// 服务端把时刻统一按 UTC 存储并返回 ISO 字符串（如 `2026-12-21T16:12:00.000Z`），
/// 签到日期、连续签到、本周区间等「自然日」也固定按 UTC+8 计算。
/// 因此客户端展示时间时不能直接读 `DateTime` 的字段（那样读到的是 UTC 钟面，
/// 会比北京时间慢 8 小时），也不能跟随设备时区 —— 否则和签到日期对不上。
///
/// 所有页面统一调用这里的函数，不要在页面里自己拼 `.month/.day/.hour`。
library;

/// 北京时间相对 UTC 的偏移
const beijingOffset = Duration(hours: 8);

/// 把任意时刻转换为「北京时间钟面」的 [DateTime]。
///
/// 返回值用 UTC 承载北京时间的年月日时分：只读取 year/month/day/hour/minute，
/// 不要再对它调用 `toLocal()`。
DateTime toBeijing(DateTime t) => t.toUtc().add(beijingOffset);

String _two(int v) => v.toString().padLeft(2, '0');

/// `12 月 22 日`
String formatMonthDay(DateTime t) {
  final b = toBeijing(t);
  return '${b.month} 月 ${b.day} 日';
}

/// `12 月 22 日 00:12`
String formatMonthDayTime(DateTime t) {
  final b = toBeijing(t);
  return '${b.month} 月 ${b.day} 日 ${_two(b.hour)}:${_two(b.minute)}';
}

/// `2026 年 12 月 22 日`
String formatFullDate(DateTime t) {
  final b = toBeijing(t);
  return '${b.year} 年 ${b.month} 月 ${b.day} 日';
}
