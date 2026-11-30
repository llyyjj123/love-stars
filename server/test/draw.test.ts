import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  SYSTEM_TASKS,
  TYPE_TARGET,
  DRAW_WINDOW,
  DRAW_COOLDOWN_DAYS,
  DEEP_GAP_DAYS,
  TOG_PITY,
  type TaskType,
} from '../src/system-tasks';
import { pickSystemTask, templateIdOf, validateLibrary, type DrawCandidate, type DrawHistoryRow } from '../src/draw';

const DAY = 24 * 3600_000;

function allCandidates(): DrawCandidate[] {
  return SYSTEM_TASKS.map((t) => ({
    id: t.id + '-1',
    templateId: t.id,
    taskType: t.type,
    scene: t.scene,
    load: t.load,
  }));
}

// ---------- P0 任务库自检 ----------

test('任务库 72 条，id 连续且标签合法', () => {
  assert.equal(SYSTEM_TASKS.length, 72);
  assert.deepEqual(validateLibrary(), []);
});

test('星级落在 1..5，且总发行量符合预期', () => {
  for (const t of SYSTEM_TASKS) {
    assert.ok(t.reward >= 1 && t.reward <= 5, t.id + ' reward out of range');
  }
  const total = SYSTEM_TASKS.reduce((a, t) => a + t.reward, 0);
  // 均星 2.35 × 72 ≈ 169
  assert.equal(total, 169);
});

test('星级公式可复算：D + 2E 与 reward 一致', () => {
  const DUR = { S: 0, M: 2, L: 4 } as Record<string, number>;
  const MONEY: Record<number, number> = { 0: 0, 50: 2, 100: 4 };
  // 有产出门槛的任务（需要制作/剪辑/设计/下厨）
  const CRAFT = new Set([3, 5, 6, 7, 9, 10, 11, 14, 20, 23, 28, 29, 33, 37, 44, 49, 53, 61, 64, 70]);
  for (const t of SYSTEM_TASKS) {
    const n = Number(t.id.slice(4));
    const score = DUR[t.duration] + MONEY[t.budget] + (CRAFT.has(n) ? 1 : 0) + (t.load === 'deep' ? 2 : 0);
    const expected = Math.max(1, Math.min(5, 1 + Math.floor((score + 1) / 2)));
    assert.equal(t.reward, expected, `${t.id} ${t.title}: D=${score} 应为 ${expected} 星`);
  }
});

test('类型目标分布加起来等于 1', () => {
  const sum = Object.values(TYPE_TARGET).reduce((a, b) => a + b, 0);
  assert.ok(Math.abs(sum - 1) < 1e-9, 'target sum = ' + sum);
});

// ---------- P2 抽取算法 ----------

function runMany(times: number, opts: { scene?: 'R' | 'L' } = {}) {
  const candidates = allCandidates();
  const history: DrawHistoryRow[] = [];
  const picked: string[] = [];
  let now = new Date('2026-11-30T12:00:00Z');
  for (let i = 0; i < times; i++) {
    const c = pickSystemTask(candidates, history, { exclude: [], scene: opts.scene, now });
    if (!c) break;
    picked.push(c.taskType);
    history.unshift({
      templateId: c.templateId,
      taskType: c.taskType,
      load: c.load,
      createdAt: now,
    });
    now = new Date(now.getTime() + 3600_000);
  }
  return { picked, history };
}

test('500 次抽取后类型占比收敛到目标分布（±8pp）', () => {
  const { picked } = runMany(500);
  assert.equal(picked.length, 500);
  const count = new Map<string, number>();
  for (const t of picked) count.set(t, (count.get(t) ?? 0) + 1);
  for (const [type, target] of Object.entries(TYPE_TARGET)) {
    const actual = (count.get(type) ?? 0) / picked.length;
    assert.ok(
      Math.abs(actual - target) < 0.08,
      `${type} 实测 ${(actual * 100).toFixed(1)}% vs 目标 ${(target * 100).toFixed(0)}%`,
    );
  }
});

test('冷却期内不会重复抽到同一模板（池子够用时）', () => {
  const candidates = allCandidates();
  const history: DrawHistoryRow[] = [];
  const seen: string[] = [];
  let now = new Date('2026-11-30T12:00:00Z');
  // 抽 30 次，每次间隔 1 小时 —— 远小于 14 天冷却期，池子（72 条）远没耗尽。
  // 冷却期是**软约束**：分级过滤在池子快干时会主动放宽，见下一个测试。
  for (let i = 0; i < 30; i++) {
    const c = pickSystemTask(candidates, history, { exclude: [], now });
    assert.ok(c, '第 ' + i + ' 次抽不到');
    assert.ok(!seen.includes(c.templateId), '冷却期内重复抽到 ' + c.templateId);
    seen.push(c.templateId);
    history.unshift({ templateId: c.templateId, taskType: c.taskType, load: c.load, createdAt: now });
    now = new Date(now.getTime() + 3600_000);
  }
});

test('冷却期是软约束：池子耗尽时放宽，不会抽空报错', () => {
  const candidates = allCandidates();
  const history: DrawHistoryRow[] = [];
  let now = new Date('2026-11-30T12:00:00Z');
  // 连抽 200 次（远超 72 条），必须每次都有结果
  for (let i = 0; i < 200; i++) {
    const c = pickSystemTask(candidates, history, { exclude: [], now });
    assert.ok(c, '第 ' + i + ' 次池子耗尽，说明分级放宽失效');
    history.unshift({ templateId: c.templateId, taskType: c.taskType, load: c.load, createdAt: now });
    now = new Date(now.getTime() + 3600_000);
  }
});

test('深度任务之间至少隔 2 天', () => {
  const { history } = runMany(200);
  // history 是倒序，转正序检查相邻 deep
  const asc = [...history].reverse();
  let lastDeep = -Infinity;
  for (const h of asc) {
    if (h.load === 'deep') {
      const gap = (h.createdAt.getTime() - lastDeep) / DAY;
      if (lastDeep !== -Infinity) {
        assert.ok(gap >= DEEP_GAP_DAYS - 1e-6, '两条深度任务只隔了 ' + gap.toFixed(2) + ' 天');
      }
      lastDeep = h.createdAt.getTime();
    }
  }
});

test('连续 5 抽没有 TOG 时会保底给 TOG', () => {
  const candidates = allCandidates();
  // 造 5 条非 TOG 的历史
  const history: DrawHistoryRow[] = ['AFF', 'MEM', 'SVC', 'SELF', 'COMM'].map((t, i) => ({
    templateId: 'sys-0' + (i + 1),
    taskType: t,
    load: 'light',
    createdAt: new Date(Date.now() - i * 3600_000),
  }));
  const c = pickSystemTask(candidates, history, { exclude: [], now: new Date() });
  assert.ok(c);
  assert.equal(c.taskType, 'TOG', '保底失效，抽到了 ' + c.taskType);
});

test('线上场景不抽线下任务', () => {
  const { picked } = runMany(80, { scene: 'R' });
  const candidates = allCandidates();
  const offline = new Set(candidates.filter((c) => c.scene === 'L').map((c) => c.templateId));
  // runMany 只返回类型，这里重跑一次拿 id
  const history: DrawHistoryRow[] = [];
  let now = new Date('2026-11-30T12:00:00Z');
  for (let i = 0; i < 40; i++) {
    const c = pickSystemTask(candidates, history, { exclude: [], scene: 'R', now });
    assert.ok(c);
    // scene='R' 的任务和 scene='B' 的都可以，就是不能是 'L'
    assert.ok(!offline.has(c.templateId), '线上场景抽到了线下任务 ' + c.templateId);
    history.unshift({ templateId: c.templateId, taskType: c.taskType, load: c.load, createdAt: now });
    now = new Date(now.getTime() + 3600_000);
  }
  assert.ok(picked.length > 0);
});

test('exclude 生效：本轮看过的不再返回', () => {
  const candidates = allCandidates();
  const excluded = candidates.slice(0, 71).map((c) => c.id);
  const c = pickSystemTask(candidates, [], { exclude: excluded, now: new Date() });
  assert.ok(c);
  assert.ok(!excluded.includes(c.id));
});

test('池子全被 exclude 时洗牌重来，而不是返回 null', () => {
  const candidates = allCandidates();
  const excluded = candidates.map((c) => c.id);
  const c = pickSystemTask(candidates, [], { exclude: excluded, now: new Date() });
  assert.ok(c, '全部排除后应该洗牌重来');
});

test('templateIdOf 兼容初始行和回收克隆行', () => {
  assert.equal(templateIdOf('sys-07-1'), 'sys-07');
  assert.equal(templateIdOf('sys-07-2'), 'sys-07');
  assert.equal(templateIdOf('sys-07-r1a2b3c'), 'sys-07');
});
