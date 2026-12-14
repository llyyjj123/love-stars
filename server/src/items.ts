/**
 * 物品清单 —— 唯一的定义来源。
 *
 * main.ts（启动时 upsert）、reset.ts（还原出厂）、seed.ts（首次初始化）都从这里读，
 * 避免三份拷贝各改各的（历史上 seed.ts 就漏改过，导致 seed 出来的价格是旧的）。
 *
 * 改物品只改这个文件：
 *   - name / priceStars / description / sortKey 入库，重启服务即生效
 *   - asset 是客户端内置图片名（app/assets/items/），不入库，换图要重新打包 APK
 */
export interface ItemSeed {
  id: string;
  name: string;
  emoji: string;
  priceStars: number;
  sortKey: number;
  description: string;
  /** 客户端内置插画文件名，写在 Item.coverUrl 上，不入库为独立字段 */
  asset: string;
}

export const ITEMS: ItemSeed[] = [
  {
    id: 'hug', name: '一个拥抱', emoji: '🤗', priceStars: 4, sortKey: 1, asset: 'hug.jpg',
    description: '给彼此一个认真的拥抱，不敷衍、不赶时间，把今天的小疲惫先放下。',
  },
  {
    id: 'kiss', name: '一个亲亲', emoji: '😘', priceStars: 6, sortKey: 2, asset: 'kiss.jpg',
    description: '送上一个温柔的亲亲，用简单的方式表达想念，具体方式以双方都自在为准。',
  },
  {
    id: 'tea', name: '奶茶', emoji: '🧋', priceStars: 15, sortKey: 3, asset: 'tea.jpg',
    description: '由 TA 请你喝一杯奶茶，品牌、口味、甜度和温度由兑换人选择。',
  },
  {
    id: 'walk', name: '一起散步', emoji: '🚶', priceStars: 20, sortKey: 4, asset: 'walk.jpg',
    description: '找一段双方都有空的时间，一起散步 30 分钟，不赶路线，好好聊天。',
  },
  {
    id: 'burger', name: '汉堡', emoji: '🍔', priceStars: 24, sortKey: 5, asset: 'burger.jpg',
    description: '由 TA 请你吃一个汉堡，具体门店、口味和是否搭配小食由两人商量。',
  },
  {
    id: 'massage', name: '捏捏肩 15 分钟', emoji: '💆', priceStars: 32, sortKey: 6, asset: 'massage.jpg',
    description: '由 TA 为你捏肩 15 分钟，力度以舒适为准，感到不适可以随时停止。',
  },
  {
    id: 'movie', name: '陪我看指定电影', emoji: '🎬', priceStars: 35, sortKey: 7, asset: 'movie.jpg',
    description: '由兑换人指定一部电影，另一方陪同看完，观看时间和平台由两人商量。',
  },
  {
    id: 'meal', name: '一顿漂亮饭', emoji: '🍽️', priceStars: 80, sortKey: 8, asset: 'meal.jpg',
    description: '安排一顿更有仪式感的饭，餐厅和预算提前商量，再留一张合影作纪念。',
  },
  {
    id: 'day', name: '听 TA 安排一天', emoji: '📅', priceStars: 240, sortKey: 9, asset: 'day.jpg',
    description: '提前约定一天，由 TA 优先配合你的合理心愿；不涉及安全、隐私、大额消费或违背意愿的要求。',
  },
];

/** 写入数据库的行：asset 只作为 coverUrl 的值，不作为独立列 */
export function itemRows() {
  return ITEMS.map(({ asset, ...row }) => ({ ...row, coverUrl: asset, status: 'listed' }));
}
