import {
  SYSTEM_TASKS,
  TYPE_TARGET,
  DRAW_WINDOW,
  DRAW_COOLDOWN_DAYS,
  DEEP_GAP_DAYS,
  SELF_WINDOW,
  SELF_MAX,
  TOG_PITY,
  type TaskType,
  type TaskScene,
} from './system-tasks';

/**
 * 抽卡决策内核（纯函数，不碰数据库）
 *
 * 拆出来的原因：公平性要能被**测试证明**，而不是靠肉眼观察。
 * server/test/draw.test.ts 直接喂假数据跑 500 次，断言类型占比收敛。
 *
 * 规则（见 docs/01-规格/随机任务库-72条落地方案.md 第 2 章）：
 *   R1 不重复    同一轮 exclude 累加
 *   R2 冷却期    同一模板 N 天内不再抽到
 *   R3 类型配额  滑动窗口内按目标分布补欠配额
 *   R4 深度间隔  两条 deep 之间至少隔 N 天
 *   R5 自我限频  SELF 在最近 N 抽里最多出现 M 次
 *   R6 场景门控  线上时屏蔽线下任务
 *   R7 保底      连续 N 抽没有 TOG 时强制加权
 */

export { DRAW_WINDOW };

export interface DrawCandidate {
  id: string;          // 任务行 id，形如 sys-07-1
  templateId: string;  // 模板 id，形如 sys-07（跨轮次统计用）
  taskType: TaskType;
  scene: TaskScene;
  load: 'light' | 'deep';
}

export interface DrawHistoryRow {
  templateId: string;
  taskType: string;
  load: string;
  createdAt: Date;
}

export interface DrawOptions {
  /** 本轮已经看过的任务行 id */
  exclude?: string[];
  /** 当前场景：'R' 只看线上 / 'L' 只看线下 / 省略 = 不过滤 */
  scene?: 'R' | 'L';
  now?: Date;
}

const DAY = 24 * 3600_000;

function pickWeighted<T>(items: T[], weight: (t: T) => number): T | null {
  if (items.length === 0) return null;
  const ws = items.map((it) => Math.max(0, weight(it)));
  const total = ws.reduce((a, b) => a + b, 0);
  if (total <= 0) return items[Math.floor(Math.random() * items.length)];
  let r = Math.random() * total;
  for (let i = 0; i < items.length; i++) {
    r -= ws[i];
    if (r <= 0) return items[i];
  }
  return items[items.length - 1];
}

/**
 * 从候选池里挑一条。返回 null 表示真的没有可抽的。
 *
 * 过滤是**分级放宽**的：先按全部规则过滤，空了就逐级放弃，
 * 保证池子快干的时候仍然能抽出东西，而不是直接报「抽不到」。
 */
export function pickSystemTask(
  candidates: DrawCandidate[],
  history: DrawHistoryRow[],
  opts: DrawOptions = {},
): DrawCandidate | null {
  if (candidates.length === 0) return null;
  const now = opts.now ?? new Date();
  const exclude = new Set(opts.exclude ?? []);
  // history 约定为 createdAt 倒序（最新在前）
  const window = history.slice(0, DRAW_WINDOW);
  const recentWindow = history.slice(0, SELF_WINDOW);
  const pityWindow = history.slice(0, TOG_PITY);

  const lastDeep = history.find((h) => h.load === 'deep');
  const deepBlocked = !!lastDeep && now.getTime() - lastDeep.createdAt.getTime() < DEEP_GAP_DAYS * DAY;
  const selfBlocked = recentWindow.filter((h) => h.taskType === 'SELF').length >= SELF_MAX;
  const noTogRecently = pityWindow.length >= TOG_PITY && !pityWindow.some((h) => h.taskType === 'TOG');

  const cooldownFrom = now.getTime() - DRAW_COOLDOWN_DAYS * DAY;
  const drawnRecently = new Set(
    history.filter((h) => h.createdAt.getTime() >= cooldownFrom).map((h) => h.templateId),
  );

  // 分级过滤：越靠前越严格，空了就往后退一级
  const stages: ((c: DrawCandidate) => boolean)[] = [
    // 0 全部规则
    (c) =>
      !exclude.has(c.id) &&
      !drawnRecently.has(c.templateId) &&
      !(deepBlocked && c.load === 'deep') &&
      !(selfBlocked && c.taskType === 'SELF') &&
      !(opts.scene === 'R' && c.scene === 'L') &&
      !(opts.scene === 'L' && c.scene === 'R') &&
      !(noTogRecently && c.taskType !== 'TOG'),
    // 1 放弃冷却期
    (c) =>
      !exclude.has(c.id) &&
      !(deepBlocked && c.load === 'deep') &&
      !(selfBlocked && c.taskType === 'SELF') &&
      !(opts.scene === 'R' && c.scene === 'L') &&
      !(opts.scene === 'L' && c.scene === 'R'),
    // 2 放弃场景门控
    (c) => !exclude.has(c.id) && !(deepBlocked && c.load === 'deep') && !(selfBlocked && c.taskType === 'SELF'),
    // 3 只排除本轮看过的
    (c) => !exclude.has(c.id),
    // 4 连本轮看过的也允许（洗牌重来）
    () => true,
  ];

  let pool: DrawCandidate[] = [];
  for (const pass of stages) {
    pool = candidates.filter(pass);
    if (pool.length > 0) break;
  }
  if (pool.length === 0) return null;

  // R7 保底：连抽多条没有 TOG，且池子里有 TOG，就优先给 TOG
  if (noTogRecently) {
    const tog = pool.filter((c) => c.taskType === 'TOG');
    if (tog.length > 0) pool = tog;
  }

  // R3 类型配额：按「目标占比 × 应有条数 − 已出现条数」算欠配额
  const n = window.length;
  const countByType = new Map<string, number>();
  for (const h of window) countByType.set(h.taskType, (countByType.get(h.taskType) ?? 0) + 1);

  const byType = new Map<TaskType, DrawCandidate[]>();
  for (const c of pool) {
    const arr = byType.get(c.taskType) ?? [];
    arr.push(c);
    byType.set(c.taskType, arr);
  }

  const types = [...byType.keys()];
  const deficit = (t: TaskType) => {
    const target = TYPE_TARGET[t] ?? 0;
    const have = countByType.get(t) ?? 0;
    // 抽完之后窗口长度变 n+1，目标条数按 n+1 算
    return Math.max(0, target * (n + 1) - have);
  };

  const chosenType = pickWeighted(types, deficit);
  if (!chosenType) return null;

  // 组内按新鲜度加权：抽到过的次数越多，权重越低
  const templateCount = new Map<string, number>();
  for (const h of history) templateCount.set(h.templateId, (templateCount.get(h.templateId) ?? 0) + 1);

  return pickWeighted(byType.get(chosenType) ?? [], (c) => 1 / (1 + (templateCount.get(c.templateId) ?? 0)));
}

/**
 * 从任务行 id 还原模板 id。
 *
 *   sys-07-1          → sys-07    （初始模板行）
 *   sys-07-r1a2b3c    → sys-07    （确认回池后克隆出的新模板行）
 *
 * 回收策略见 prisma-service.recycleSystemTask：确认后的行保留为历史，
 * 另外克隆一条 pending 行回到池子，所以 id 会有第二种形态。
 */
export function templateIdOf(taskId: string): string {
  const m = /^(sys-\d{2})/.exec(taskId);
  if (m) return m[1];
  return taskId.replace(/-\d+$/, '');
}

/** 目标分布快照，给测试和文档用 */
export function typeTargets(): Record<TaskType, number> {
  return { ...TYPE_TARGET };
}

/** 任务库自检：id 连续、标签合法 */
export function validateLibrary(): string[] {
  const problems: string[] = [];
  const seen = new Set<string>();
  for (const t of SYSTEM_TASKS) {
    if (seen.has(t.id)) problems.push('duplicate id: ' + t.id);
    seen.add(t.id);
    if (!/^sys-\d{2}$/.test(t.id)) problems.push('bad id format: ' + t.id);
    if (!['AFF', 'TOG', 'SVC', 'MEM', 'SELF', 'COMM'].includes(t.type)) problems.push('bad type: ' + t.id);
    if (!['S', 'M', 'L'].includes(t.duration)) problems.push('bad duration: ' + t.id);
    if (!['R', 'L', 'B'].includes(t.scene)) problems.push('bad scene: ' + t.id);
    if (!['light', 'deep'].includes(t.load)) problems.push('bad load: ' + t.id);
    if (!(t.reward >= 1 && t.reward <= 5)) problems.push('bad reward: ' + t.id);
  }
  for (let i = 1; i <= SYSTEM_TASKS.length; i++) {
    const id = 'sys-' + String(i).padStart(2, '0');
    if (!seen.has(id)) problems.push('missing id: ' + id);
  }
  return problems;
}
