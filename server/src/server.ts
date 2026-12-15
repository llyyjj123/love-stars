import { createServer, IncomingMessage, ServerResponse } from 'node:http';
import { AppError } from './ledger';
import { AuthError, hashPassword, verifyPassword, TokenService, LoginGuard, IdempotencyStore } from './auth';
import { CheckinService, TaskService, RedemptionService, OPENING, dateKeyOf, Item } from './domain';
import { createWorld, LedgerStore, Ledger } from './ledger';
import { pageRows, pageParams } from './paging';

/** 统一响应：{ ok, data } 或 { ok:false, error:{code,message}, traceId } */
function send(res: ServerResponse, status: number, body: unknown) {
  const json = JSON.stringify(body);
  res.setHeader('access-control-allow-origin', '*');
  res.setHeader('access-control-expose-headers', 'x-access-token');
  res.writeHead(status, { 'content-type': 'application/json; charset=utf-8' });
  res.end(json);
}
function ok(res: ServerResponse, data: unknown) {
  send(res, 200, { ok: true, data });
}
function fail(res: ServerResponse, status: number, code: string, message: string, traceId: string) {
  send(res, status, { ok: false, error: { code, message }, traceId });
}

const CODE_TO_STATUS: Record<string, number> = {
  AUTH_INVALID_CREDENTIALS: 401,
  AUTH_LOCKED: 423,
  AUTH_TOKEN_EXPIRED: 401,
  AUTH_REQUIRED: 401,
  DATE_INVALID: 400,
  STARS_INSUFFICIENT: 409,
  CHECKIN_ALREADY_DONE: 409,
  TASK_NOT_FOUND: 404,
  TASK_ILLEGAL_TRANSITION: 409,
  TASK_NOT_ALLOWED: 403,
  TASK_CANNOT_CONFIRM_OWN: 403,
  TASK_REWARD_INVALID: 400,
  ITEM_NOT_FOUND: 404,
  ITEM_NOT_LISTED: 409,
  ITEM_PRICE_INVALID: 409,
  REDEMPTION_NOT_FOUND: 404,
  REDEMPTION_NOT_ALLOWED: 403,
  REDEMPTION_QTY_INVALID: 400,
  REDEMPTION_PHOTO_REQUIRED: 400,
  REDEMPTION_ALREADY_FULFILLED: 409,
  REDEMPTION_NOTE_TOO_LONG: 400,
  NUDGE_TOO_FREQUENT: 429,
  AMOUNT_INVALID: 400,
  ACCOUNT_NOT_FOUND: 500,
  NOT_FOUND: 404,
  METHOD_NOT_ALLOWED: 405,
  CURSOR_INVALID: 400,
};

function readBody(req: IncomingMessage): Promise<any> {
  return new Promise((resolve, reject) => {
    const chunks: Buffer[] = [];
    let size = 0;
    req.on('data', (c: Buffer) => {
      size += c.length;
      if (size > 2 * 1024 * 1024) { reject(new AppError('BODY_TOO_LARGE')); return; }
      chunks.push(c);
    });
    req.on('end', () => {
      if (!chunks.length) return resolve({});
      try { resolve(JSON.parse(Buffer.concat(chunks).toString('utf8'))); }
      catch { reject(new AppError('BODY_INVALID')); }
    });
    req.on('error', reject);
  });
}

export interface ServerOptions {
  jwtSecret: string;
  users: { id: string; username: string; password: string; displayName: string }[];
  items: Item[];
  port?: number;
}

export function buildServer(opts: ServerOptions) {
  const { store, ledger } = createWorld(opts.users.map((u) => u.id));
  const checkin = new CheckinService(ledger);
  const tasks = new TaskService(ledger);
  const itemsMap = new Map(opts.items.map((i) => [i.id, i]));
  const redemptions = new RedemptionService(ledger, itemsMap);

  const TOKEN_TTL_MS = 7 * 24 * 3600_000;
  const tokens = new TokenService(opts.jwtSecret, TOKEN_TTL_MS);
  const guard = new LoginGuard();
  const idem = new IdempotencyStore();
  // 纪念日：AppConfig 的等价物（内存版）。'' 表示未设置，回退到 COUPLE_SINCE
  let togetherSince: string | null = process.env.COUPLE_SINCE ?? null;

  const passwords = new Map<string, string>();
  const byId = new Map<string, { id: string; username: string; displayName: string }>();
  for (const u of opts.users) {
    passwords.set(u.username, hashPassword(u.password));
    byId.set(u.id, { id: u.id, username: u.username, displayName: u.displayName });
  }
  const partnerOf = (id: string) => opts.users.find((u) => u.id !== id)!.id;

  // 开户礼：每个用户一次性（幂等键含 userId）
  for (const u of opts.users) {
    ledger.mint(u.id, OPENING, 'opening', 'init:' + u.id, '开户礼');
  }

  function auth(req: IncomingMessage, res: ServerResponse): { id: string } {
    const h = req.headers.authorization ?? '';
    const m = /^Bearer (.+)$/.exec(h);
    if (!m) throw new AuthError('AUTH_REQUIRED', 'missing token');
    const v = tokens.verify(m[1]);
    if (!v) throw new AuthError('AUTH_TOKEN_EXPIRED', 'invalid or expired token');
    // 滑动续期：剩余不足一半时在响应头下发新令牌
    if (v.exp - Date.now() < TOKEN_TTL_MS / 2) {
      res.setHeader('x-access-token', tokens.issue(v.userId));
    }
    return { id: v.userId };
  }

  // 本周小结（内存版）：口径与 Prisma 版一致
  function weekSummaryOf(userId: string, now = new Date()) {
    const tz = 8 * 3600_000;
    const local = new Date(now.getTime() + tz);
    const dow = (local.getUTCDay() + 6) % 7;
    const mondayLocal = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate() - dow);
    const from = new Date(mondayLocal - tz);
    const to = new Date(from.getTime() + 7 * 24 * 3600_000);
    const weekStart = dateKeyOf(from);
    const acc = store.userAccount(userId);
    let earned = 0;
    let spent = 0;
    for (const e of store.entries) {
      if (e.accountId !== acc.id) continue;
      const at = e.createdAt ?? from;
      if (at < from || at >= to) continue;
      const op = store.ops.find((o) => o.id === e.opId);
      if (op?.bizType === 'opening') continue;
      if (e.delta > 0) earned += e.delta; else spent += -e.delta;
    }
    // 内存版 TaskService 没存 confirmedAt（Prisma 版有）：测试用 submittedAt 近似本周完成。
    const done = [...tasks.tasks.values()].filter(
      (t) => t.assigneeId === userId && t.status === 'confirmed'
        && t.submittedAt && t.submittedAt >= from && t.submittedAt < to,
    ).length;
    const reds = [...redemptions.redemptions.values()].filter(
      (r) => r.redeemerId === userId && r.createdAt >= from && r.createdAt < to,
    ).length;
    const pendingInbox = redemptions.pendingFor(userId).length;
    return { weekStart, earned, spent, tasksDone: done, redemptions: reds, pendingInbox };
  }

  const server = createServer(async (req, res) => {
    const traceId = Math.random().toString(36).slice(2, 10);
    const url = new URL(req.url ?? '/', 'http://localhost');
    const path = url.pathname.replace(/^\/api\/v1/, '');
    const method = req.method ?? 'GET';

    try {
      // ---------- 公开 ----------
      if (path === '/auth/login' && method === 'POST') {
        const body = await readBody(req);
        const username = String(body.username ?? '');
        guard.check(username);
        const stored = passwords.get(username);
        if (!stored || !verifyPassword(String(body.password ?? ''), stored)) {
          guard.fail(username);
          throw new AuthError('AUTH_INVALID_CREDENTIALS', 'wrong username or password');
        }
        guard.reset(username);
        const user = opts.users.find((u) => u.username === username)!;
        return ok(res, {
          accessToken: tokens.issue(user.id),
          user: byId.get(user.id),
          partner: byId.get(partnerOf(user.id)),
        });
      }

      if (path === '/health' && method === 'GET') {
        return ok(res, { status: 'up', ledger: ledger.reconcile() });
      }

      // ---------- 需要登录 ----------
      const me = auth(req, res);

      if (path === '/me' && method === 'GET') {
        return ok(res, {
          user: byId.get(me.id),
          partner: byId.get(partnerOf(me.id)),
          balance: store.userAccount(me.id).balance,
          partnerBalance: store.userAccount(partnerOf(me.id)).balance,
          togetherSince,
        });
      }

      if (path === '/me/together-since' && method === 'PUT') {
        const b = await readBody(req);
        const date = String(b.date ?? '').trim();
        if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
          throw new AppError('DATE_INVALID', 'date must be YYYY-MM-DD');
        }
        const [y, m, d] = date.split('-').map(Number);
        const parsed = new Date(Date.UTC(y, m - 1, d));
        if (parsed.getUTCFullYear() !== y || parsed.getUTCMonth() !== m - 1 || parsed.getUTCDate() !== d) {
          throw new AppError('DATE_INVALID', 'date is not a real day');
        }
        const today = new Date(Date.now() + 8 * 3600_000).toISOString().slice(0, 10);
        if (date > today) throw new AppError('DATE_INVALID', 'date cannot be in the future');
        togetherSince = date;
        return ok(res, { togetherSince: date });
      }

      if (path === '/wallet' && method === 'GET') {
        return ok(res, {
          balance: store.userAccount(me.id).balance,
          escrowed: store.escrowAccount().balance,
        });
      }

      if (path === '/wallets' && method === 'GET') {
        return ok(res, {
          mine: store.userAccount(me.id).balance,
          partner: store.userAccount(partnerOf(me.id)).balance,
          partnerPending: redemptions.pendingFor(partnerOf(me.id)).length,
        });
      }

      if (path === '/weekly-summary' && method === 'GET') {
        return ok(res, weekSummaryOf(me.id));
      }

      if (path === '/memories' && method === 'GET') {
        const requested = Number(url.searchParams.get('limit') ?? 100);
        const limit = Number.isInteger(requested) ? Math.min(200, Math.max(1, requested)) : 100;
        const list = [
          ...[...redemptions.redemptions.values()]
            .filter((r) => r.status === 'fulfilled' && r.photoUrl)
            .map((r) => ({
              kind: 'redemption' as const, id: r.id, photoUrl: r.photoUrl as string,
              title: r.itemName, note: r.fulfillNote ?? null,
              at: r.fulfilledAt ?? r.createdAt,
              by: r.fulfillBy,
              byName: byId.get(r.fulfillBy)?.displayName ?? '',
            })),
          ...[...tasks.tasks.values()]
            .filter((t) => t.submitPhotoUrl)
            .map((t) => ({
              kind: 'task' as const, id: t.id, photoUrl: t.submitPhotoUrl as string,
              title: t.title, note: t.submitNote ?? null,
              at: t.submittedAt ?? t.createdAt,
              by: t.assigneeId,
              byName: byId.get(t.assigneeId)?.displayName ?? '',
            })),
        ].sort((a, b) => b.at.getTime() - a.at.getTime()).slice(0, limit);
        return ok(res, list);
      }

      // ---------- 签到 ----------
      if (path === '/checkin' && method === 'POST') {
        const r = checkin.checkIn(me.id, new Date());
        return ok(res, { ...r, balance: store.userAccount(me.id).balance });
      }
      if (path === '/checkin/state' && method === 'GET') {
        return ok(res, { ...checkin.stateOf(me.id), today: dateKeyOf(new Date()) });
      }

      // ---------- 任务 ----------
      if (path === '/tasks' && method === 'GET') {
        const scope = url.searchParams.get('scope') ?? 'all';
        const all = [...tasks.tasks.values()];
        if (scope === 'done') {
          const done = all.filter((t) =>
            t.status === 'confirmed' && (t.assigneeId === me.id || t.publisherId === me.id));
          return ok(res, pageRows(done, pageParams(url)));
        }
        const list = scope === 'assigned'
          ? all.filter((t) => t.assigneeId === me.id)
          : scope === 'published'
            ? all.filter((t) => t.publisherId === me.id)
            : all.filter((t) => t.assigneeId === me.id || t.publisherId === me.id);
        return ok(res, list);
      }
      if (path === '/tasks' && method === 'POST') {
        const key = req.headers['idempotency-key'] as string | undefined;
        if (key) {
          const hit = idem.get(key);
          if (hit.hit) return ok(res, hit.result);
        }
        const body = await readBody(req);
        const t = tasks.publishCustom(me.id, partnerOf(me.id), String(body.title ?? ''), Number(body.reward ?? 0));
        if (key) idem.set(key, t);
        return ok(res, t);
      }
      const taskAction = /^\/tasks\/([^/]+)\/(accept|decline|submit|confirm|cancel)$/.exec(path);
      if (taskAction && method === 'POST') {
        const [, id, action] = taskAction;
        let t;
        if (action === 'accept') t = tasks.accept(id, me.id);
        else if (action === 'decline') t = tasks.decline(id, me.id);
        else if (action === 'submit') {
          const body = await readBody(req);
          t = tasks.submit(id, me.id, new Date(), {
            photoUrl: body.photoUrl ? String(body.photoUrl) : undefined,
            note: body.note ? String(body.note) : undefined,
          });
        }
        else if (action === 'confirm') t = tasks.confirm(id, me.id);
        else t = tasks.cancel(id, me.id);
        return ok(res, t);
      }
      if (path === '/tasks/pending-confirm' && method === 'GET') {
        const list = [...tasks.tasks.values()].filter(
          (t) => t.status === 'submitted' && t.assigneeId !== me.id,
        );
        return ok(res, list);
      }

      // ---------- 物品 ----------
      if (path === '/items' && method === 'GET') {
        return ok(res, [...itemsMap.values()].filter((i) => i.listed));
      }
      const itemOne = /^\/items\/([^/]+)$/.exec(path);
      if (itemOne && method === 'GET') {
        const it = itemsMap.get(itemOne[1]);
        if (!it) throw new AppError('ITEM_NOT_FOUND');
        return ok(res, it);
      }

      // ---------- 兑换 ----------
      if (path === '/redemptions' && method === 'POST') {
        const key = req.headers['idempotency-key'] as string | undefined;
        if (key) {
          const hit = idem.get(key);
          if (hit.hit) return ok(res, hit.result);
        }
        const body = await readBody(req);
        const r = redemptions.redeem(
          me.id,
          String(body.itemId ?? ''),
          Number(body.quantity ?? 1),
          partnerOf(me.id),
          body.note ? String(body.note) : undefined,
        );
        if (key) idem.set(key, r);
        return ok(res, r);
      }
      if (path === '/redemptions' && method === 'GET') {
        const scope = url.searchParams.get('scope') ?? 'mine';
        if (scope === 'inbox') return ok(res, redemptions.pendingFor(me.id));
        const list = scope === 'fulfilled'
          ? redemptions.fulfilledBy(me.id)
          : redemptions.mineFor(me.id);
        return ok(res, pageRows(list, pageParams(url)));
      }
      const rdGet = /^\/redemptions\/([^/]+)$/.exec(path);
      if (rdGet && method === 'GET') {
        const r = redemptions.get(rdGet[1]);
        if (r.redeemerId !== me.id && r.fulfillBy !== me.id) {
          throw new AppError('REDEMPTION_NOT_ALLOWED');
        }
        return ok(res, {
          ...r,
          lastNudgedAt: redemptions.lastNudgedAt(rdGet[1]),
          canNudge: redemptions.canNudge(rdGet[1], me.id),
        });
      }
      const rdAction = /^\/redemptions\/([^/]+)\/(fulfill|nudge)$/.exec(path);
      if (rdAction && method === 'POST') {
        const [, id, action] = rdAction;
        if (action === 'fulfill') {
          const body = await readBody(req);
          const r = redemptions.fulfill(id, me.id, String(body.photoUrl ?? ''), body.note ? String(body.note) : undefined);
          return ok(res, r);
        }
        return ok(res, redemptions.nudge(id, me.id));
      }

      // ---------- 对账 ----------
      if (path === '/reconcile' && method === 'GET') {
        return ok(res, ledger.reconcile());
      }

      throw new AppError('NOT_FOUND', 'no route for ' + method + ' ' + path);
    } catch (e: any) {
      const code = e?.code ?? 'INTERNAL';
      const status = CODE_TO_STATUS[code] ?? 500;
      return fail(res, status, code, e?.message ?? 'internal error', traceId);
    }
  });

  return { server, store, ledger, checkin, tasks, redemptions, itemsMap, tokens };
}
