import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { ITEMS, itemRows } from '../src/items';

test('物品清单：19 个，id / asset 唯一，sortKey 连续', () => {
  assert.equal(ITEMS.length, 19);
  assert.equal(new Set(ITEMS.map((i) => i.id)).size, ITEMS.length, 'id 不能重复');
  assert.equal(new Set(ITEMS.map((i) => i.asset)).size, ITEMS.length, 'asset 不能重复');
  const sorted = [...ITEMS].sort((a, b) => a.sortKey - b.sortKey);
  assert.deepEqual(sorted.map((i) => i.sortKey), Array.from({ length: ITEMS.length }, (_, i) => i + 1));
});

test('物品按 sortKey 升序时价格不下降', () => {
  const sorted = [...ITEMS].sort((a, b) => a.sortKey - b.sortKey);
  for (let i = 1; i < sorted.length; i++) {
    assert.ok(sorted[i].priceStars >= sorted[i - 1].priceStars, sorted[i].id + ' 价格低于前一项');
  }
});

test('物品插画全部存在于 app/assets/items，且没有多余文件', () => {
  const dir = path.resolve(__dirname, '..', '..', '..', 'app', 'assets', 'items');
  assert.ok(fs.existsSync(dir), '未找到客户端物品插画目录: ' + dir);
  const files = new Set(fs.readdirSync(dir));
  for (const it of ITEMS) {
    assert.ok(files.has(it.asset), '缺少插画 ' + it.asset + '（物品 ' + it.id + '）');
  }
  const referenced = new Set(ITEMS.map((i) => i.asset));
  for (const f of files) {
    assert.ok(referenced.has(f), '插画未被任何物品引用: ' + f);
  }
});

test('itemRows 把 asset 写进 coverUrl，并全部设为在架', () => {
  const rows = itemRows();
  assert.equal(rows.length, ITEMS.length);
  for (const [i, row] of rows.entries()) {
    assert.equal(row.coverUrl, ITEMS[i].asset);
    assert.equal(row.status, 'listed');
    assert.equal('asset' in row, false);
  }
});
