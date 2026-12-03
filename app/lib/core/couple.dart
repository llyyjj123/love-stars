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

/// 当前会话的「在一起天数」。
final daysTogetherProvider = FutureProvider<int>((ref) async {
  final me = await ref.watch(apiClientProvider).me();
  return daysTogetherFrom(me['togetherSince'] as String?);
});
