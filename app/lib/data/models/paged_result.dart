/// 分页列表的统一结果。
///
/// 服务端对「已完成任务」「兑换记录（我兑换的 / 我已兑现的）」返回：
///   { items: [...], nextCursor: string | null, total: number }
/// nextCursor 为 null 表示没有下一页。
class PagedResult<T> {
  final List<T> items;
  final String? nextCursor;
  final int total;

  const PagedResult({
    required this.items,
    required this.nextCursor,
    required this.total,
  });

  factory PagedResult.fromJson(
    Map<String, dynamic> j,
    T Function(Map<String, dynamic>) parse,
  ) {
    final list = (j['items'] as List<dynamic>? ?? const [])
        .map((e) => parse(e as Map<String, dynamic>))
        .toList();
    return PagedResult(
      items: list,
      nextCursor: j['nextCursor'] as String?,
      total: (j['total'] as num?)?.toInt() ?? list.length,
    );
  }

  bool get hasMore => nextCursor != null;

  PagedResult<T> append(PagedResult<T> next) => PagedResult(
        items: [...items, ...next.items],
        nextCursor: next.nextCursor,
        total: next.total,
      );
}
