import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/token_store.dart';
import '../models/models.dart';
import '../models/paged_result.dart';

/// 后端地址
///
/// 默认指向云服务器 —— 这样 `flutter build apk` 不带参数也能直接装机使用，
/// 不依赖电脑开机、不要求手机和电脑同 WiFi。
///
/// 需要指向别处时用 --dart-define 覆盖：
///   flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1   （本地后端）
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.100:3000/api/v1 （局域网真机）
const kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://39.106.134.149/api/v1',
);

final tokenStoreProvider = Provider((ref) => TokenStore());

/// 401 回调：不能在 apiClientProvider 内部直接 watch/read sessionProvider，
/// 那会形成 apiClientProvider ↔ sessionProvider 的循环引用。
/// 用一个可变的回调登记处，由 sessionProvider 在创建时填入。
final _onUnauthorized = ValueNotifier<void Function()?>(null);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: kApiBaseUrl,
    tokenStore: ref.watch(tokenStoreProvider),
    onUnauthorized: () => _onUnauthorized.value?.call(),
  );
});

// ---------- 会话 ----------
class Session {
  final User? user;
  final User? partner;
  const Session({this.user, this.partner});
  bool get isLoggedIn => user != null;
}

class SessionNotifier extends StateNotifier<AsyncValue<Session>> {
  final ApiClient api;
  final TokenStore tokens;
  final Ref ref;

  /// 是否正在启动恢复会话（用于区分「启动加载」和「登录提交中」）
  bool restoring = true;

  /// 启动恢复会话时因网络/服务端错误失败（区别于登录失败，不能把人送去离线页）
  bool startupFailed = false;

  SessionNotifier(this.api, this.tokens, this.ref)
      : super(const AsyncValue.loading());

  /// 登录态变化时，把所有跟账号相关的缓存全部作废
  ///
  /// 这是切换账号能生效的关键：如果不 invalidate，
  /// wallet / tasks / items / redemptions 会一直返回上一个账号的缓存。
  void _invalidateAll() {
    ref.invalidate(walletProvider);
    ref.invalidate(bothWalletsProvider);
    ref.invalidate(checkInStateProvider);
    ref.invalidate(tasksProvider);
    ref.invalidate(doneTasksProvider);
    ref.invalidate(pendingConfirmProvider);
    ref.invalidate(itemsProvider);
    ref.invalidate(myRedemptionsProvider);
    ref.invalidate(inboxRedemptionsProvider);
    ref.invalidate(fulfilledRedemptionsProvider);
    ref.invalidate(pagedRedemptionsProvider);
    ref.invalidate(redemptionByIdProvider);
    ref.invalidate(weeklySummaryProvider);
    ref.invalidate(memoriesProvider);
    ref.invalidate(ledgerPageProvider);
    ref.invalidate(systemTaskProvider);
    ref.invalidate(taskByIdProvider);
    ref.invalidate(giftsSentProvider);
    ref.invalidate(giftsReceivedProvider);
  }

  void expireSession() {
    if (state.valueOrNull?.isLoggedIn != true) return;
    _invalidateAll();
    state = const AsyncValue.data(Session());
  }

  /// 启动恢复会话。
  ///
  /// - 没有 token：直接进入未登录态（路由去登录页）；
  /// - /me 返回 401 / 令牌过期：清除 token，进入未登录态；
  /// - 网络错误 / 服务端 5xx：保留 token，进入 error 态，由路由展示离线重试页。
  Future<void> bootstrap() async {
    restoring = true;
    startupFailed = false;
    state = const AsyncValue.loading();
    try {
      final token = await tokens.read();
      if (token == null) {
        state = const AsyncValue.data(Session());
        return;
      }
      try {
        final j = await api.me();
        state = AsyncValue.data(Session(
          user: User.fromJson(j['user'] as Map<String, dynamic>),
          partner: User.fromJson(j['partner'] as Map<String, dynamic>),
        ));
      } on ApiException catch (e, st) {
        final unauthorized = e.statusCode == 401 ||
            e.code == 'AUTH_REQUIRED' ||
            e.code == 'AUTH_TOKEN_EXPIRED';
        if (unauthorized) {
          await tokens.clear();
          state = const AsyncValue.data(Session());
        } else {
          // 网络/服务端错误：不清 token，展示离线重试页
          startupFailed = true;
          state = AsyncValue.error(e, st);
        }
      } catch (e, st) {
        startupFailed = true;
        state = AsyncValue.error(e, st);
      }
    } catch (e, st) {
      startupFailed = true;
      state = AsyncValue.error(e, st);
    } finally {
      restoring = false;
    }
  }

  Future<void> login(String username, String password) async {
    restoring = false;
    startupFailed = false;
    state = const AsyncValue.loading();
    try {
      final j = await api.login(username, password);
      await tokens.write(j['accessToken'] as String);

      // 先清缓存，再写新会话 —— 顺序很重要，
      // 否则新 session 会让 provider 用旧 token 重新请求一次
      _invalidateAll();

      state = AsyncValue.data(Session(
        user: User.fromJson(j['user'] as Map<String, dynamic>),
        partner: User.fromJson(j['partner'] as Map<String, dynamic>),
      ));

      // session 落定后再失效一次，确保新 token 生效
      _invalidateAll();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> logout() async {
    restoring = false;
    await tokens.clear();
    _invalidateAll();
    state = const AsyncValue.data(Session());
  }
}

final sessionProvider = StateNotifierProvider<SessionNotifier, AsyncValue<Session>>((ref) {
  final notifier = SessionNotifier(ref.watch(apiClientProvider), ref.watch(tokenStoreProvider), ref);
  _onUnauthorized.value = notifier.expireSession;
  ref.onDispose(() {
    if (_onUnauthorized.value == notifier.expireSession) _onUnauthorized.value = null;
  });
  return notifier;
});

// ---------- 钱包 ----------
final walletProvider = FutureProvider<Wallet>((ref) async {
  return ref.watch(apiClientProvider).wallet();
});

/// 双方余额（首页对比用）
final bothWalletsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(apiClientProvider).wallets();
});

// ---------- 签到 ----------
final checkInStateProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(apiClientProvider).checkInState();
});

// ---------- 任务 ----------
final tasksProvider = FutureProvider.family<List<Task>, String>((ref, scope) async {
  return ref.watch(apiClientProvider).tasks(scope: scope);
});

/// 分页列表的通用异步 Notifier：首屏取第一页，loadMore 追加下一页。
abstract class PagedListNotifier<T> extends AsyncNotifier<PagedResult<T>> {
  bool _loadingMore = false;

  Future<PagedResult<T>> fetch({String? cursor});

  @override
  Future<PagedResult<T>> build() => fetch();

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (_loadingMore || current == null || current.nextCursor == null || state.isLoading) return;
    _loadingMore = true;
    try {
      final next = await fetch(cursor: current.nextCursor);
      // 如果加载期间被 invalidate（state 变了），丢弃旧结果
      final latest = state.valueOrNull;
      if (latest == null || latest.nextCursor != current.nextCursor) return;
      state = AsyncData(current.append(next));
    } catch (_) {
      // 加载更多失败时保留已有列表，用户可再点一次
    } finally {
      _loadingMore = false;
    }
  }
}

/// 已完成任务：可能无限增长，服务端分页返回 {items,nextCursor,total}
class DoneTasksNotifier extends PagedListNotifier<Task> {
  @override
  Future<PagedResult<Task>> fetch({String? cursor}) =>
      ref.read(apiClientProvider).doneTasks(cursor: cursor);
}

final doneTasksProvider =
    AsyncNotifierProvider<DoneTasksNotifier, PagedResult<Task>>(
  DoneTasksNotifier.new,
);

/// 任务详情：autoDispose，离开页面即销毁。
///
/// 之前是普通 family，取过一次就永久缓存 —— 对方提交后你再点进详情，
/// 看到的还是「进行中」，没有提交内容也没有确认按钮（iOS 长期挂后台尤其明显）。
final taskByIdProvider = FutureProvider.autoDispose.family<Task?, String>((ref, id) async {
  return ref.watch(apiClientProvider).taskById(id);
});

final systemTaskProvider = FutureProvider<Task?>((ref) async {
  return ref.watch(apiClientProvider).systemTask();
});

class LedgerPageData {
  final List<Map<String, dynamic>> items;
  final String? nextCursor;
  const LedgerPageData(this.items, this.nextCursor);
}

final ledgerPageProvider = FutureProvider.family<LedgerPageData, String?>((ref, cursor) async {
  final j = await ref.watch(apiClientProvider).ledger(cursor: cursor);
  return LedgerPageData(
    (j['items'] as List<dynamic>).map((e) => e as Map<String, dynamic>).toList(),
    j['nextCursor'] as String?,
  );
});

final pendingConfirmProvider = FutureProvider<List<Task>>((ref) async {
  return ref.watch(apiClientProvider).pendingConfirm();
});

// ---------- 物品 ----------
final itemsProvider = FutureProvider<List<Item>>((ref) async {
  return ref.watch(apiClientProvider).items();
});

// ---------- 送星星 / 小纸条 ----------
final giftsSentProvider = FutureProvider.autoDispose<List<Gift>>((ref) async {
  return ref.watch(apiClientProvider).gifts(scope: 'sent');
});

final giftsReceivedProvider = FutureProvider.autoDispose<List<Gift>>((ref) async {
  return ref.watch(apiClientProvider).gifts(scope: 'received');
});

// ---------- 兑换 ----------
final myRedemptionsProvider = FutureProvider<List<Redemption>>((ref) async {
  return ref.watch(apiClientProvider).redemptions(scope: 'mine');
});

final inboxRedemptionsProvider = FutureProvider<List<Redemption>>((ref) async {
  return ref.watch(apiClientProvider).redemptions(scope: 'inbox');
});

/// 兑现方视角：我已经兑现过的记录
final fulfilledRedemptionsProvider = FutureProvider<List<Redemption>>((ref) async {
  return ref.watch(apiClientProvider).redemptions(scope: 'fulfilled');
});

/// 兑换记录分页（mine / fulfilled）；inbox 仍用全量 provider 供计数。
class PagedRedemptionsNotifier
    extends FamilyAsyncNotifier<PagedResult<Redemption>, String> {
  bool _loadingMore = false;

  @override
  Future<PagedResult<Redemption>> build(String scope) =>
      ref.read(apiClientProvider).pagedRedemptions(scope: scope);

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (_loadingMore || current == null || current.nextCursor == null || state.isLoading) return;
    _loadingMore = true;
    try {
      final next = await ref
          .read(apiClientProvider)
          .pagedRedemptions(scope: arg, cursor: current.nextCursor);
      final latest = state.valueOrNull;
      if (latest == null || latest.nextCursor != current.nextCursor) return;
      state = AsyncData(current.append(next));
    } catch (_) {
      // 加载更多失败时保留已有列表，用户可再点一次
    } finally {
      _loadingMore = false;
    }
  }
}

final pagedRedemptionsProvider =
    AsyncNotifierProvider.family<PagedRedemptionsNotifier, PagedResult<Redemption>, String>(
  PagedRedemptionsNotifier.new,
);

/// 单条兑换详情：深链/刷新时也能拿到；离开页面即销毁
final redemptionByIdProvider =
    FutureProvider.autoDispose.family<Redemption, String>((ref, id) async {
  return ref.watch(apiClientProvider).redemptionById(id);
});

// ---------- 扩展功能：本周小结 / 回忆相册 ----------
final weeklySummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(apiClientProvider).weeklySummary();
});

final memoriesProvider = FutureProvider.autoDispose<List<Memorial>>((ref) async {
  return ref.watch(apiClientProvider).memories(limit: 200);
});
