import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers/providers.dart';

/// 在一起的天数。
///
/// 纪念日来自服务端 `/me` 返回的 `togetherSince`（ISO 日期字符串），
/// 客户端只做「今天 - 纪念日」的天数换算，不写死任何日期。
///
/// 服务端没配（返回 null）时回退到 0，界面显示「还没设置纪念日」，
/// 而不是显示一个编造出来的天数。
int daysTogetherFrom(String? since) {
  if (since == null || since.isEmpty) return 0;
  final start = DateTime.tryParse(since);
  if (start == null) return 0;
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(start.year, start.month, start.day))
      .inDays;
  return days < 0 ? 0 : days + 1;
}

/// 纪念日原始值（YYYY-MM-DD），来自 `/me` 的 togetherSince。
final togetherSinceProvider = FutureProvider<String?>((ref) async {
  final me = await ref.watch(apiClientProvider).me();
  return me['togetherSince'] as String?;
});

/// 当前会话的「在一起天数」。
final daysTogetherProvider = FutureProvider<int>((ref) async {
  final since = await ref.watch(togetherSinceProvider.future);
  return daysTogetherFrom(since);
});

/// 里程碑：第 100 / 200 / 365 / 520 / 1000 天与每个周年（365 的整数倍）。
/// 返回 null 表示不是特别的日子。
String? milestoneText(int days) {
  if (days <= 0) return null;
  switch (days) {
    case 100:
      return '在一起 100 天啦';
    case 200:
      return '在一起 200 天啦';
    case 520:
      return '在一起 520 天啦';
    case 1000:
      return '在一起 1000 天啦';
  }
  if (days % 365 == 0) {
    final years = days ~/ 365;
    return years == 1 ? '一周年快乐' : '在一起 $years 周年啦';
  }
  return null;
}
