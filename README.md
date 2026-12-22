# Love Stars · 星星

两个人之间的小应用：**签到赚星星 → 抽任务 → 用星星兑换小礼物 → 对方兑现**。

没有注册、没有社交、没有广告 —— 只为两个人做的私有小工具。

<p align="center">
  <img src="app/assets/items/hug.jpg" width="120" alt="一个拥抱">
  <img src="app/assets/items/tea.jpg" width="120" alt="奶茶">
  <img src="app/assets/items/movie.jpg" width="120" alt="陪我看指定电影">
</p>

---

## 目录

- [核心特性](#核心特性)
- [技术栈](#技术栈)
- [仓库结构](#仓库结构)
- [环境依赖](#环境依赖)
- [快速启动](#快速启动)
- [常用命令](#常用命令)
- [核心约束（改代码前必读）](#核心约束改代码前必读)
- [常见问题排查](#常见问题排查)
- [文档](#文档)
- [关于这个仓库](#关于这个仓库)

---

## 核心特性

### 经济系统

| 模块 | 说明 |
| --- | --- |
| 双分录账本 | 每笔星星流动写「1 条业务操作 + 2 条借贷分录」，全局不变式 `SUM(balance) == 0` |
| 三个账户 | `user`（两人钱包）/ `issue`（发行方，恒为负）/ `escrow`（托管，恒为正） |
| 幂等 | `LedgerOp(bizType, bizId)` 唯一；重复确认、重复兑换不会重复发星 |
| 开户礼 | 每人一次性 20 ★ |
| 签到 | 每天 1 ★；连续第 7 天当天 +5 ★（替代而非叠加），周期循环 |
| 送星 | 账户间划转（不发行），可附 100 字小纸条，单日上限 50 ★ |
| 兑换即销毁 | 用户 → issue，星星退出流通，不可逆 |
| 对账 | `GET /reconcile` 返回 `sum` / `circulating` / `escrowed` / `netIssued` / `burned` |

### 任务

| 模块 | 说明 |
| --- | --- |
| 任务库 | 72 条内置任务，6 类互动 × 3 档时长，奖励 1–5 ★ |
| 抽卡 | **先预览、确认后才加入**；分层配额 + 14 天冷却 + 深度间隔 + TOG 保底 |
| 自定义任务 | 发布时**立即扣星进托管**，拒绝/取消退款 |
| 时限与超时 | 接受后开始计时，提交即停止；超时托管退还 + 执行人赔偿，系统任务回池 |
| 状态机 | `pending → assigned → accepted → submitted → confirmed`，另有 `declined / cancelled / expired` |
| 提交内容 | 可附照片 + 文案，确认方可见 |
| 自动确认 | 提交后 7 天无人确认，系统自动确认并发星（写审计日志） |

### 兑换与兑现

| 模块 | 说明 |
| --- | --- |
| 物品 | 19 个预设物品（4 ★ – 250 ★），插画打包进 App，不走网络 |
| 快照 | `Redemption` 存物品名与单价的快照，改价改名不影响历史 |
| 兑现 | 对方上传照片（必填）+ 留言，兑换方可见 |
| 催一催 | 24 小时限一次 |

### 实时与通知

| 模块 | 说明 |
| --- | --- |
| WebSocket | 手写 RFC 6455 子集（握手 / 文本帧 / ping-pong / 定向推送），无第三方库 |
| Outbox | 业务事务内只写 `Outbox` 表，消费者每 500 ms 取出推送，避免「推送成功但事务回滚」 |
| 断线恢复 | App 回前台重连 + 全量失效重取 |
| 微信推送 | Server酱，5 种：新任务 / 时间过半 / 对方提交 / 收到星星 / 待兑现；失败不阻塞业务 |

### 客户端体验

| 模块 | 说明 |
| --- | --- |
| 四个 Tab | 首页 / 任务 / 物品 / 我的，带待办红点 |
| 设计系统 | 新粗野 × 温馨卡通：令牌集中在 `app/lib/core/theme/tokens.dart`，硬阴影 + ink 描边 |
| 吉祥物 | 杰显示小熊、媛显示小兔（SVG，本地渲染） |
| 字体 | 得意黑 Smiley Sans（SIL OFL 1.1，可商用可嵌入） |
| 多端 | Android / iOS / Web 同一套代码 |

---

## 技术栈

> 版本号取自当前 `pubspec.lock`、`package-lock.json` 与实机环境，不是「大概」。

### 客户端（`app/`）

| 技术 | 版本 | 作用 | 兼容性要求 |
| --- | --- | --- | --- |
| Flutter | **3.50.1**（stable） | 跨端 UI 框架，一套代码出 Android / iOS / Web | 与 CI 固定版本一致；升级需同步 `.github/workflows` |
| Dart | **3.14.0** | 语言运行时，随 Flutter 分发 | `pubspec.yaml` 声明 `sdk: ^3.14.0` |
| flutter_riverpod | **2.6.1** | 状态管理 + 依赖注入 | 2.6 起 `ref.listen` 只能在 `build` 内调用，写进 `initState` 直接抛断言 |
| go_router | **14.8.1** | 声明式路由 + 登录守卫 | 需要 Flutter 3.16+ |
| dio | **5.11.1** | HTTP 客户端（拦截器注入 token、统一解包错误） | — |
| shared_preferences | **2.5.6** | 本地存 access token | **Android 端锁到 2.4.28**（见下方说明） |
| web_socket_channel | **3.0.3** | WebSocket 客户端（含心跳与重连） | — |
| image_picker | **1.2.4** | 拍照 / 相册选图 | Android 需 `INTERNET`；iOS 需相机与相册 usage description |
| intl | **0.19.0** | 日期与数字格式化 | — |
| package_info_plus | **8.3.1** | 运行时读取真实版本号（关于页） | — |
| flutter_svg | **2.5.1** | 渲染吉祥物 / 贴纸 / 图标 SVG | — |
| flutter_lints | **5.0.0** | 静态检查规则集 | 与 `analysis_options.yaml` 配套 |

**为什么锁 `shared_preferences_android: 2.4.28`**：2.5.0 起该插件依赖 `jni` 包，带原生 C 代码，会强制 Gradle 下载 NDK 28.2（约 2GB）才能打包。2.4.x 是纯 Java 实现，功能完全一致。这条覆盖写在 `app/pubspec.yaml` 的 `dependency_overrides`。

### 服务端（`server/`）

| 技术 | 版本 | 作用 | 兼容性要求 |
| --- | --- | --- | --- |
| Node.js | **24.15.0**（本地）/ **22.20.0**（云端） | 运行时 | Prisma 7 要求 `^20.19 || ^22.12 || >=24.0`；云端系统自带的 Node 18 **跑不起来** |
| TypeScript | **5.9.3** | 类型系统，`tsc` 编译到 `dist/` | `target: ES2022`、`module: commonjs` |
| Prisma | **7.10.1** | ORM + 迁移工具 | 7.x 走 adapter 模式，必须配 `@prisma/adapter-pg` |
| @prisma/adapter-pg | **7.10.1** | Prisma 的 PostgreSQL driver adapter | 版本必须与 `prisma` / `@prisma/client` 完全一致 |
| pg | **8.23.1** | PostgreSQL 驱动（adapter 底层） | — |
| dotenv | **18.0.10** | 读取 `server/.env` | `main.ts` 顶部 `import 'dotenv/config'`，显式环境变量优先 |
| node:http | 内置 | HTTP 服务，**不引 Express/NestJS** | 两个人用，路由表 30 行就够 |
| PostgreSQL | **17.2**（本地）/ **14.25**（云端） | 关系库，事务 + 行锁保证账本正确 | 需要 `SELECT … FOR UPDATE`（9.5+ 均支持），实测 14 与 17 |
| WebSocket | 手写 RFC 6455 | 实时推送 | 只实现握手 / 文本帧 / ping-pong / close |
| Server酱 | 外部 HTTP 服务 | 微信推送（可选） | 每个 SendKey 5 条/天；未配置时整体关闭 |

**为什么不用框架**：全部业务只有 4 个领域服务（签到 / 任务 / 兑换 / 送礼）和一张 30 行的路由表。引入 Express 或 NestJS 只会增加依赖和启动时间，而本项目对启动时间和包体积更敏感。

### 构建与工具链

| 工具 | 版本 | 作用 |
| --- | --- | --- |
| JDK | **17.0.21**（Temurin） | Android 构建；系统级 `JAVA_HOME` 仍是 JDK 8，Flutter 通过 `flutter config --jdk-dir` 独立指定 |
| Android SDK | platform **36** / build-tools **36.0.0** / minSdk **24** / targetSdk **36** | Android 构建 |
| Android Gradle Plugin | **9.3.1** | `app/android/settings.gradle.kts` |
| Gradle | **9.5.0**（腾讯云镜像） | 官方源国内经常超时 |
| Kotlin | **2.4.20** | Android 插件 |
| NDK | **不需要** | 项目无原生 C/C++；`build.gradle.kts` 刻意不声明 `ndkVersion` |
| GitHub Actions | `macos-15` / Flutter 3.50.1 | 产出未签名 IPA（Windows 无法编译 iOS） |

### 部署

| 项 | 选型 |
| --- | --- |
| 服务器 | 阿里云轻量应用服务器，2 vCPU / 2 GiB / 40 GB，Ubuntu 22.04（公网 IP `39.106.134.149`） |
| 进程管理 | systemd（`love-stars.service`，开机自启，崩溃 3 秒后重启） |
| 端口 | 云端 80（轻量防火墙入方向放行 22/80/443，8080 与 8000-8010 预留；3000 不对外）；本地 3000 |
| 数据库 | 云端 PostgreSQL 14.25 只监听 127.0.0.1:5432 |
| 媒体 | 本地文件系统 `/opt/love-stars/data/media`，文件名是内容哈希，不可枚举 |

---

## 仓库结构

```text
love/
├── app/                        Flutter 客户端（Android / iOS / Web）
│   ├── lib/
│   │   ├── main.dart           入口：会话恢复 + WebSocket 连接
│   │   ├── core/               主题令牌、网络、路由、本地存储、吉祥物
│   │   ├── data/               模型与 Riverpod provider
│   │   ├── features/           按功能分页面（auth/home/tasks/items/gifts/checkin/profile）
│   │   └── widgets/            通用组件（卡片、按钮、标签、状态视图）
│   ├── assets/
│   │   ├── items/              19 张物品插画（720×720 JPEG，打包进 App）
│   │   ├── illustrations/      吉祥物 SVG（熊 / 兔）
│   │   ├── stickers/ icons/    SVG 素材
│   │   └── fonts/              得意黑 Smiley Sans
│   ├── test/                   51 个 Flutter 测试（Widget / 布局 / 时间格式）
│   ├── android/ ios/ web/      平台工程
│   ├── run-web.cmd             Chrome 里跑（默认连云，`local` 连本地）
│   └── run-device.cmd          真机上跑（默认连云，`local` 连局域网）
│
├── server/                     Node.js + TypeScript + Prisma
│   ├── src/
│   │   ├── main.ts             生产入口：路由表 + 调度器
│   │   ├── ledger.ts           账本内核（内存版，纯逻辑，单元测试用）
│   │   ├── repository.ts       Prisma 版 transfer：行锁 + 双分录 + 幂等
│   │   ├── domain.ts           业务服务（内存版）
│   │   ├── prisma-service.ts   业务服务（Prisma 版，生产用）
│   │   ├── auth.ts             scrypt 口令、token、登录限流、幂等键存储
│   │   ├── realtime.ts         WebSocket + Outbox 消费者
│   │   ├── media.ts            图片上传（magic number 校验 + 路径穿越防护）
│   │   ├── notify.ts           Server酱微信推送
│   │   ├── items.ts            ★ 物品清单唯一来源
│   │   ├── system-tasks.ts     ★ 72 条任务库 + 抽卡参数
│   │   ├── draw.ts             ★ 抽卡决策内核（纯函数，可测）
│   │   ├── seed.ts             首次初始化（幂等）
│   │   └── reset.ts            一键还原出厂（20/20）
│   ├── prisma/schema.prisma    15 张业务表
│   ├── prisma/migrations/      6 个迁移
│   ├── test/                   100 单元 + 48 数据库测试
│   └── start.cmd               一键启动（自动拉起数据库）
│
├── scripts/
│   ├── smoke.js / smoke.cmd    44 项 API 冒烟
│   ├── e2e-full.js             77 项全功能验收（跑完自动还原 20/20）
│   ├── verify-ws.js            7 步 WebSocket 全链路
│   ├── backup-all.sh           一键备份（库 / 照片 / 源码 / 配置）
│   ├── stop-db.cmd             关闭本地数据库
│   └── push-to-github.sh       推送到 GitHub
│
├── .github/workflows/
│   └── ios-unsigned-ipa.yml    云端编译未签名 IPA
│
├── docs/                       文档（索引见 docs/README.md）
├── 全流程教程.md               ★ 从零到跑通的完整教程
├── 测试流程教程.md             三层测试精简版
└── 新会话接手须知.md           换人 / 换 AI 接手时先看
```

---

## 环境依赖

### 必需

| 依赖 | 最低要求 | 本项目实测 | 说明 |
| --- | --- | --- | --- |
| Node.js | 20.19 / 22.12 / 24 | 24.15.0 | 低于 20.19 时 Prisma 7 直接报错 |
| PostgreSQL | 14 | 17.2（本地）/ 14.25（云端） | 本地跑在 **5433**，避开默认 5432 |
| Flutter SDK | 3.27 | 3.50.1 | `pubspec.yaml` 要求 Dart `^3.14.0` |
| JDK | 17 | 17.0.21 | Android 构建；JDK 8 无法编译 |

### 仅打包 / 真机需要

| 依赖 | 说明 |
| --- | --- |
| Android SDK 36 + build-tools 36.0.0 | `flutter build apk` |
| 真机 + USB 数据线 | `flutter run`；充电线不行 |
| macOS 或 GitHub Actions | 编译 iOS（Windows 上做不到） |

### 本地环境路径（本机）

| 组件 | 位置 |
| --- | --- |
| Flutter | `D:\learn\flutter` |
| JDK 17 | `D:\learn\Java\jdk-17.0.21.1+2` |
| Android SDK | `D:\learn\Android\Sdk` |
| PostgreSQL | `D:\learn\pgsql\pgsql`（数据目录 `D:\learn\pgdata`） |

> 换机器时改 `server/start.cmd` 顶部的 `PG_BIN` / `PG_DATA`、`app/*.cmd` 顶部的 `FLUTTER_BIN` 即可，其余逻辑不依赖固定路径。

---

## 快速启动

### 1. 服务端（首次）

```bash
cd server
npm install
cp .env.example .env        # 填 DATABASE_URL / JWT_SECRET / 两个账号
npx prisma generate         # 生成 Prisma Client
npx prisma migrate deploy   # 建表
npx tsc -p tsconfig.json    # 编译到 dist/
node dist/src/seed.js       # 建两个用户 + 发开户礼 + 写入 19 个物品
```

### 2. 服务端（日常）

```cmd
server\start.cmd
```

会依次做三件事：检查 5433 端口、没起就拉起 PostgreSQL、启动 API。看到下面两行即成功：

```text
[love-stars] listening on http://127.0.0.1:3000 (PostgreSQL)
[love-stars] websocket on ws://127.0.0.1:3000/ws?token=<accessToken>
```

### 3. 客户端

```cmd
app\run-web.cmd          :: Chrome，连云端（不用起后端）
app\run-web.cmd local    :: Chrome，连本地 127.0.0.1:3000
app\run-device.cmd       :: 真机，连云端（手机不用同 WiFi）
```

手动等价命令：

```bash
cd app
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
```

不带 `--dart-define` 时默认连云端（见 `app/lib/data/providers/providers.dart` 的 `kApiBaseUrl`）。

### 4. 30 秒验证后端

```bash
node scripts/smoke.js --spawn    # 自动拉起数据库和后端，跑完关掉
```

期望输出结尾：`PASS: 40   FAIL: 0`。

---

## 常用命令

```bash
# ---------- 后端 ----------
cd server && npx tsc -p tsconfig.json   # 编译（改完源码必须重编译）
npm test                                # 100 个单元测试，不清库
npm run test:db                         # 48 个数据库测试，会清库（需 ALLOW_DB_TEST_RESET=1）
node dist/src/reset.js                  # 还原出厂：两人各 20 星 + 清空业务数据
node dist/src/seed.js                   # 首次初始化（幂等）

# ---------- 测试 ----------
node scripts/smoke.js                   # 44 项 API 冒烟（需先启动后端）
node scripts/smoke.js --spawn           # 自动拉起数据库 + 后端
node scripts/e2e-full.js                # 77 项全功能验收（需先启动后端）
node scripts/verify-ws.js               # WebSocket 全链路（复用已运行的后端）

# ---------- 客户端 ----------
cd app && flutter analyze               # 静态检查（0 error / 0 warning）
cd app && flutter test                  # 51 个 Flutter 测试
cd app && flutter build apk --release   # 打 Android 包

# ---------- 数据库 ----------
D:\learn\pgsql\pgsql\bin\psql.exe -h 127.0.0.1 -p 5433 -U postgres -d love_stars
```

> **Windows 上的 `npm run test:db`**：脚本用 `set "ALLOW_DB_TEST_RESET=1" && node …` 传递环境变量。在 Git Bash / MSYS 里 `&&` 会被转义成参数，请改用 `MSYS_NO_PATHCONV=1 cmd.exe /c "npm run test:db"`，或直接双击 `cmd` 运行。

---

## 核心约束（改代码前必读）

1. **星星只能通过 `transfer()` 变动**，直接改 `Account.balance` 会破坏对账
2. 全局不变式 `SUM(accounts.balance) == 0`，每笔操作一借一贷
3. 涉及星星的写操作与状态变更**必须在同一事务内**
4. 客户端不计算余额，只渲染服务端返回值
5. 自定义任务**发布时即扣星进托管**，不是确认时才扣
6. **兑换即销毁**（用户 → issue），因此 `-issue.balance` 是**净发行量**
7. **兑换不可逆**：没有取消、退款或超时
8. **送星不是发星**：走 `transfer()` 账户间划转，不碰 issue 账户，`SUM(balance)` 仍为 0
9. `ref.listen` **只能在 `build` 里调用**，写进 `initState` 会崩（有测试守着）
10. **对方提交后发布方不能取消**：服务端 409 `TASK_ALREADY_SUBMITTED`，否则等于白拿对方劳动
11. **物品清单只在 `server/src/items.ts` 定义一处**，`main.ts` / `reset.ts` / `seed.ts` 共用，不要再复制第三份
12. **Windows 批处理必须是 CRLF**：`.gitattributes` 已强制 `*.cmd text eol=crlf`；LF 结尾的 `.cmd` 会被 `cmd.exe` 拆成乱码命令

---

## 常见问题排查

### 后端起不来

| 现象 | 原因 | 解决 |
| --- | --- | --- |
| `ECONNREFUSED 5433` | 数据库没启动 | 双击 `server\start.cmd`（会自动拉起）；或手动 `pg_ctl -D D:\learn\pgdata start` |
| `EADDRINUSE 3000` | 端口被占 | `netstat -ano \| findstr :3000` → `taskkill /PID <pid> /F` |
| `Cannot find module '…dist/src/main.js'` | 没编译 | `cd server && npx tsc -p tsconfig.json` |
| `P1001: Can't reach database server` | `DATABASE_URL` 写错 | 本地应是 `postgresql://postgres@127.0.0.1:5433/love_stars?schema=public` |
| `TypeError: (0, Pt.styleText) is not a function` | Node 版本过低（Prisma 7 要求 ^20.19/^22.12/>=24） | 新服务器已用 NodeSource 装 Node 22 到 `/usr/bin/node`；旧 ECS 才需要 `export PATH=/opt/node22/bin:$PATH` |
| `password authentication failed` | 口令变了 | 检查 `DATABASE_URL` 里的用户与口令 |

### 测试异常

| 现象 | 原因 | 解决 |
| --- | --- | --- |
| `db.test.ts clears the whole database. Set ALLOW_DB_TEST_RESET=1` | 保护开关没开 | `npm run test:db`（脚本已带开关）；MSYS 下见上文 |
| 冒烟 `login failed` | 数据被测试清过 | `cd server && node dist/src/reset.js` |
| E2E 第 3 步 `STARS_INSUFFICIENT` | 余额不足（E2E 会真花星） | 先 `node dist/src/reset.js` 再跑 |
| `verify-ws.js` 报 `spawn cmd ENOENT` | 旧版本用 `spawn('cmd')` | 已修：现在直接用 `process.execPath`，且会复用已在跑的后端 |
| 冒烟显示 `PASS: 40` 但退出码非 0 | 有 FAIL 项 | 看输出里的红色 FAIL 行 |

### App 起不来

| 现象 | 原因 | 解决 |
| --- | --- | --- |
| `Could not find the pub cache` | 环境变量缺失 | 用 `run-web.cmd` / `run-device.cmd`（脚本已设 `PUB_CACHE`） |
| 红屏 `ref.listen can only be used…` | 在 `initState` 里误用 | 移到 `build` 内（有测试守着） |
| 白屏 / 一直转圈 | 后端没起来或地址不对 | F12 看 Console；确认 `--dart-define=API_BASE_URL` |
| Gradle 卡在下载 | 首次拉依赖慢 | 等 10 分钟；或 `cd app/android && .\gradlew.bat --stop` 重来 |
| `Gradle task assembleDebug failed` 且提示 NDK | 误加了 `ndkVersion` | 删掉该行；`shared_preferences_android` 已锁 2.4.28 |

### 数据问题

| 现象 | 解决 |
| --- | --- |
| 登录提示密码错 | `cd server && node dist/src/reset.js`（会按 `.env` 重建用户） |
| 余额不对 | `SELECT sum(balance) FROM "Account";` 必须是 0；非 0 说明有人绕过 `transfer()` |
| 切换账号数据不变 | Chrome 里 Ctrl+Shift+R 强刷 |
| 抽不到新任务 | 冷却 14 天；或 `reset.js` 清空 `TaskDraw` |
| 想彻底重来 | 删库重建：`DROP DATABASE love_stars;` → `CREATE DATABASE love_stars;` → `npx prisma migrate deploy` → `node dist/src/seed.js` |

### 真机连不上

| 现象 | 解决 |
| --- | --- |
| `flutter devices` 看不到手机 | 换数据线、换 USB 口、重开 USB 调试 |
| 手机打不开 `http://<IP>:3000` | 防火墙加规则（`wf.msc` → 入站规则 → TCP 3000） |
| 能打开但 App 报错 | `--dart-define=API_BASE_URL` 写错（要带 `/api/v1`） |
| 手机和电脑不在同一 WiFi | 用默认云模式，不需要同 WiFi |

---

## 文档

| 文档 | 内容 |
| --- | --- |
| [全流程教程.md](全流程教程.md) | 从零到跑通的完整链路：环境 → 启动 → 业务闭环 → 代码结构 → 改需求 → 测试 → 打包 |
| [测试流程教程.md](测试流程教程.md) | 三层测试（冒烟 / Chrome / 真机）精简版 |
| [新会话接手须知.md](新会话接手须知.md) | 换人 / 换 AI 接手时的现状快照与雷区 |
| [docs/README.md](docs/README.md) | 文档索引：规格、测试、设计、环境 |

---

## 关于这个仓库

- 仓库**不含**任何证书、keystore、`.env`、账号密码或部署凭据
- 服务端的账号密码从 `server/.env` 读取（本地维护，`git` 忽略）
- `docs/` 与三份根目录教程含个人与服务器信息，已在 `.gitignore` 中排除，只留在本地
- 这是为一对情侣做的私有工具，不建议直接用于多租户场景