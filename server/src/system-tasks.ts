/**
 * 随机任务库：72 条，id 固定，方便排除已看过的。
 *
 * 单独抽成模块，是因为 main.ts 和 reset.ts 都要用它：
 * 重置数据时必须把系统任务重新灌回模板池，否则抽一次少一条。
 *
 * 标签体系（见 docs/01-规格/随机任务库-72条落地方案.md）：
 *   type      互动类型 AFF 情感表达 / TOG 共同参与 / SVC 为对方付出
 *                       MEM 回忆记录 / SELF 自我关怀 / COMM 沟通建设
 *   duration  时长 S ≤10 分钟 / M 10–60 分钟 / L 跨天·多步
 *   scene     场景 R 线上即可 / L 需线下同处 / B 两者皆可
 *   budget    预算（元）0 / 50 / 100
 *   load      情绪负载 light 轻 / deep 深度（涉及争执、自我暴露、关系约定）
 *
 * 星级不是手拍的，由难度分推出（见 docs/01-规格/随机任务星级评定方案.md）：
 *   难度分 = 时长权重(S=0/M=2/L=4) + 预算权重(0/2/4) + 手工权重(0/1) + 2×情绪权重(deep=1)
 *   ★ = clamp(1 + floor((难度分 + 1) / 2), 1, 5)
 * 改星级请改 reward，并同步这里的注释，不要手改到对不上公式。
 */
export type TaskType = 'AFF' | 'TOG' | 'SVC' | 'MEM' | 'SELF' | 'COMM';
export type TaskDuration = 'S' | 'M' | 'L';
export type TaskScene = 'R' | 'L' | 'B';
export type TaskLoad = 'light' | 'deep';

export interface SystemTaskTemplate {
  id: string;
  title: string;
  description: string;
  reward: number;
  type: TaskType;
  duration: TaskDuration;
  scene: TaskScene;
  budget: number;
  load: TaskLoad;
}

export const SYSTEM_TASKS: SystemTaskTemplate[] = [
  { id: 'sys-01', title: '给 TA 发一段走心语音', description: '录一段不少于 60 秒的语音，说说想念、感谢或最近的感受。', reward: 1, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-02', title: '具体地夸一次 TA', description: '写下 TA 的三个优点，每个优点配上一个真实的小事例。', reward: 2, type: 'AFF', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-03', title: '为 TA 制作一份歌单', description: '挑选五首适合 TA 或代表你们关系的歌，并写一句推荐语。', reward: 3, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-04', title: '记录 TA 的喜好', description: '整理一份不少于十条的喜好清单，例如口味、颜色、习惯和偏好。', reward: 2, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-05', title: '写一封短短的情书', description: '独立完成一段不少于 200 字的真诚表达，形式不限。', reward: 4, type: 'AFF', duration: 'M', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-06', title: '整理九张纪念照片', description: '挑选九张有意义的照片，按时间或主题排序，并为每张写一句话。', reward: 4, type: 'MEM', duration: 'L', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-07', title: '制作一张电子心意卡', description: '用图片、文字和一句祝福制作一张专属卡片并送给 TA。', reward: 3, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-08', title: '准备一份快乐急救清单', description: '根据 TA 的喜好，写下五件 TA 低落时可能让心情变好的小事。', reward: 2, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-09', title: '写一张手写小卡片', description: '亲手写下一段想对 TA 说的话，拍照保存或找机会送给 TA。', reward: 2, type: 'AFF', duration: 'S', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-10', title: '准备一个零预算惊喜', description: '根据 TA 最近提到的心愿，独立完成一件不需要花钱的小惊喜。', reward: 3, type: 'SVC', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-11', title: '设计一份约会方案', description: '独立规划一次约会，包含时间、地点、活动安排和备用方案。', reward: 3, type: 'MEM', duration: 'M', scene: 'B', budget: 0, load: 'light' },
  { id: 'sys-12', title: '为 TA 准备一杯饮品', description: '根据 TA 的口味，亲手准备一杯温水、茶、咖啡或其他饮品。', reward: 1, type: 'SVC', duration: 'S', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-13', title: '为 TA 准备一份早餐', description: '独立准备一份简单早餐，尽量兼顾 TA 的口味和营养。', reward: 2, type: 'SVC', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-14', title: '学做一道 TA 喜欢的菜', description: '从备料到完成独立制作一道菜，并记录最后的成果。', reward: 4, type: 'SVC', duration: 'L', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-15', title: '整理一个生活角落', description: '独立整理书桌、床头、玄关或衣柜的一处，让空间更整洁。', reward: 2, type: 'SVC', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-16', title: '主动完成一件家务', description: '独立完成一件平时容易拖延的家务，不等别人提醒。', reward: 2, type: 'SVC', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-17', title: '为 TA 准备好明日物品', description: '根据 TA 第二天的安排，提前准备好一件可能需要的物品。', reward: 1, type: 'SVC', duration: 'S', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-18', title: '制作我们的时间线', description: '整理至少五个值得纪念的时间节点，并写下对应的小事。', reward: 3, type: 'MEM', duration: 'L', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-19', title: '写下十件未来小事', description: '独立列出十件以后想和 TA 一起完成的小事，尽量具体、可实现。', reward: 2, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-20', title: '给未来的 TA 留段语音', description: '录一段两分钟左右的语音，约定一个未来的日期再回听。', reward: 2, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-21', title: '了解一个 TA 的兴趣', description: '主动学习一个 TA 感兴趣的话题，并整理三条自己真正记住的内容。', reward: 2, type: 'SELF', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-22', title: '读一篇想分享的文章', description: '安静读完一篇文章，摘录一段喜欢的话，并写下想分享的理由。', reward: 2, type: 'SELF', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-23', title: '独立完成一次散步', description: '散步二十分钟，拍下三处想分享给 TA 的风景或有趣细节。', reward: 3, type: 'SELF', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-24', title: '完成一次轻量运动', description: '独立运动二十分钟，形式自选，以自身状态舒适、安全为准。', reward: 2, type: 'SELF', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-25', title: '解决一件拖延小事', description: '独立完成一件已经拖延、会给生活带来困扰的小事。', reward: 2, type: 'SELF', duration: 'M', scene: 'B', budget: 0, load: 'light' },
  { id: 'sys-26', title: '写一份温柔复盘', description: '回想最近一次不愉快，写下自己可以改进的一点，不归咎对方。', reward: 3, type: 'COMM', duration: 'M', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-27', title: '为 TA 写一段专属祝福', description: '针对 TA 最近正在经历的事情，写一段具体、不敷衍的鼓励。', reward: 1, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-28', title: '制作一份回忆盲盒', description: '准备三张照片、三段文字或三件小事物，组成一份回忆合集。', reward: 4, type: 'MEM', duration: 'L', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-29', title: '独自完成一个小作品', description: '画一幅画、做一件手工或写一首短诗，把 TA 或共同回忆作为主题。', reward: 3, type: 'SELF', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-30', title: '给自己一次认真照顾', description: '独立做一件能让自己恢复状态的事，并记录完成后的感受。', reward: 1, type: 'SELF', duration: 'S', scene: 'B', budget: 0, load: 'light' },
  { id: 'sys-31', title: '认真倾听十分钟', description: '听 TA 分享最近的事情，不随意打断，也不急着评价或给建议。', reward: 2, type: 'TOG', duration: 'S', scene: 'B', budget: 0, load: 'deep' },
  { id: 'sys-32', title: '给 TA 一个认真拥抱', description: '在双方都愿意的前提下，给 TA 一个不敷衍的拥抱。', reward: 1, type: 'TOG', duration: 'S', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-33', title: '为 TA 拍一组照片', description: '帮 TA 拍三张照片，耐心调整角度，最后由 TA 选出一张最喜欢的。', reward: 3, type: 'TOG', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-34', title: '陪 TA 完成一件小事', description: '陪 TA 做一件已经在计划中的小事，期间不玩手机、不催促。', reward: 2, type: 'TOG', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-35', title: '和 TA 看一部短片', description: '看完一部双方都能接受的短片，并各自分享一句观后感。', reward: 2, type: 'TOG', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-36', title: '邀请 TA 散步十分钟', description: '一起慢走十分钟，主动开启一个轻松、不涉及争执的话题。', reward: 1, type: 'TOG', duration: 'S', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-37', title: '今日心情照片', description: '拍一张代表今天心情的照片，并配上一句说明。', reward: 2, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-38', title: '三件小确幸', description: '写下今天三件值得开心或感谢的小事。', reward: 1, type: 'SELF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-39', title: '回忆收藏家', description: '找出一张喜欢的合照，并记录一个容易忽略的小细节。', reward: 1, type: 'MEM', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-40', title: '自我肯定便签', description: '写下自己三个值得被爱的地方，再写一句对对方的感谢。', reward: 2, type: 'SELF', duration: 'S', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-41', title: '十分钟放松', description: '完成十分钟拉伸、散步或安静休息，并记录状态变化。', reward: 1, type: 'SELF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-42', title: '我们的歌', description: '选一首适合两个人的歌，写下推荐理由和最喜欢的一句歌词。', reward: 1, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-43', title: '未来旅行草案', description: '制定一份包含目的地、交通、预算和至少三项体验内容的旅行计划。', reward: 3, type: 'MEM', duration: 'L', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-44', title: '心意料理', description: '学做一道对方可能喜欢的食物，记录成品和改进心得。', reward: 4, type: 'SVC', duration: 'L', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-45', title: '争执复盘卡', description: '回顾一次分歧，写下感受、真实需求和下次想尝试的表达方式。', reward: 3, type: 'COMM', duration: 'M', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-46', title: '低成本约会方案', description: '设计一份预算不超过 100 元、约两小时的约会方案。', reward: 4, type: 'MEM', duration: 'M', scene: 'B', budget: 100, load: 'light' },
  { id: 'sys-47', title: '共同目标拆解', description: '写下一个共同目标，拆成三个步骤，并确定第一步的完成时间。', reward: 3, type: 'COMM', duration: 'M', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-48', title: '惊喜投递员', description: '准备一份预算不超过 50 元的小惊喜，并完成赠送或投递。', reward: 3, type: 'SVC', duration: 'M', scene: 'L', budget: 50, load: 'light' },
  { id: 'sys-49', title: '年度记忆小册', description: '整理至少六张照片或文字片段，制作两个人的年度记忆册。', reward: 4, type: 'MEM', duration: 'L', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-50', title: '回忆问答卡', description: '制作五道问答题，自己先填写，再让对方任选一题回应。', reward: 2, type: 'TOG', duration: 'M', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-51', title: '三分钟语音分享', description: '录一段约三分钟的语音分享最近生活，对方收听并回复一个表情即可。', reward: 1, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-52', title: '今天也想你', description: '写一条包含具体细节的想念消息，说明哪个瞬间让你想到了 TA。', reward: 1, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-53', title: '晚安小电台', description: '录一段 60 至 90 秒的晚安音频，可以包含今天的小事和一句祝福。', reward: 2, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-54', title: '三个可爱称呼', description: '为 TA 想三个可爱昵称，并分别写下昵称的来历或使用场景。', reward: 1, type: 'AFF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-55', title: '我的关心观察', description: '记录 TA 最近提到的一件心事或安排，并写下一种自己能提供的支持。', reward: 1, type: 'COMM', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-56', title: '回忆收藏整理', description: '整理相册或聊天收藏，保留五项有意义的记录，并按主题分类命名。', reward: 2, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-57', title: '我们的观影清单', description: '挑选五部适合两个人观看的影片，并为每部写一句推荐理由。', reward: 2, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-58', title: '自我照顾菜单', description: '写下五种适合自己的放松方式，并实际完成其中一种。', reward: 1, type: 'SELF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-59', title: '三天关心行动', description: '连续三天各完成一件不重复的关心小事，并简单记录完成内容。', reward: 3, type: 'SVC', duration: 'L', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-60', title: '我们的回忆地图', description: '标记五个对两个人有意义的地点，并为每个地点写下一段小故事。', reward: 3, type: 'MEM', duration: 'L', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-61', title: '情侣手机壁纸', description: '使用照片、插画或文字，独立设计一张两个人都能使用的手机壁纸。', reward: 3, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-62', title: '线上约会方案', description: '独立设计一次约 60 分钟的线上约会，包含三个环节和一个备用安排。', reward: 2, type: 'TOG', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-63', title: '三天早餐打卡', description: '连续三天独立准备早餐，记录每天的搭配，并总结最满意的一份。', reward: 3, type: 'SVC', duration: 'L', scene: 'L', budget: 0, load: 'light' },
  { id: 'sys-64', title: '心愿兑换券', description: '制作三张合理且确实能够兑现的心愿券，写清内容和使用规则。', reward: 3, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-65', title: '惊喜小包裹', description: '在 100 元预算内准备三样有心意的小物品，完成包装并赠送或寄出。', reward: 4, type: 'SVC', duration: 'M', scene: 'L', budget: 100, load: 'light' },
  { id: 'sys-66', title: '我们的沟通约定', description: '写下五条让沟通更舒服的约定，并补充一条自己准备先做到的改变。', reward: 3, type: 'COMM', duration: 'M', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-67', title: '本月心意回顾', description: '记录本月三件自己做得不错的小事，以及一件下个月想改进的事。', reward: 1, type: 'SELF', duration: 'S', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-68', title: '支持 TA 的小目标', description: '了解 TA 的一个近期目标，写下三种支持方式，并独立完成其中一种。', reward: 2, type: 'SVC', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-69', title: '一年后的我们', description: '写下不少于 400 字的未来生活想象，再列出三个可以开始准备的小步骤。', reward: 4, type: 'MEM', duration: 'L', scene: 'R', budget: 0, load: 'deep' },
  { id: 'sys-70', title: '一分钟回忆短片', description: '使用至少六段照片或视频素材，独立剪成一段约一分钟的回忆短片。', reward: 4, type: 'MEM', duration: 'L', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-71', title: '我们的专属词条', description: '整理十个只有两个人容易理解的词语或梗，并写下对应解释。', reward: 2, type: 'MEM', duration: 'M', scene: 'R', budget: 0, load: 'light' },
  { id: 'sys-72', title: '主题约会盒子', description: '确定一个约会主题，准备三样相关物品和完整流程，在 100 元预算内完成配置。', reward: 5, type: 'SVC', duration: 'L', scene: 'L', budget: 100, load: 'light' },
];

/** 抽卡目标分布：把原始条数分布压平，避免 MEM 刷屏（见落地方案 2.2） */
export const TYPE_TARGET: Record<TaskType, number> = {
  AFF: 0.25,
  TOG: 0.20,
  SVC: 0.20,
  MEM: 0.15,
  SELF: 0.12,
  COMM: 0.08,
};

/** 抽样窗口：最近 N 次抽取用于计算类型配额 */
export const DRAW_WINDOW = 10;
/** 同一模板两次抽取之间的冷却天数 */
export const DRAW_COOLDOWN_DAYS = 14;
/** 深度任务之间的最小间隔天数 */
export const DEEP_GAP_DAYS = 2;
/** 自我关怀类在最近 N 抽里的最大出现次数 */
export const SELF_WINDOW = 3;
export const SELF_MAX = 2;
/** 连续 N 抽没有 TOG 时强制加权 */
export const TOG_PITY = 5;

export function taskById(id: string): SystemTaskTemplate | undefined {
  return SYSTEM_TASKS.find((t) => t.id === id);
}
