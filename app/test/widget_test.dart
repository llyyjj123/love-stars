import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_stars/core/network/api_client.dart';
import 'package:love_stars/core/network/realtime_service.dart';
import 'package:love_stars/core/storage/token_store.dart';
import 'package:love_stars/core/theme/app_theme.dart';
import 'package:love_stars/core/time_format.dart';
import 'package:love_stars/data/models/models.dart';
import 'package:love_stars/data/models/paged_result.dart';
import 'package:love_stars/data/providers/providers.dart';
import 'package:love_stars/features/auth/login_page.dart';
import 'package:love_stars/features/profile/ledger_page.dart';
import 'package:love_stars/features/tasks/tasks_page.dart';
import 'package:love_stars/features/checkin/checkin_page.dart';
import 'package:love_stars/features/gifts/gift_page.dart';
import 'package:love_stars/features/gifts/notes_page.dart';
import 'package:love_stars/features/tasks/task_detail_page.dart';
import 'package:love_stars/features/items/item_art.dart';
import 'package:love_stars/features/items/items_page.dart';
import 'package:love_stars/features/profile/profile_page.dart';
import 'package:love_stars/features/profile/memories_page.dart';
import 'package:love_stars/features/profile/settings_page.dart';
import 'package:love_stars/core/couple.dart';
import 'package:love_stars/widgets/app_card.dart';
import 'package:love_stars/features/shell.dart';
import 'package:love_stars/main.dart';

/// 用内存版 ApiClient 替换真实网络：只覆盖这几个页面会用到的接口。
class FakeApi extends ApiClient {
  FakeApi(this._me) : super(baseUrl: 'http://test', tokenStore: _NoopStore());
  final String _me;
  List<Map<String, dynamic>> ledgerPages = [];
  Task? currentSystemTask;
  Map<String, dynamic>? checkinState;
  List<Item> itemList = [];
  int drawCalls = 0;
  int joinCalls = 0;
  final List<String> taskActions = [];

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': _me, 'username': 'a', 'displayName': '杰'},
        'partner': {'id': 'user-b', 'username': 'b', 'displayName': '媛'},
      };

  @override
  Future<Wallet> wallet() async => Wallet(balance: 37, escrowed: 3);

  Map<String, dynamic>? walletsData;

  @override
  Future<Map<String, dynamic>> wallets() async =>
      walletsData ?? {'mine': 37, 'partner': 20, 'weekGain': 0, 'partnerPending': 0};

  @override
  Future<Map<String, dynamic>> ledger({String? cursor, int limit = 30}) async {
    final page = ledgerPages.isEmpty ? <String, dynamic>{'items': [], 'nextCursor': null} : ledgerPages.removeAt(0);
    return page;
  }

  @override
  Future<Task?> systemTask() async => currentSystemTask;

  @override
  Future<Task?> drawSystemTask({List<String> exclude = const []}) async {
    drawCalls++;
    return Task(id: 'sys-1', origin: 'system', assigneeId: _me, title: '陪 TA 散步十分钟', description: '放下手机走十分钟。', reward: 2, status: 'pending');
  }

  @override
  Future<Task> joinSystemTask(String taskId) async {
    joinCalls++;
    currentSystemTask = Task(id: taskId, origin: 'system', assigneeId: _me, title: '陪 TA 散步十分钟', reward: 2, status: 'assigned');
    return currentSystemTask!;
  }

  List<Task> doneTaskList = [];

  @override
  Future<List<Task>> tasks({String scope = 'all'}) async =>
      scope == 'done' ? doneTaskList : [];

  @override
  Future<PagedResult<Task>> doneTasks({String? cursor, int limit = 30}) async =>
      PagedResult(items: doneTaskList, nextCursor: null, total: doneTaskList.length);

  @override
  Future<List<Item>> items() async => itemList;

  @override
  Future<List<Redemption>> redemptions({String scope = 'mine'}) async => [];

  @override
  Future<PagedResult<Redemption>> pagedRedemptions({
    required String scope,
    String? cursor,
    int limit = 30,
  }) async =>
      const PagedResult(items: [], nextCursor: null, total: 0);

  @override
  Future<List<Task>> pendingConfirm() async => [];

  Task? taskDetail;
  List<Gift> giftsSent = [];
  List<Gift> giftsReceived = [];
  int giftCalls = 0;
  String? giftPhotoUrl;

  @override
  Future<Task?> taskById(String taskId) async => taskDetail;

  @override
  Future<Task> taskAction(String taskId, String action,
      {String? photoUrl, String? note}) async {
    taskActions.add(action);
    // 模拟确认后状态变成 confirmed
    if (action == 'confirm' && taskDetail != null) {
      taskDetail = Task(
        id: taskDetail!.id,
        origin: taskDetail!.origin,
        publisherId: taskDetail!.publisherId,
        assigneeId: taskDetail!.assigneeId,
        title: taskDetail!.title,
        reward: taskDetail!.reward,
        status: 'confirmed',
      );
    }
    return taskDetail!;
  }

  @override
  Future<List<Gift>> gifts({String scope = 'sent'}) async =>
      scope == 'sent' ? giftsSent : giftsReceived;

  @override
  Future<Map<String, dynamic>> sendGift({required int amount, String? note, String? photoUrl}) async {
    giftCalls++;
    giftPhotoUrl = photoUrl;
    return {'gift': {'id': 'g1', 'fromId': _me, 'toId': 'user-b', 'amount': amount, 'note': note, 'photoUrl': photoUrl}};
  }

  @override
  Future<String> uploadPhoto(String filePath) async => 'http://test/uploaded.jpg';

  @override
  Future<Map<String, dynamic>> checkInState() async => checkinState ?? {'currentStreak': 0, 'lastDateKey': null, 'today': '2026-11-26'};

  Map<String, dynamic> weeklySummaryData = {
    'weekStart': '2026-11-23',
    'earned': 3,
    'spent': 1,
    'tasksDone': 2,
    'redemptions': 1,
    'pendingInbox': 0,
  };

  @override
  Future<Map<String, dynamic>> weeklySummary() async => weeklySummaryData;

  List<Memorial> memoryList = [];

  @override
  Future<List<Memorial>> memories({int limit = 200}) async => memoryList;

  @override
  Future<Map<String, dynamic>> setTogetherSince(String date) async => {'togetherSince': date};
}

/// 模拟启动 /me 请求失败（断网 / 服务端 5xx）
class _OfflineApi extends FakeApi {
  _OfflineApi() : super('user-a');
  @override
  Future<Map<String, dynamic>> me() async {
    throw ApiException('NETWORK_ERROR', 'network down');
  }
}

class _NoopStore extends TokenStore {
  @override
  Future<String?> read() async => 'test-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

class _EmptyStore extends TokenStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

/// 直接给一个已登录的会话，省掉 bootstrap 网络往返。
/// 详情页要靠 myId 判断「我是执行人还是发布人」，没会话会把角色算反。
class _FakeSession extends SessionNotifier {
  _FakeSession(ApiClient api, TokenStore tokens, Ref ref, Session session)
      : super(api, tokens, ref) {
    state = AsyncValue.data(session);
  }
}

Widget harness(Widget home, ApiClient api, {String me = 'user-a'}) {
  final partnerId = me == 'user-a' ? 'user-b' : 'user-a';
  return ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(api),
      sessionProvider.overrideWith((ref) => _FakeSession(
            api,
            ref.watch(tokenStoreProvider),
            ref,
            Session(
              user: User(id: me, username: me, displayName: me == 'user-a' ? '杰' : '媛'),
              partner: User(
                id: partnerId,
                username: partnerId,
                displayName: partnerId == 'user-b' ? '媛' : '杰',
              ),
            ),
          )),
    ],
    child: MaterialApp(theme: buildTheme(), home: home),
  );
}

void main() {
  testWidgets('签到页：第 7 天奖励固定显示 +5★，不随当天变化', (tester) async {
    final api = FakeApi('user-a')..checkinState = {'currentStreak': 1, 'lastDateKey': null, 'today': '2026-11-26'};
    await tester.pumpWidget(harness(const CheckinPage(), api));
    await tester.pumpAndSettle();
    // 第 1 天也必须显示 +5★（曾经显示 +1★）
    expect(find.text('+5★'), findsOneWidget);
    expect(find.text('+1★'), findsNothing);
  });

  testWidgets('签到页：底部提示按天数变化，不写死"7 天就满"', (tester) async {
    // 底部文案在 ListView 末尾，默认 800x600 视口不会构建到，放大后再测
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')..checkinState = {'currentStreak': 1, 'lastDateKey': null, 'today': '2026-11-26'};
    await tester.pumpWidget(harness(const CheckinPage(), api));
    await tester.pumpAndSettle();
    expect(find.textContaining('今天签完是第 2 天'), findsOneWidget);
    expect(find.text('今天签完，连续 7 天就满啦'), findsNothing);
  });

  testWidgets('物品卡用本地插画，兑换弹层显示描述', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')..itemList = [
      Item(
        id: 'hug', name: '一个拥抱', emoji: '🤗', priceStars: 4, status: 'listed',
        description: '给彼此一个认真的拥抱，不敷衍、不赶时间，把今天的小疲惫先放下。',
        coverUrl: 'hug.jpg',
      ),
    ];
    await tester.pumpWidget(harness(const ItemsPage(), api));
    await tester.pumpAndSettle();
    expect(find.byType(ItemArt), findsWidgets);
    expect(find.text('一个拥抱'), findsOneWidget);
    await tester.tap(find.text('一个拥抱'));
    await tester.pumpAndSettle();
    // 弹层是 SingleChildScrollView，描述可能在视口外，用 findsWidgets 或滚动后断言
    final desc = find.textContaining('不敷衍、不赶时间');
    if (desc.evaluate().isEmpty) {
      await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    expect(desc, findsOneWidget, reason: '弹层要显示描述');
  });

  testWidgets('物品网格在手机和宽屏上都不溢出，卡片高度随列宽变化', (tester) async {
    final api = FakeApi('user-a')
      ..itemList = [
        for (var i = 0; i < 6; i++)
          Item(
            id: 'i$i', name: '物品$i', priceStars: 4 + i, status: 'listed',
            description: '描述$i', coverUrl: 'hug.jpg',
          ),
      ];

    // 手机尺寸
    for (final size in [const Size(390, 844), const Size(1554, 1361)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(harness(const ItemsPage(), api));
      await tester.pumpAndSettle();

      // 没有 overflow 异常
      expect(tester.takeException(), isNull, reason: '尺寸 $size 不能溢出');

      // 卡片高度 = 列宽 + 文字区（86），不是固定的 210
      final cards = tester.widgetList<AppCard>(find.byType(AppCard)).toList();
      expect(cards, isNotEmpty);
      final box = tester.getSize(find.byType(AppCard).at(1));
      final colWidth = (size.width - 32 - 12) / 2;
      expect(box.height, closeTo(colWidth + 86, 2.0),
          reason: '尺寸 $size 下卡片高度应随列宽变化');
    }
  });

  testWidgets('启动恢复：未登录时从启动页离开并进入登录页，不停在「正在回家」', (tester) async {
    // 回归测试：routerProvider 的 refreshListenable 初值曾经写成 'out'，
    // 启动 loading→未登录 都是 'out'，key 不变不会通知路由，页面永远停在 /boot。
    final api = FakeApi('user-a');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(_EmptyStore()),
      ],
      child: const LoveStarsApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('正在回家…'), findsNothing, reason: '不能卡在启动页');
    expect(find.text('进入我们的小家'), findsOneWidget, reason: '未登录应进入登录页');
  });

  testWidgets('启动恢复：断网时进入离线页而不是灰屏', (tester) async {
    // 回归测试：Riverpod 的 AsyncValue.value 在 AsyncError 上会抛异常。
    // 以前离线页的 StateView 直接读 sessionProvider.value，断网启动时整页变成
    // Flutter release 模式的灰色 ErrorWidget，看起来像「卡在灰屏」。
    final api = _OfflineApi();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(_NoopStore()),
      ],
      child: const LoveStarsApp(),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '离线页不能崩（不能变成灰屏）');
    expect(find.text('网络开小差了'), findsOneWidget);
    expect(find.text('重新连接'), findsOneWidget);
    expect(find.text('退出登录'), findsOneWidget);
  });

  testWidgets('实时连接断开显示重连横幅，恢复后消失', (tester) async {
    late RealtimeService svc;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        pendingConfirmProvider.overrideWith((ref) async => []),
        inboxRedemptionsProvider.overrideWith((ref) async => []),
        realtimeProvider.overrideWith((ref) {
          svc = RealtimeService(ref);
          return svc;
        }),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        home: const AppShell(child: SizedBox.shrink(), location: '/'),
      ),
    ));
    await tester.pump();
    expect(find.text('实时连接断开，正在重连…'), findsOneWidget);

    svc.connected.value = true;
    await tester.pump();
    expect(find.text('实时连接断开，正在重连…'), findsNothing);

    svc.connected.value = false;
    await tester.pump();
    expect(find.text('实时连接断开，正在重连…'), findsOneWidget);
  });

  testWidgets('整个 App 能启动，不在 initState 里误用 ref.listen', (tester) async {
    // 这个场景曾经直接崩溃：
    // "ref.listen can only be used within the build method of a ConsumerWidget"
    await tester.pumpWidget(const ProviderScope(child: LoveStarsApp()));
    await tester.pump();
    expect(tester.takeException(), isNull, reason: '启动过程中不能抛断言');
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('登录页不再预填账号密码', (tester) async {
    await tester.pumpWidget(ProviderScope(child: MaterialApp(theme: buildTheme(), home: const LoginPage())));
    await tester.pump();
    expect(find.text('我们的小家'), findsOneWidget);
    expect(find.text('进入我们的小家'), findsOneWidget);
    final editable = tester.widgetList<EditableText>(find.byType(EditableText)).map((e) => e.controller.text).toList();
    expect(editable, everyElement(isEmpty), reason: '正式包不应把 a/a123456 写进输入框');
  });

  testWidgets('账本页渲染服务端分录，正负号与类型标签正确', (tester) async {
    final api = FakeApi('user-a')
      ..ledgerPages = [
        {
          'items': [
            {'id': '3', 'type': 'checkin', 'memo': '签到 2026-11-26', 'delta': 1, 'balanceAfter': 37, 'createdAt': '2026-11-26T00:00:00.000Z'},
            {'id': '2', 'type': 'task_escrow', 'memo': '任务托管', 'delta': -3, 'balanceAfter': 36, 'createdAt': '2026-11-25T10:00:00.000Z'},
            {'id': '1', 'type': 'opening', 'memo': '开户礼', 'delta': 20, 'balanceAfter': 39, 'createdAt': '2026-11-24T00:00:00.000Z'},
          ],
          'nextCursor': null,
        },
      ];
    await tester.pumpWidget(harness(const LedgerPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('37'), findsOneWidget, reason: '余额来自 wallet 接口');
    expect(find.text('托管中 3'), findsOneWidget);
    expect(find.text('每日签到'), findsOneWidget);
    expect(find.text('发布任务 · 托管'), findsOneWidget);
    expect(find.text('开户礼'), findsOneWidget, reason: 'memo 与标签相同时不重复显示');
    expect(find.text('+1'), findsOneWidget);
    expect(find.text('-3'), findsOneWidget);
    expect(find.text('+20'), findsOneWidget);
    // 服务端返回 UTC，界面固定按北京时间展示：16:12Z → 次日 00:12
    expect(find.text('11 月 26 日 08:00'), findsOneWidget, reason: '账本时间必须换算成北京时间');
    expect(find.text('11 月 25 日 18:00'), findsOneWidget);
    expect(find.text('没有更多了'), findsOneWidget, reason: 'nextCursor 为 null 时不显示"加载更多"');
  });

  testWidgets('账本页：UTC 凌晨记录按北京时间跨天显示', (tester) async {
    final api = FakeApi('user-a')
      ..ledgerPages = [
        {
          'items': [
            {'id': '9', 'type': 'checkin', 'memo': '签到 2026-12-22', 'delta': 1, 'balanceAfter': 21, 'createdAt': '2026-12-21T16:12:00.000Z'},
          ],
          'nextCursor': null,
        },
      ];
    await tester.pumpWidget(harness(const LedgerPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('12 月 22 日 00:12'), findsOneWidget);
    expect(find.text('12 月 21 日 16:12'), findsNothing);
  });

  testWidgets('账本页：空记录显示引导文案，不显示空白', (tester) async {
    final api = FakeApi('user-a')..ledgerPages = [];
    await tester.pumpWidget(harness(const LedgerPage(), api));
    await tester.pumpAndSettle();
    expect(find.textContaining('还没有星星记录'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('账本页：有下一页时显示"加载更多"，点击后追加', (tester) async {
    final api = FakeApi('user-a')
      ..ledgerPages = [
        {
          'items': [{'id': '2', 'type': 'opening', 'memo': null, 'delta': 20, 'balanceAfter': 20, 'createdAt': '2026-11-24T00:00:00.000Z'}],
          'nextCursor': '2',
        },
        {
          'items': [{'id': '1', 'type': 'checkin', 'memo': null, 'delta': 1, 'balanceAfter': 21, 'createdAt': '2026-11-23T00:00:00.000Z'}],
          'nextCursor': null,
        },
      ];
    await tester.pumpWidget(harness(const LedgerPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('开户礼'), findsOneWidget);
    expect(find.text('每日签到'), findsNothing);
    await tester.tap(find.text('加载更多'));
    await tester.pumpAndSettle();
    expect(find.text('每日签到'), findsOneWidget);
    expect(find.text('没有更多了'), findsOneWidget);
  });

  testWidgets('任务页：没有系统任务时显示"抽一个"，点击后显示任务', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = FakeApi('user-a');
    await tester.pumpWidget(harness(const TasksPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('抽一个'), findsOneWidget);
    await tester.tap(find.text('抽一个'));
    await tester.pumpAndSettle();

    // 先弹预览，任务还没进「我在做」
    expect(api.drawCalls, 1);
    expect(find.text('抽到一个小任务'), findsOneWidget);
    expect(find.text('陪 TA 散步十分钟'), findsOneWidget);
    expect(find.text('完成标准'), findsOneWidget);
    expect(find.text('加入我的任务'), findsOneWidget);
    expect(find.text('换一个'), findsOneWidget);
    expect(find.text('算了'), findsOneWidget);

    // 确认加入后卡片才出现
    await tester.tap(find.text('加入我的任务'));
    await tester.pumpAndSettle();
    expect(find.text('陪 TA 散步十分钟'), findsOneWidget);
    expect(find.text('+2★'), findsOneWidget);
    expect(find.text('抽一个'), findsNothing, reason: '已有任务时不能再抽');
  });

  testWidgets('抽卡：点「换一个」不会加入任务', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(harness(const TasksPage(), api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('抽一个'));
    await tester.pumpAndSettle();
    expect(find.text('抽到一个小任务'), findsOneWidget);

    // 点「换一个」：不应该调用 joinSystemTask
    await tester.tap(find.text('换一个'));
    await tester.pumpAndSettle();

    expect(api.joinCalls, 0, reason: '换一个不能触发加入');
    expect(api.drawCalls, greaterThanOrEqualTo(2), reason: '应该再抽一次');
  });

  testWidgets('任务页：已有系统任务时直接展示，不出现"抽一个"', (tester) async {
    final api = FakeApi('user-a')
      ..currentSystemTask = Task(id: 'sys-9', origin: 'system', assigneeId: 'user-a', title: '为 TA 倒一杯温水', reward: 1, status: 'assigned');
    await tester.pumpWidget(harness(const TasksPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('为 TA 倒一杯温水'), findsOneWidget);
    expect(find.text('抽一个'), findsNothing);
    expect(api.drawCalls, 0);
  });

  // ---------- v1.5.0 新增 ----------

  testWidgets('任务详情：对方提交后，确认方看到提交内容 + 确认按钮', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 我是 user-a，任务由 user-b 执行并已提交（自定义任务，我是发布人）
    final api = FakeApi('user-a')
      ..taskDetail = Task(
        id: 't1', origin: 'custom', publisherId: 'user-a', assigneeId: 'user-b',
        title: '一起看一部电影', reward: 4, status: 'submitted',
        submittedAt: DateTime(2026, 11, 28, 1, 41),
        submitNote: '看完了，很好看', submitPhotoUrl: 'http://test/x.jpg',
      );
    await tester.pumpWidget(harness(const TaskDetailPage(taskId: 't1'), api));
    await tester.pumpAndSettle();

    expect(find.text('TA 的提交'), findsOneWidget, reason: '执行人是 TA，应显示 TA 的提交');
    expect(find.text('看完了，很好看'), findsOneWidget);
    expect(find.textContaining('确认完成，给 4 星'), findsOneWidget, reason: '确认方必须有确认按钮');
  });

  testWidgets('任务详情：系统任务被对方提交后，也有确认按钮', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 系统任务没有 publisherId：曾经这里没有按钮，只能等 7 天自动确认
    final api = FakeApi('user-a')
      ..taskDetail = Task(
        id: 't2', origin: 'system', assigneeId: 'user-b',
        title: '陪 TA 散步十分钟', reward: 2, status: 'submitted',
        submittedAt: DateTime(2026, 11, 28, 1, 41),
        submitNote: '走完了',
      );
    await tester.pumpWidget(harness(const TaskDetailPage(taskId: 't2'), api));
    await tester.pumpAndSettle();

    expect(find.textContaining('确认完成，给 2 星'), findsOneWidget, reason: '系统任务的确认方也要能确认');
  });


  testWidgets('任务详情：点确认按钮先弹二次确认，不直接扣星', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..taskDetail = Task(
        id: 't9',
        origin: 'custom',
        publisherId: 'user-a',
        assigneeId: 'user-b',
        title: '洗碗',
        reward: 5,
        status: 'submitted',
      );
    await tester.pumpWidget(harness(const TaskDetailPage(taskId: 't9'), api));
    await tester.pumpAndSettle();

    // 点确认按钮
    await tester.tap(find.textContaining('确认完成，给 5 星'));
    await tester.pumpAndSettle();

    // 应该弹二次确认，还没调接口
    expect(find.textContaining('确认给 TA 5 颗星'), findsOneWidget);
    expect(api.taskActions, isEmpty, reason: '二次确认前不能扣星');

    // 点「再想想」应关闭弹层
    await tester.tap(find.text('再想想'));
    await tester.pumpAndSettle();
    expect(api.taskActions, isEmpty);

    // 再点确认按钮 → 点「确认给星」才真正调接口
    await tester.tap(find.textContaining('确认完成，给 5 星'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认给星'));
    await tester.pumpAndSettle();
    expect(api.taskActions, contains('confirm'));
  });

  testWidgets('任务详情：我自己提交的，标签是「我的提交」', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..taskDetail = Task(
        id: 't3', origin: 'custom', publisherId: 'user-b', assigneeId: 'user-a',
        title: '一起看一部电影', reward: 4, status: 'submitted',
        submittedAt: DateTime(2026, 11, 28, 1, 41),
        submitNote: 'gg',
      );
    await tester.pumpWidget(harness(const TaskDetailPage(taskId: 't3'), api));
    await tester.pumpAndSettle();

    expect(find.text('我的提交'), findsOneWidget, reason: '执行人是我，不能写死「TA 的提交」');
    expect(find.text('TA 的提交'), findsNothing);
    expect(find.textContaining('确认完成'), findsNothing, reason: '执行人不能自己确认');
    expect(find.text('已提交，等 TA 确认'), findsOneWidget);
  });

  testWidgets('任务详情：已完成显示完成详情，含确认人/时间', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..taskDetail = Task(
        id: 't4', origin: 'custom', publisherId: 'user-b', assigneeId: 'user-a',
        title: '杰宝，等下睡前要给我发晚安', reward: 1, status: 'confirmed',
        acceptedAt: DateTime(2026, 11, 27, 0, 50),
        submittedAt: DateTime(2026, 11, 27, 0, 51),
        submitNote: '111',
        confirmedAt: DateTime(2026, 11, 27, 0, 53),
        confirmedBy: 'user-b',
      );
    await tester.pumpWidget(harness(const TaskDetailPage(taskId: 't4'), api));
    await tester.pumpAndSettle();

    expect(find.text('完成详情'), findsOneWidget, reason: '归档任务要能看到完成详情');
    expect(find.text('TA 确认的'), findsOneWidget);
    expect(find.text('111'), findsOneWidget, reason: '归档也要能看到提交内容');
  });

  testWidgets('归档任务可以点开查看详情', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..doneTaskList = [
        Task(id: 'd1', origin: 'custom', publisherId: 'user-a', assigneeId: 'user-b',
            title: '已经完成的事', reward: 2, status: 'confirmed'),
      ];
    await tester.pumpWidget(harness(const TasksPage(), api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('已完成 1 个'));
    await tester.pumpAndSettle();
    expect(find.text('已经完成的事'), findsOneWidget);

    // 点进去应该触发导航（这里用 InkWell 存在性验证可点）
    final tappable = find.ancestor(of: find.text('已经完成的事'), matching: find.byType(InkWell));
    expect(tappable, findsWidgets, reason: '归档行必须可点击');
  });

  testWidgets('送星星：默认 5 颗，可切预设，带留言提交', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(harness(const GiftPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('送 5 颗星'), findsOneWidget);
    await tester.tap(find.text('10 颗'));
    await tester.pumpAndSettle();
    expect(find.text('送 10 颗星'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '买杯奶茶');
    await tester.tap(find.text('送 10 颗星'));
    await tester.pumpAndSettle();
    expect(api.giftCalls, 1);
  });

  testWidgets('送星星：超过余额时给出提示且不发请求', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a'); // 余额 37
    await tester.pumpWidget(harness(const GiftPage(), api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('自定义'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '999');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('送 999 颗星'));
    await tester.pumpAndSettle();

    expect(api.giftCalls, 0, reason: '余额不足不能发请求');
    expect(find.textContaining('送不了 999 颗'), findsOneWidget);
  });

  testWidgets('小纸条：收到的留言按时间显示', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..giftsReceived = [
        Gift(id: 'g1', fromId: 'user-b', toId: 'user-a', amount: 5,
             note: '今天辛苦啦', createdAt: DateTime(2026, 11, 28, 1, 30)),
      ];
    await tester.pumpWidget(harness(const NotesPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('收到 5 颗星'), findsOneWidget);
    expect(find.text('「今天辛苦啦」'), findsOneWidget);
    // 页面展示按北京时间：UTC 本地 DateTime(2026,11,28,1,30) 视为绝对时刻
    expect(find.text(formatMonthDayTime(DateTime(2026, 11, 28, 1, 30))), findsOneWidget);
  });

  testWidgets('小纸条：只有照片没有文字时不显示「没有留言」占位', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..giftsReceived = [
        Gift(id: 'g3', fromId: 'user-b', toId: 'user-a', amount: 3,
             photoUrl: 'http://test/gift.jpg', createdAt: DateTime.utc(2026, 11, 28, 1, 30)),
      ];
    await tester.pumpWidget(harness(const NotesPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('收到 3 颗星'), findsOneWidget);
    expect(find.text('（没有留言）'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('小纸条：模型解析保留 photoUrl，旧数据为 null', (tester) async {
    final withPhoto = Gift.fromJson({
      'id': 'g4', 'fromId': 'user-b', 'toId': 'user-a', 'amount': 2,
      'note': '晚安', 'photoUrl': 'http://39.106.134.149/media/abc.jpg',
      'createdAt': '2026-12-21T16:12:00.000Z',
    });
    expect(withPhoto.photoUrl, 'http://39.106.134.149/media/abc.jpg');
    final legacy = Gift.fromJson({
      'id': 'g5', 'fromId': 'user-b', 'toId': 'user-a', 'amount': 1,
      'note': null, 'createdAt': '2026-12-21T16:12:00.000Z',
    });
    expect(legacy.photoUrl, isNull);
  });

  testWidgets('小纸条：没有留言时显示占位，不显示空引号', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..giftsReceived = [
        Gift(id: 'g2', fromId: 'user-b', toId: 'user-a', amount: 2, createdAt: DateTime(2026, 11, 28, 1, 30)),
      ];
    await tester.pumpWidget(harness(const NotesPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('（没有留言）'), findsOneWidget);
    expect(find.text('「」'), findsNothing);
  });

  testWidgets('物品页标题是「我们的小确幸」，不是「我们的小任务」', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(harness(const ItemsPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('我们的小确幸'), findsOneWidget);
    expect(find.text('我们的小任务'), findsNothing);
  });

  testWidgets('兑换弹层显示 TA 还有 N 件未兑现', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..walletsData = {'mine': 37, 'partner': 20, 'weekGain': 0, 'partnerPending': 2}
      ..itemList = [
        Item(id: 'hug', name: '一个拥抱', emoji: '🤗', priceStars: 4, status: 'listed', coverUrl: 'hug.jpg'),
      ];
    await tester.pumpWidget(harness(const ItemsPage(), api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('一个拥抱'));
    await tester.pumpAndSettle();
    expect(find.textContaining('TA 还有 2 件没兑现'), findsOneWidget);
  });

  // ---------- 扩展功能 ----------

  testWidgets('我的页显示本周小结数字', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        sessionProvider.overrideWith((ref) => _FakeSession(
              api,
              ref.watch(tokenStoreProvider),
              ref,
              Session(
                user: User(id: 'user-a', username: 'a', displayName: '杰'),
                partner: User(id: 'user-b', username: 'b', displayName: '媛'),
              ),
            )),
        bothWalletsProvider.overrideWith((ref) async => {'mine': 20, 'partner': 30, 'weekGain': 3, 'partnerPending': 2}),
        myRedemptionsProvider.overrideWith((ref) async => <Redemption>[]),
        daysTogetherProvider.overrideWith((ref) async => 100),
        togetherSinceProvider.overrideWith((ref) async => '2026-01-01'),
      ],
      child: MaterialApp(theme: buildTheme(), home: const ProfilePage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('本周小结'), findsOneWidget);
    expect(find.text('赚了'), findsOneWidget);
    expect(find.text('花了'), findsOneWidget);
    expect(find.text('+3'), findsWidgets);
    expect(find.text('在一起 100 天啦'), findsOneWidget, reason: '里程碑应显示');
  });

  testWidgets('回忆相册：空态与照片网格', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(harness(const MemoriesPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('相册还是空的'), findsOneWidget);
  });

  testWidgets('回忆相册：显示照片网格', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..memoryList = [
        Memorial(kind: 'redemption', id: 'r1', photoUrl: 'http://test/a.jpg', title: '一个拥抱', note: '抱抱', at: DateTime(2026, 11, 20), by: 'user-b', byName: '媛'),
        Memorial(kind: 'task', id: 't1', photoUrl: 'http://test/b.jpg', title: '洗碗', at: DateTime(2026, 11, 21), by: 'user-a', byName: '杰'),
      ];
    await tester.pumpWidget(harness(const MemoriesPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('一个拥抱'), findsOneWidget);
    expect(find.text('洗碗'), findsOneWidget);
  });

  testWidgets('回忆相册：四个分类 Tab 过滤，全部分类显示来源角标', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..memoryList = [
        Memorial(kind: 'redemption', id: 'r1', photoUrl: 'http://test/a.jpg', title: '一个拥抱', note: '抱抱', at: DateTime.utc(2026, 11, 20, 16), by: 'user-b', byName: '媛'),
        Memorial(kind: 'task', id: 't1', photoUrl: 'http://test/b.jpg', title: '洗碗', content: '把碗和锅都洗干净', note: '洗好了', at: DateTime.utc(2026, 11, 21, 16), by: 'user-a', byName: '杰'),
        Memorial(kind: 'gift', id: 'g1', photoUrl: 'http://test/c.jpg', title: '杰 的小纸条', note: '今天也辛苦啦', at: DateTime.utc(2026, 11, 22, 16), by: 'user-a', byName: '杰'),
      ];
    await tester.pumpWidget(harness(const MemoriesPage(), api));
    await tester.pumpAndSettle();

    // 默认全部：三张都在；每个来源各有一个角标（Tab 里还有一个同名标签，所以是 2 个）
    expect(find.text('兑换'), findsNWidgets(2));
    expect(find.text('任务'), findsNWidgets(2));
    expect(find.text('小纸条'), findsNWidgets(2));
    expect(find.text('洗碗'), findsOneWidget);
    expect(find.text('一个拥抱'), findsOneWidget);
    expect(find.text('杰 的小纸条'), findsOneWidget);

    // 切到兑换：任务和纸条消失，且分类内不重复显示角标
    await tester.tap(find.widgetWithText(Tab, '兑换'));
    await tester.pumpAndSettle();
    expect(find.text('一个拥抱'), findsOneWidget);
    expect(find.text('洗碗'), findsNothing);
    expect(find.text('杰 的小纸条'), findsNothing);
    expect(find.text('兑换'), findsOneWidget, reason: '分类 Tab 内不再重复角标');

    // 切到任务
    await tester.tap(find.widgetWithText(Tab, '任务'));
    await tester.pumpAndSettle();
    expect(find.text('洗碗'), findsOneWidget);
    expect(find.text('一个拥抱'), findsNothing);

    // 切到小纸条
    await tester.tap(find.widgetWithText(Tab, '小纸条'));
    await tester.pumpAndSettle();
    expect(find.text('杰 的小纸条'), findsOneWidget);
    expect(find.text('洗碗'), findsNothing);
  });

  testWidgets('回忆相册：任务详情显示任务内容与附言，小纸条显示写的话，日期按北京时间', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..memoryList = [
        Memorial(kind: 'task', id: 't1', photoUrl: 'http://test/b.jpg', title: '洗碗', content: '把碗和锅都洗干净', note: '洗好了', at: DateTime.utc(2026, 11, 21, 16), by: 'user-a', byName: '杰'),
        Memorial(kind: 'gift', id: 'g1', photoUrl: 'http://test/c.jpg', title: '杰 的小纸条', note: '今天也辛苦啦', at: DateTime.utc(2026, 11, 22, 16), by: 'user-a', byName: '杰'),
      ];
    await tester.pumpWidget(harness(const MemoriesPage(), api));
    await tester.pumpAndSettle();

    // 点开任务卡片
    await tester.tap(find.text('洗碗'));
    await tester.pumpAndSettle();
    expect(find.text('任务内容'), findsOneWidget);
    expect(find.text('把碗和锅都洗干净'), findsOneWidget);
    expect(find.text('提交附言'), findsOneWidget);
    expect(find.text('「洗好了」'), findsOneWidget);
    expect(find.text('2026 年 11 月 22 日 · 杰'), findsOneWidget, reason: 'UTC 16:00 应为北京时间次日');
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // 点开小纸条卡片
    await tester.tap(find.text('杰 的小纸条'));
    await tester.pumpAndSettle();
    expect(find.text('小纸条上写的'), findsOneWidget);
    expect(find.text('「今天也辛苦啦」'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('回忆相册：各分类空状态', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(harness(const MemoriesPage(), api));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, '兑换'));
    await tester.pumpAndSettle();
    expect(find.text('还没有兑换照片'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, '任务'));
    await tester.pumpAndSettle();
    expect(find.text('还没有任务照片'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, '小纸条'));
    await tester.pumpAndSettle();
    expect(find.text('还没有带照片的小纸条'), findsOneWidget);
  });

  testWidgets('回忆相册窄屏 320 不溢出', (tester) async {
    tester.view.physicalSize = const Size(640, 2000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a')
      ..memoryList = [
        Memorial(kind: 'redemption', id: 'r1', photoUrl: 'http://test/a.jpg', title: '一个拥抱', note: '抱抱', at: DateTime(2026, 11, 20), by: 'user-b', byName: '媛'),
        Memorial(kind: 'task', id: 't1', photoUrl: 'http://test/b.jpg', title: '洗碗', at: DateTime(2026, 11, 21), by: 'user-a', byName: '杰'),
      ];
    await tester.pumpWidget(harness(const MemoriesPage(), api));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '窄屏不能溢出');
  });

  testWidgets('设置页有可点的「我们在一起」行，不再有假提醒开关', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FakeApi('user-a');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        sessionProvider.overrideWith((ref) => _FakeSession(
              api,
              ref.watch(tokenStoreProvider),
              ref,
              Session(
                user: User(id: 'user-a', username: 'a', displayName: '杰'),
                partner: User(id: 'user-b', username: 'b', displayName: '媛'),
              ),
            )),
        togetherSinceProvider.overrideWith((ref) async => '2023-06-18'),
        daysTogetherProvider.overrideWith((ref) async => 900),
      ],
      child: MaterialApp(theme: buildTheme(), home: const SettingsPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('我们在一起'), findsOneWidget);
    expect(find.textContaining('2023-06-18'), findsOneWidget);
    expect(find.byType(Switch), findsNothing, reason: '假提醒开关已删除');
  });

  testWidgets('里程碑文案只在特别的日子出现', (tester) async {
    expect(milestoneText(99), isNull);
    expect(milestoneText(100), '在一起 100 天啦');
    expect(milestoneText(200), '在一起 200 天啦');
    expect(milestoneText(365), '一周年快乐');
    expect(milestoneText(730), '在一起 2 周年啦');
    expect(milestoneText(520), '在一起 520 天啦');
    expect(milestoneText(1000), '在一起 1000 天啦');
    expect(milestoneText(42), isNull);
  });
}
