
const { spawn } = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');

/**
 * 读取 server/.env 里的键值。
 * 仓库是公开的，账号密码只存在本地 .env，不进源码。
 */
function loadServerEnv() {
  const out = {};
  try {
    for (const line of fs.readFileSync(path.join(__dirname, '..', 'server', '.env'), 'utf8').split(/\r?\n/)) {
      const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)$/);
      if (m) out[m[1]] = m[2].trim().replace(/^["']|["']$/g, '');
    }
  } catch { /* 无 .env 时用默认值 */ }
  return out;
}

const SERVER_ENV = loadServerEnv();
const USER_A = {
  username: SERVER_ENV.USER_A_USERNAME ?? 'a',
  password: SERVER_ENV.USER_A_PASSWORD ?? 'a123456',
};
const USER_B = {
  username: SERVER_ENV.USER_B_USERNAME ?? 'b',
  password: SERVER_ENV.USER_B_PASSWORD ?? 'b123456',
};

const BASE = process.env.API_BASE ?? 'http://127.0.0.1:3000/api/v1';
const WS = (process.env.WS_BASE ?? 'ws://127.0.0.1:3000') + '/ws?token=';
const serverDir = path.join(__dirname, '..', 'server');

/** 已经有一个健康的服务在跑吗（server\\start.cmd 或 smoke.js --spawn 起的） */
async function serverAlive() {
  try {
    const res = await fetch(BASE + '/health', { signal: AbortSignal.timeout(1500) });
    return res.ok;
  } catch {
    return false;
  }
}

function startServer() {
  // 直接用 node 起，不经 cmd —— 某些 shell 环境（MSYS/Git Bash）里
  // 子进程的 PATH 不含 cmd，spawn('cmd') 会直接 ENOENT。
  return spawn(process.execPath, ['dist/src/main.js'], {
    cwd: serverDir,
    stdio: ['ignore', 'pipe', 'pipe'],
    env: {
      ...process.env,
      DATABASE_URL: process.env.DATABASE_URL ?? 'postgresql://postgres@127.0.0.1:5433/love_stars?schema=public',
      PORT: '3000',
    },
  });
}

async function waitReady() {
  for (let i = 0; i < 40; i++) {
    await new Promise((r) => setTimeout(r, 400));
    try { const res = await fetch(BASE + '/health'); if (res.ok) return true; } catch {}
  }
  return false;
}

async function login(u, p) {
  const r = await fetch(BASE + '/auth/login', {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ username: u, password: p }),
  }).then((x) => x.json());
  return r.data.accessToken;
}

/** 上传一张 1x1 PNG，返回服务端给的 URL（兑现照片必须走 /media 上传） */
async function uploadTinyPng(token) {
  const png = Buffer.from(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    'base64',
  );
  const boundary = '----wsv' + Date.now();
  const body = Buffer.concat([
    Buffer.from(
      '--' + boundary + '\r\n' +
      'Content-Disposition: form-data; name="photo"; filename="t.png"\r\n' +
      'Content-Type: image/png\r\n\r\n',
    ),
    png,
    Buffer.from('\r\n--' + boundary + '--\r\n'),
  ]);
  const res = await fetch(BASE + '/media', {
    method: 'POST',
    headers: { authorization: 'Bearer ' + token, 'content-type': 'multipart/form-data; boundary=' + boundary },
    body,
  });
  const j = await res.json();
  if (!j.ok) throw new Error('upload failed: ' + JSON.stringify(j));
  return j.data.url;
}

function connectWs(token) {
  return new Promise((resolve, reject) => {
    const box = [];
    const ws = new WebSocket(WS + encodeURIComponent(token));
    ws.addEventListener('message', (e) => box.push(JSON.parse(e.data)));
    ws.addEventListener('open', () => resolve({ ws, box }));
    ws.addEventListener('error', () => reject(new Error('ws error')));
  });
}

async function waitFor(box, pred, ms = 6000) {
  const t0 = Date.now();
  while (Date.now() - t0 < ms) {
    const hit = box.find(pred);
    if (hit) return hit;
    await new Promise((r) => setTimeout(r, 50));
  }
  return null;
}

(async () => {
  // 已有服务在跑就直接复用，避免端口冲突；没有才自己起一个，跑完再关掉。
  let proc = null;
  let stderr = '';
  if (await serverAlive()) {
    console.log('0. reusing server already running on port 3000');
  } else {
    proc = startServer();
    proc.stderr.on('data', (d) => { stderr += d.toString(); });
    proc.stdout.on('data', () => {});
    if (!(await waitReady())) {
      console.log('server failed to start');
      console.log(stderr.slice(0, 800));
      try { proc.kill(); } catch {}
      process.exit(1);
    }
    console.log('0. server up (spawned)');
  }

  try {

    const ta = await login(USER_A.username, USER_A.password);
    const tb = await login(USER_B.username, USER_B.password);
    console.log('1. both logged in');

    const a = await connectWs(ta);
    const b = await connectWs(tb);
    await waitFor(a.box, (m) => m.type === 'hello');
    await waitFor(b.box, (m) => m.type === 'hello');
    console.log('2. both WS connected (hello received)');

    a.box.length = 0; b.box.length = 0;

    const rd = await fetch(BASE + '/redemptions', {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: 'Bearer ' + ta, 'idempotency-key': 'ws-' + Date.now() },
      body: JSON.stringify({ itemId: 'hug', quantity: 1, note: 'ws test' }),
    }).then((x) => x.json());

    if (!rd.ok) { console.log('   redeem failed:', JSON.stringify(rd.error)); process.exit(1); }
    console.log('3. A redeemed:', rd.data.itemName, rd.data.totalStars, 'stars');

    const bGot = await waitFor(b.box, (m) => m.event === 'redemption.created');
    console.log('4. B received redemption.created:', bGot ? 'YES' : 'NO');
    if (!bGot) process.exitCode = 1;
    if (bGot) console.log('   payload:', JSON.stringify(bGot.payload));

    await new Promise((r) => setTimeout(r, 600));
    const aGot = a.box.find((m) => m.event === 'redemption.created');
    console.log('5. A must NOT receive it:', aGot ? 'WRONG' : 'CORRECT');
    if (aGot) process.exitCode = 1;

    a.box.length = 0; b.box.length = 0;
    // 兑现照片必须是本服务上传的媒体（ownPhotoUrl 白名单），
    // 所以先真传一张 1x1 PNG，再拿返回的 URL 去兑现。
    const photoUrl = await uploadTinyPng(tb);
    const fulfilRes = await fetch(BASE + '/redemptions/' + rd.data.id + '/fulfill', {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: 'Bearer ' + tb },
      body: JSON.stringify({ photoUrl, note: 'done' }),
    });
    if (!fulfilRes.ok) {
      console.log('6. fulfil rejected:', fulfilRes.status, await fulfilRes.text());
      process.exitCode = 1;
    }
    const aFulfilled = await waitFor(a.box, (m) => m.event === 'redemption.fulfilled');
    console.log('6. A received redemption.fulfilled:', aFulfilled ? 'YES' : 'NO');
    if (!aFulfilled) process.exitCode = 1;

    a.box.length = 0; b.box.length = 0;
    const rd2 = await fetch(BASE + '/redemptions', {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: 'Bearer ' + ta, 'idempotency-key': 'ws2-' + Date.now() },
      body: JSON.stringify({ itemId: 'hug', quantity: 1 }),
    }).then((x) => x.json());

    if (!rd2.ok) {
      // 这个脚本会真的花星（两次兑换 4+4），余额不足时给一句能直接照做的提示，
      // 而不是抛一个看不懂的 TypeError。
      console.log('7. skipped: second redemption failed -', rd2.error?.code ?? JSON.stringify(rd2));
      console.log('   A 余额不够了。先还原出厂状态再跑：cd server && node dist/src/reset.js');
      process.exitCode = 1;
    } else {
      await waitFor(b.box, (m) => m.event === 'redemption.created');
      b.box.length = 0;

      await fetch(BASE + '/redemptions/' + rd2.data.id + '/nudge', {
        method: 'POST', headers: { authorization: 'Bearer ' + ta },
      });
      const bNudge = await waitFor(b.box, (m) => m.event === 'redemption.nudged');
      console.log('7. B received redemption.nudged:', bNudge ? 'YES' : 'NO');
      if (!bNudge) process.exitCode = 1;
    }

    a.ws.close(); b.ws.close();
    console.log('');
    console.log(process.exitCode ? '=== 有失败项，见上面的 NO / WRONG ===' : '=== WebSocket 全链路验证通过 ===');
  } finally {
    if (proc) { try { proc.kill(); } catch {} }
    setTimeout(() => process.exit(0), 300);
  }
})();