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
    id: 'date', name: '下次约会由 TA 安排', emoji: '🗓️', priceStars: 12, sortKey: 3, asset: 'date.jpg',
    description: '下一次约会由 TA 决定地点和内容，兑换人只负责配合。',
  },
  {
    id: 'tea', name: '奶茶', emoji: '🧋', priceStars: 15, sortKey: 4, asset: 'tea.jpg',
    description: '由 TA 请你喝一杯奶茶，品牌、口味、甜度和温度由兑换人选择。',
  },
  {
    id: 'voice', name: '睡前语音 30 分钟', emoji: '🎧', priceStars: 18, sortKey: 5, asset: 'voice.jpg',
    description: '由 TA 陪你语音 30 分钟，聊聊天或各自安静做事，时间由两人商量。',
  },
  {
    id: 'walk', name: '一起散步', emoji: '🚶', priceStars: 20, sortKey: 6, asset: 'walk.jpg',
    description: '找一段双方都有空的时间，一起散步 30 分钟，不赶路线，好好聊天。',
  },
  {
    id: 'burger', name: '汉堡', emoji: '🍔', priceStars: 24, sortKey: 7, asset: 'burger.jpg',
    description: '由 TA 请你吃一个汉堡，具体门店、口味和是否搭配小食由两人商量。',
  },
  {
    id: 'chore', name: '帮我做一件家务', emoji: '🧹', priceStars: 25, sortKey: 8, asset: 'chore.jpg',
    description: '由 TA 帮你完成一件你不想做的家务，比如收拾房间、洗碗或整理衣柜。',
  },
  {
    id: 'apology', name: '一个认真的道歉', emoji: '🌷', priceStars: 30, sortKey: 9, asset: 'apology.jpg',
    description: '发生小别扭时，由 TA 先主动示好一次；先和好，再找时间聊清楚。',
  },
  {
    id: 'massage', name: '捏捏肩 15 分钟', emoji: '💆', priceStars: 32, sortKey: 10, asset: 'massage.jpg',
    description: '由 TA 为你捏肩 15 分钟，力度以舒适为准，感到不适可以随时停止。',
  },
  {
    id: 'movie', name: '陪我看指定电影', emoji: '🎬', priceStars: 35, sortKey: 11, asset: 'movie.jpg',
    description: '由兑换人指定一部电影，另一方陪同看完，观看时间和平台由两人商量。',
  },
  {
    id: 'photos', name: '一起拍一组照片', emoji: '📷', priceStars: 40, sortKey: 12, asset: 'photos.jpg',
    description: '一起拍一组照片，地点和风格由两人商量，至少留下一张两人都喜欢的。',
  },
  {
    id: 'sunrise', name: '陪我看一次日出', emoji: '🌅', priceStars: 45, sortKey: 13, asset: 'sunrise.jpg',
    description: '选一个晴朗的清晨，TA 陪你去看一次日出；地点、交通和保暖提前商量，以安全为先。',
  },
  {
    id: 'cook', name: '给我做一顿饭', emoji: '🍳', priceStars: 50, sortKey: 14, asset: 'cook.jpg',
    description: '由 TA 亲手做一顿饭，菜式、忌口和食材预算提前商量。',
  },
  {
    id: 'meal', name: '一顿漂亮饭', emoji: '🍽️', priceStars: 80, sortKey: 15, asset: 'meal.jpg',
    description: '安排一顿更有仪式感的饭，餐厅和预算提前商量，再留一张合影作纪念。',
  },
  {
    id: 'park', name: '陪我去一次游乐园', emoji: '🎡', priceStars: 120, sortKey: 16, asset: 'park.jpg',
    description: 'TA 陪你去一次游乐园或看一场演出，日期和预算提前商量，门票另议。',
  },
  {
    id: 'beach', name: '陪我去一次海边', emoji: '🌊', priceStars: 220, sortKey: 17, asset: 'beach.jpg',
    description: 'TA 陪你去看一次海，行程和时间由两人一起定；旅费、门票不含在星星里，预算提前商量。',
  },
  {
    id: 'day', name: '听 TA 安排一天', emoji: '📅', priceStars: 240, sortKey: 18, asset: 'day.jpg',
    description: '提前约定一天，由 TA 优先配合你的合理心愿；不涉及安全、隐私、大额消费或违背意愿的要求。',
  },
  {
    id: 'craft', name: '给我做一件手工', emoji: '🧶', priceStars: 250, sortKey: 19, asset: 'craft.jpg',
    description: '由 TA 亲手做一件手工小作品送给你，题材和材料由 TA 决定，成品留作纪念。',
  },
];

/** 写入数据库的行：asset 只作为 coverUrl 的值，不作为独立列 */
export function itemRows() {
  return ITEMS.map(({ asset, ...row }) => ({ ...row, coverUrl: asset, status: 'listed' }));
}
