import 'dotenv/config';
import { prisma } from './prisma';
import { PrismaService } from './prisma-service';
import { hashPassword } from './auth';
import { SYSTEM_TASKS } from './system-tasks';
import { ITEMS, itemRows } from './items';

/**
 * 清空所有业务数据，只保留「开户礼」。
 *
 * 用途：手工测试/演示跑完一轮后，把两个人的星星都还原到 20，
 * 并且不留下任何任务、兑换、送礼记录。
 *
 * 用法：node dist/src/reset.js            （默认 20/20）
 *       node dist/src/reset.js --keep-items（保留物品表）
 */
const USERS = [
  { id: 'user-a', slot: 1, displayName: '杰', username: process.env.USER_A_USERNAME ?? 'a', password: process.env.USER_A_PASSWORD ?? 'change-me-a' },
  { id: 'user-b', slot: 2, displayName: '媛', username: process.env.USER_B_USERNAME ?? 'b', password: process.env.USER_B_PASSWORD ?? 'change-me-b' },
];

async function main() {
  const svc = new PrismaService(prisma);

  // 顺序很重要：先删有外键指向别人的，再删被指向的。
  await prisma.gift.deleteMany();
  await prisma.nudge.deleteMany();
  await prisma.redemption.deleteMany();
  await prisma.auditLog.deleteMany();
  await prisma.outbox.deleteMany();
  await prisma.ledgerEntry.deleteMany();
  await prisma.ledgerOp.deleteMany();
  // 抽卡历史是业务数据，必须一起清：
  // 不清的话重置后冷却期还挂着，刚做完的任务 14 天内抽不到。
  await prisma.taskDraw.deleteMany();
  // 系统任务是「模板池」，不是业务数据：全部删掉后按原表重新灌一遍，
  // 保证每次重置后 72 条模板都在、都是 pending。
  await prisma.task.deleteMany();
  for (const u of USERS) {
    for (const t of SYSTEM_TASKS) {
      await prisma.task.create({
        data: {
          id: t.id + '-' + u.slot,
          origin: 'system',
          assigneeId: u.id,
          title: t.title,
          description: t.description,
          reward: t.reward,
          status: 'pending',
          taskType: t.type,
          duration: t.duration,
          scene: t.scene,
          budget: t.budget,
          load: t.load,
        },
      });
    }
  }
  await prisma.checkIn.deleteMany();
  await prisma.checkinStreak.deleteMany();
  await prisma.account.deleteMany();

  // bootstrap 会重建账户并重新发开户礼（bizId 幂等，删干净后会重新发）
  await svc.bootstrap(USERS.map((u) => ({
    id: u.id, slot: u.slot, username: u.username,
    passwordHash: hashPassword(u.password), displayName: u.displayName,
  })));

  // 物品表也可能被测试清空过，这里补回来。
  // 清单来自 src/items.ts，和 main.ts 启动时用的是同一份，不会各自漂移。
  for (const row of itemRows()) {
    await prisma.item.upsert({
      where: { id: row.id },
      create: row,
      update: { ...row, status: 'listed' },
    });
  }
  // 不在清单里的旧物品下架，保留历史兑换记录的快照
  const keep = ITEMS.map((i) => i.id);
  await prisma.item.updateMany({
    where: { id: { notIn: keep }, status: 'listed' },
    data: { status: 'delisted' },
  });

  const a = await svc.balanceOf('user-a');
  const b = await svc.balanceOf('user-b');
  const rec = await svc.reconcile();
  console.log('reset done');
  console.log('  A balance:', a);
  console.log('  B balance:', b);
  console.log('  reconcile:', JSON.stringify(rec));
  if (!rec.ok) {
    console.error('!! ledger invariant broken');
    process.exitCode = 1;
  }
  await prisma.$disconnect();
}

main().catch(async (e) => {
  console.error(e);
  await prisma.$disconnect();
  process.exit(1);
});