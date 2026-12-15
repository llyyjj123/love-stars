/**
 * 列表分页公共逻辑。
 *
 * 约定：
 *   - limit 默认 30，合法范围 1~100；非整数或越界按默认/边界处理
 *   - cursor 是上一页最后一条记录的 id（可选）
 *   - 分页响应统一为 { items, nextCursor, total }
 *     其中 nextCursor 为 null 表示没有下一页
 */
export interface PageParams {
  limit: number;
  cursor: string | null;
}

export interface Paged<T> {
  items: T[];
  nextCursor: string | null;
  total: number;
}

export function pageParams(url: URL, defaultLimit = 30): PageParams {
  const raw = Number(url.searchParams.get('limit') ?? defaultLimit);
  const limit = Number.isInteger(raw) ? Math.min(100, Math.max(1, raw)) : defaultLimit;
  const cursor = url.searchParams.get('cursor');
  return { limit, cursor: cursor && cursor.length > 0 ? cursor : null };
}

/**
 * 内存版列表分页：按 createdAt 倒序、id 倒序（与服务端 Prisma 版排序一致）。
 * cursor 不在列表里（可能是过期或伪造的）时抛 CURSOR_INVALID。
 */
export function pageRows<T extends { id: string; createdAt: Date }>(
  rows: T[],
  params: PageParams,
): Paged<T> {
  const sorted = [...rows].sort((a, b) => {
    const diff = b.createdAt.getTime() - a.createdAt.getTime();
    if (diff !== 0) return diff;
    return a.id < b.id ? 1 : a.id > b.id ? -1 : 0;
  });
  let start = 0;
  if (params.cursor) {
    const idx = sorted.findIndex((r) => r.id === params.cursor);
    if (idx < 0) throw Object.assign(new Error('invalid cursor'), { code: 'CURSOR_INVALID' });
    start = idx + 1;
  }
  const items = sorted.slice(start, start + params.limit);
  const hasMore = start + params.limit < sorted.length;
  return {
    items,
    nextCursor: hasMore && items.length > 0 ? items[items.length - 1].id : null,
    total: sorted.length,
  };
}
