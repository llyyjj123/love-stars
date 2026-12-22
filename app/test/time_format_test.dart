import 'package:flutter_test/flutter_test.dart';
import 'package:love_stars/core/time_format.dart';

void main() {
  test('UTC 时刻按北京时间（UTC+8）展示，跨天正确进位', () {
    // 2026-12-21 16:12 UTC = 2026-12-22 00:12 北京时间
    final t = DateTime.parse('2026-12-21T16:12:00.000Z');
    expect(formatMonthDayTime(t), '12 月 22 日 00:12');
    expect(formatMonthDay(t), '12 月 22 日');
    expect(formatFullDate(t), '2026 年 12 月 22 日');
  });

  test('北京时间白天不偏移', () {
    final t = DateTime.parse('2026-12-22T04:30:00.000Z');
    expect(formatMonthDayTime(t), '12 月 22 日 12:30');
  });

  test('跨月与跨年边界按北京时间进位', () {
    expect(formatMonthDayTime(DateTime.parse('2026-12-31T16:05:00.000Z')), '1 月 1 日 00:05');
    expect(formatFullDate(DateTime.parse('2026-12-31T23:59:00.000Z')), '2027 年 1 月 1 日');
  });

  test('无论入参是 UTC 还是本地时间，都按绝对时刻换算', () {
    final utc = DateTime.parse('2026-12-21T16:12:00.000Z');
    expect(formatMonthDayTime(utc.toLocal()), formatMonthDayTime(utc));
  });
}
