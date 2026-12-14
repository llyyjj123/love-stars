import 'dotenv/config';
import { prisma } from './prisma';
import { PrismaService } from './prisma-service';
import { hashPassword } from './auth';
import { itemRows } from './items';

/**
 * 首次初始化（幂等）。
 *
 * 做三件事：
 *   1. 建两个用户 + 三个账户，发开户礼（每人 20 星）
 *   2. 把物品清单写进 Item 表（清单来自 src/items.ts）
 *   3. 不造任何演示业务数据 —— 想要演示数据用 scripts/smoke.js，
 *      想要回到出厂状态用 reset.js
 *
 * 账号密码不再写进源码（仓库是公开的），从 server/.env 读取。
 */
const USERS = [
  {
    id: 'user-a', slot: 1, displayName: '杰',
    username: process.env.USER_A_USERNAME ?? 'a',
    password: process.env.USER_A_PASSWORD ?? 'change-me-a',
  },
  {
    id: 'user-b', slot: 2, displayName: '媛',
    username: process.env.USER_B_USERNAME ?? 'b',
    password: process.env.USER_B_PASSWORD ?? 'change-me-b',
  },
];

async function main() {
  const svc = new PrismaService(prisma);

  await svc.bootstrap(USERS.map((u) => ({
    id: u.id, slot: u.slot, username: u.username,
    passwordHash: hashPassword(u.password), displayName: u.displayName,
  })));

  for (const row of itemRows()) {
    await prisma.item.upsert({
      where: { id: row.id },
      create: row,
      update: { ...row, status: 'listed' },
    });
  }

  const rec = await svc.reconcile();
  console.log('seed done');
  console.log('  A balance:', await svc.balanceOf('user-a'));
  console.log('  B balance:', await svc.balanceOf('user-b'));
  console.log('  reconcile:', JSON.stringify(rec));
  await prisma.$disconnect();
}

main().catch(async (e) => {
  console.error(e);
  await prisma.$disconnect();
  process.exit(1);
});
