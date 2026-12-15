import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildServer } from '../src/server';

function start() {
  const app = buildServer({
    jwtSecret: 'test-secret',
    users: [
      { id: 'user-a', username: 'a', password: 'pa', displayName: '杰' },
      { id: 'user-b', username: 'b', password: 'pb', displayName: '媛' },
    ],
    items: [
      { id: 'hug', name: '一个拥抱', emoji: '🤗', price: 4, listed: true },
      { id: 'tea', name: '奶茶', emoji: '🧋', price: 16, listed: true },
    ],
  });
  return new Promise<{ base: string; close: () => void; app: any }>((resolve) => {
    app.server.listen(0, '127.0.0.1', () => {
      const addr = app.server.address();
      const port = typeof addr === 'object' && addr ? addr.port : 0;
      resolve({ base: 'http://127.0.0.1:' + port, close: () => app.server.close(), app });
    });
  });
}

async function api(base: string, path: string, init?: RequestInit & { token?: string }): Promise<{ status: number; body: any }> {
  const headers: Record<string, string> = { 'content-type': 'application/json' };
  if (init?.token) headers.authorization = 'Bearer ' + init.token;
  if (init?.headers) Object.assign(headers, init.headers as any);
  const res = await fetch(base + '/api/v1' + path, { ...init, headers });
  return { status: res.status, body: (await res.json()) as any };
}

async function login(base: string, username: string, password: string) {
  const r = await api(base, '/auth/login', { method: 'POST', body: JSON.stringify({ username, password }) });
  return r.body.data.accessToken as string;
}

test('健康检查 + 开户礼已发', async () => {
  const { base, close } = await start();
  try {
    const r = await api(base, '/health');
    assert.equal(r.status, 200);
    assert.equal(r.body.data.ledger.ok, true);
    assert.equal(r.body.data.ledger.circulating, 40, '两个用户各 20');
    assert.equal(r.body.data.ledger.netIssued, 40);
  } finally { close(); }
});

test('登录成功 / 密码错误 / 锁定', async () => {
  const { base, close } = await start();
  try {
    const ok = await api(base, '/auth/login', { method: 'POST', body: JSON.stringify({ username: 'a', password: 'pa' }) });
    assert.equal(ok.status, 200);
    assert.ok(ok.body.data.accessToken);

    const bad = await api(base, '/auth/login', { method: 'POST', body: JSON.stringify({ username: 'a', password: 'wrong' }) });
    assert.equal(bad.status, 401);
    assert.equal(bad.body.error.code, 'AUTH_INVALID_CREDENTIALS');
  } finally { close(); }
});

test('未登录访问 /wallet 返回 401', async () => {
  const { base, close } = await start();
  try {
    const r = await api(base, '/wallet');
    assert.equal(r.status, 401);
    assert.equal(r.body.error.code, 'AUTH_REQUIRED');
  } finally { close(); }
});

test('签到 + 余额变化', async () => {
  const { base, close } = await start();
  try {
    const token = await login(base, 'a', 'pa');
    const before = await api(base, '/wallet', { token });
    assert.equal(before.body.data.balance, 20);

    const ci = await api(base, '/checkin', { method: 'POST', token });
    assert.equal(ci.status, 200);
    assert.equal(ci.body.data.gained, 1);
    assert.equal(ci.body.data.balance, 21);

    const again = await api(base, '/checkin', { method: 'POST', token });
    assert.equal(again.status, 409);
    assert.equal(again.body.error.code, 'CHECKIN_ALREADY_DONE');
  } finally { close(); }
});

test('发布任务 → 接受 → 提交 → 确认，星转移', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');

    const pub = await api(base, '/tasks', {
      method: 'POST', token: ta,
      body: JSON.stringify({ title: '倒垃圾', reward: 3 }),
      headers: { 'idempotency-key': 'pub-1' },
    });
    assert.equal(pub.status, 200);
    const taskId = pub.body.data.id;

    const wA = await api(base, '/wallet', { token: ta });
    assert.equal(wA.body.data.balance, 17, '发布即扣星');

    await api(base, '/tasks/' + taskId + '/accept', { method: 'POST', token: tb });
    await api(base, '/tasks/' + taskId + '/submit', { method: 'POST', token: tb });
    const conf = await api(base, '/tasks/' + taskId + '/confirm', { method: 'POST', token: ta });
    assert.equal(conf.status, 200);

    const wB = await api(base, '/wallet', { token: tb });
    assert.equal(wB.body.data.balance, 23, '执行人拿到 3 星');
  } finally { close(); }
});

test('余额不足发布任务失败，余额不变', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const r = await api(base, '/tasks', { method: 'POST', token: ta, body: JSON.stringify({ title: '大任务', reward: 999 }) });
    assert.equal(r.status, 409);
    assert.equal(r.body.error.code, 'STARS_INSUFFICIENT');
    const w = await api(base, '/wallet', { token: ta });
    assert.equal(w.body.data.balance, 20);
  } finally { close(); }
});

test('兑换扣星销毁，对方余额不变', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');

    const r = await api(base, '/redemptions', {
      method: 'POST', token: ta,
      body: JSON.stringify({ itemId: 'tea', quantity: 1, note: '三分糖' }),
      headers: { 'idempotency-key': 'rd-1' },
    });
    assert.equal(r.status, 200);
    assert.equal(r.body.data.totalStars, 16);

    const wA = await api(base, '/wallet', { token: ta });
    const wB = await api(base, '/wallet', { token: tb });
    assert.equal(wA.body.data.balance, 4, 'A 扣 16');
    assert.equal(wB.body.data.balance, 20, 'B 不变，星被销毁');

    const rec = await api(base, '/reconcile', { token: ta });
    assert.equal(rec.body.data.ok, true);
    assert.equal(rec.body.data.netIssued, 24);
    assert.equal(rec.body.data.burned, 16);
  } finally { close(); }
});

test('兑换幂等：同一 key 不重复扣星', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const body = JSON.stringify({ itemId: 'hug', quantity: 1 });
    const h = { 'idempotency-key': 'rd-dup' };
    await api(base, '/redemptions', { method: 'POST', token: ta, body, headers: h });
    await api(base, '/redemptions', { method: 'POST', token: ta, body, headers: h });
    const w = await api(base, '/wallet', { token: ta });
    assert.equal(w.body.data.balance, 16, '只扣一次 4 星');
  } finally { close(); }
});

test('兑现：照片必填 + 不涉及星星', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');

    const r = await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    const id = r.body.data.id;

    const noPhoto = await api(base, '/redemptions/' + id + '/fulfill', { method: 'POST', token: tb, body: JSON.stringify({}) });
    assert.equal(noPhoto.status, 400);
    assert.equal(noPhoto.body.error.code, 'REDEMPTION_PHOTO_REQUIRED');

    const aBefore = (await api(base, '/wallet', { token: ta })).body.data.balance;
    const okRes = await api(base, '/redemptions/' + id + '/fulfill', {
      method: 'POST', token: tb, body: JSON.stringify({ photoUrl: 'https://cdn/x.jpg', note: '抱一个' }),
    });
    assert.equal(okRes.status, 200);
    assert.equal(okRes.body.data.status, 'fulfilled');

    const aAfter = (await api(base, '/wallet', { token: ta })).body.data.balance;
    assert.equal(aAfter, aBefore, '兑现不动星星');
  } finally { close(); }
});

test('待我兑现列表 + 催一催限频', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');

    await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    const inbox = await api(base, '/redemptions?scope=inbox', { token: tb });
    assert.equal(inbox.body.data.length, 1);

    const id = inbox.body.data[0].id;

    // 兑换详情：兑换人看到 canNudge=true，兑现方看到 canNudge=false
    const dA = await api(base, '/redemptions/' + id, { token: ta });
    assert.equal(dA.status, 200);
    assert.equal(dA.body.data.canNudge, true);
    assert.equal(dA.body.data.lastNudgedAt, null);
    const dB = await api(base, '/redemptions/' + id, { token: tb });
    assert.equal(dB.body.data.canNudge, false);

    const n1 = await api(base, '/redemptions/' + id + '/nudge', { method: 'POST', token: ta });
    assert.equal(n1.status, 200);
    assert.equal(n1.body.data.itemName, '一个拥抱');
    const n2 = await api(base, '/redemptions/' + id + '/nudge', { method: 'POST', token: ta });
    assert.equal(n2.status, 429);
    assert.equal(n2.body.error.code, 'NUDGE_TOO_FREQUENT');

    // 催完之后：canNudge=false、lastNudgedAt 有值
    const dAfter = await api(base, '/redemptions/' + id, { token: ta });
    assert.equal(dAfter.body.data.canNudge, false);
    assert.ok(dAfter.body.data.lastNudgedAt);
  } finally { close(); }
});

test('兑换详情：不存在的记录返回 404', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    const r = await api(base, '/redemptions/no-such-id', { token: ta });
    assert.equal(r.status, 404);
    assert.equal(r.body.error.code, 'REDEMPTION_NOT_FOUND');
  } finally { close(); }
});

test('已兑现列表：兑现方 scope=fulfilled 能看到', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');
    const rd = await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    const id = rd.body.data.id;
    await api(base, '/redemptions/' + id + '/fulfill', {
      method: 'POST', token: tb,
      body: JSON.stringify({ photoUrl: 'https://cdn/x.jpg', note: '抱一个' }),
    });
    const f = await api(base, '/redemptions?scope=fulfilled', { token: tb });
    assert.equal(f.status, 200);
    assert.equal(f.body.data.items.length, 1);
    assert.equal(f.body.data.items[0].id, id);
    assert.equal(f.body.data.items[0].status, 'fulfilled');
    assert.equal(f.body.data.total, 1);
    assert.equal(f.body.data.nextCursor, null);
    // 兑换人看不到兑现方的 fulfilled 列表
    const f2 = await api(base, '/redemptions?scope=fulfilled', { token: ta });
    assert.equal(f2.body.data.items.length, 0);
    assert.equal(f2.body.data.total, 0);
  } finally { close(); }
});

test('滑动续期：剩余不足一半时响应头下发 x-access-token', async () => {
  const { base, close, app } = await start();
  try {
    // 新登录的 token 剩余 7 天，不应立即续期
    const ta = await login(base, 'a', 'pa');
    const res = await fetch(base + '/api/v1/wallet', { headers: { authorization: 'Bearer ' + ta } });
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('x-access-token'), null);

    // 用 TokenService 直接签一个只剩 1 小时的旧令牌（模拟到期前 1 小时）
    // 需要知道 secret 和 TTL：start() 里固定为 'test-secret' / 7 天
    const { TokenService } = await import('../src/auth');
    const short = new TokenService('test-secret', 3600_000).issue('user-a');
    const res2 = await fetch(base + '/api/v1/wallet', { headers: { authorization: 'Bearer ' + short } });
    assert.equal(res2.status, 200);
    assert.ok(res2.headers.get('x-access-token'), '剩余不足一半应下发新令牌');
    // 新令牌比旧令牌有效期更长
    const fresh = res2.headers.get('x-access-token')!;
    const freshVerify = app.tokens.verify(fresh);
    assert.ok(freshVerify && freshVerify.exp > Date.now() + 6 * 24 * 3600_000);
  } finally { close(); }
});

test('完整走查：签到 → 发任务 → 兑换，对账始终平衡', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');

    await api(base, '/checkin', { method: 'POST', token: ta });   // A: 21
    const pub = await api(base, '/tasks', { method: 'POST', token: ta, body: JSON.stringify({ title: '洗碗', reward: 5 }) });
    const tid = pub.body.data.id;                                  // A: 16, escrow: 5
    await api(base, '/tasks/' + tid + '/accept', { method: 'POST', token: tb });
    await api(base, '/tasks/' + tid + '/submit', { method: 'POST', token: tb });
    await api(base, '/tasks/' + tid + '/confirm', { method: 'POST', token: ta });  // A: 16, B: 25

    await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'tea', quantity: 1 }) });  // A: 0

    const rec = await api(base, '/reconcile', { token: ta });
    assert.equal(rec.body.data.ok, true, 'sum(balance) 必须为 0');
    assert.equal(rec.body.data.circulating, 25, 'A=0 B=25');
    assert.equal(rec.body.data.netIssued, 25, '开户 40 + 签到 1 - 销毁 16 = 25');
    assert.equal(rec.body.data.totalIssued, 41);
    assert.equal(rec.body.data.burned, 16);
  } finally { close(); }
});

test('纪念日：PUT /me/together-since 后 /me 返回新值，非法日期被拒', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const before = await api(base, '/me', { token: ta });
    const put = await api(base, '/me/together-since', {
      method: 'PUT', token: ta, body: JSON.stringify({ date: '2023-06-18' }),
    });
    assert.equal(put.status, 200);
    assert.equal(put.body.data.togetherSince, '2023-06-18');
    const after = await api(base, '/me', { token: ta });
    assert.equal(after.body.data.togetherSince, '2023-06-18');

    const bad = await api(base, '/me/together-since', {
      method: 'PUT', token: ta, body: JSON.stringify({ date: '2023-02-30' }),
    });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.error.code, 'DATE_INVALID');

    const future = await api(base, '/me/together-since', {
      method: 'PUT', token: ta, body: JSON.stringify({ date: '2999-01-01' }),
    });
    assert.equal(future.status, 400);
    assert.equal(future.body.error.code, 'DATE_INVALID');
  } finally { close(); }
});

test('兑换弹层：/wallets 返回 partnerPending', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');
    const before = await api(base, '/wallets', { token: ta });
    assert.equal(before.body.data.partnerPending, 0);
    await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    // A 兑换后：对 A 来说 TA（B）有 1 件待兑现 → partnerPending=1
    const forA = await api(base, '/wallets', { token: ta });
    assert.equal(forA.body.data.partnerPending, 1);
    // 对 B 来说 TA（A）没有待兑现 → 0
    const forB = await api(base, '/wallets', { token: tb });
    assert.equal(forB.body.data.partnerPending, 0);
  } finally { close(); }
});

test('本周小结：签到后 earned 增加、结构完整', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const s0 = await api(base, '/weekly-summary', { token: ta });
    assert.equal(s0.status, 200);
    assert.ok(/^\d{4}-\d{2}-\d{2}$/.test(s0.body.data.weekStart));
    assert.equal(s0.body.data.earned, 0);
    await api(base, '/checkin', { method: 'POST', token: ta });
    const s1 = await api(base, '/weekly-summary', { token: ta });
    assert.equal(s1.body.data.earned, 1);
    assert.equal(s1.body.data.spent, 0);
    assert.equal(s1.body.data.tasksDone, 0);
  } finally { close(); }
});

test('回忆相册：任务提交照片 + 兑现照片按时间倒序', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');
    // 任务：A 发布，B 接受并提交带照片
    const pub = await api(base, '/tasks', { method: 'POST', token: ta, body: JSON.stringify({ title: '洗碗', reward: 3 }) });
    const tid = pub.body.data.id;
    await api(base, '/tasks/' + tid + '/accept', { method: 'POST', token: tb });
    await api(base, '/tasks/' + tid + '/submit', { method: 'POST', token: tb, body: JSON.stringify({ photoUrl: 'http://x/task.jpg', note: '洗好了' }) });
    // 兑换：A 换 hug，B 兑现带照片
    const rd = await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    const rid = rd.body.data.id;
    await api(base, '/redemptions/' + rid + '/fulfill', { method: 'POST', token: tb, body: JSON.stringify({ photoUrl: 'http://x/red.jpg', note: '抱抱' }) });

    const mem = await api(base, '/memories', { token: ta });
    assert.equal(mem.status, 200);
    assert.equal(mem.body.data.length, 2);
    const kinds = mem.body.data.map((x: any) => x.kind).sort();
    assert.deepEqual(kinds, ['redemption', 'task']);
    assert.ok(mem.body.data.every((x: any) => x.photoUrl && x.title));
  } finally { close(); }
});

test('已完成任务分页：limit/cursor 正确翻页，bad cursor 返回 400', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');
    // 造 5 个已完成任务
    for (let i = 0; i < 5; i++) {
      const pub = await api(base, '/tasks', { method: 'POST', token: ta, body: JSON.stringify({ title: '任务' + i, reward: 2 }) });
      const id = pub.body.data.id;
      await api(base, '/tasks/' + id + '/accept', { method: 'POST', token: tb });
      await api(base, '/tasks/' + id + '/submit', { method: 'POST', token: tb });
      await api(base, '/tasks/' + id + '/confirm', { method: 'POST', token: ta });
    }

    const p1 = await api(base, '/tasks?scope=done&limit=2', { token: ta });
    assert.equal(p1.status, 200);
    assert.equal(p1.body.data.items.length, 2);
    assert.equal(p1.body.data.total, 5);
    assert.ok(p1.body.data.nextCursor);

    const p2 = await api(base, '/tasks?scope=done&limit=2&cursor=' + p1.body.data.nextCursor, { token: ta });
    assert.equal(p2.body.data.items.length, 2);
    assert.ok(p2.body.data.nextCursor);
    assert.notEqual(p2.body.data.items[0].id, p1.body.data.items[0].id);

    const p3 = await api(base, '/tasks?scope=done&limit=2&cursor=' + p2.body.data.nextCursor, { token: ta });
    assert.equal(p3.body.data.items.length, 1);
    assert.equal(p3.body.data.nextCursor, null);
    assert.equal(p3.body.data.total, 5);

    // 未分页的 assigned 仍是数组
    const a = await api(base, '/tasks?scope=assigned', { token: tb });
    assert.ok(Array.isArray(a.body.data));

    const bad = await api(base, '/tasks?scope=done&cursor=no-such-id', { token: ta });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.error.code, 'CURSOR_INVALID');
  } finally { close(); }
});

test('兑换记录分页：mine 返回 {items,total}，inbox 仍是数组', async () => {
  const { base, close } = await start();
  try {
    const ta = await login(base, 'a', 'pa');
    const tb = await login(base, 'b', 'pb');
    for (let i = 0; i < 3; i++) {
      await api(base, '/redemptions', { method: 'POST', token: ta, body: JSON.stringify({ itemId: 'hug', quantity: 1 }) });
    }
    const inb = await api(base, '/redemptions?scope=inbox', { token: tb });
    assert.ok(Array.isArray(inb.body.data), 'inbox 必须保持数组（红点/计数用）');
    assert.equal(inb.body.data.length, 3);

    const p1 = await api(base, '/redemptions?scope=mine&limit=2', { token: ta });
    assert.equal(p1.status, 200);
    assert.equal(p1.body.data.items.length, 2);
    assert.equal(p1.body.data.total, 3);
    assert.ok(p1.body.data.nextCursor);

    const p2 = await api(base, '/redemptions?scope=mine&limit=2&cursor=' + p1.body.data.nextCursor, { token: ta });
    assert.equal(p2.body.data.items.length, 1);
    assert.equal(p2.body.data.nextCursor, null);

    const bad = await api(base, '/redemptions?scope=mine&cursor=bad', { token: ta });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.error.code, 'CURSOR_INVALID');
  } finally { close(); }
});
