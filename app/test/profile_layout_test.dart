import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_stars/core/couple.dart';
import 'package:love_stars/core/network/api_client.dart';
import 'package:love_stars/core/storage/token_store.dart';
import 'package:love_stars/core/theme/app_theme.dart';
import 'package:love_stars/core/theme/tokens.dart';
import 'package:love_stars/data/models/models.dart';
import 'package:love_stars/data/models/paged_result.dart';
import 'package:love_stars/data/providers/providers.dart';
import 'package:love_stars/features/profile/profile_page.dart';

class _EmptyPagedRedemptions extends PagedRedemptionsNotifier {
  @override
  Future<PagedResult<Redemption>> build(String scope) async =>
      const PagedResult<Redemption>(items: [], nextCursor: null, total: 0);
}

class _NoopStore extends TokenStore {
  @override
  Future<String?> read() async => 'test-token';
  @override
  Future<void> write(String token) async {}
  @override
  Future<void> clear() async {}
}

class _FakeSession extends SessionNotifier {
  _FakeSession(Ref ref)
      : super(ApiClient(baseUrl: 'http://localhost', tokenStore: _NoopStore()),
            _NoopStore(), ref) {
    state = AsyncValue.data(const Session(
      user: User(id: 'user-a', username: 'a', displayName: '杰'),
      partner: User(id: 'user-b', username: 'b', displayName: '媛'),
    ));
  }
}

void main() {
  Widget buildProfile(Size size) {
    return ProviderScope(
      overrides: [
        sessionProvider.overrideWith((ref) => _FakeSession(ref)),
        bothWalletsProvider.overrideWith(
          (ref) async => {'mine': 999999, 'partner': 999999, 'weekGain': 999},
        ),
        myRedemptionsProvider.overrideWith((ref) async => <Redemption>[]),
        pagedRedemptionsProvider.overrideWith(_EmptyPagedRedemptions.new),
        daysTogetherProvider.overrideWith((ref) async => 9999),
        togetherSinceProvider.overrideWith((ref) async => '2000-01-01'),
        weeklySummaryProvider.overrideWith((ref) async => {
          'weekStart': '2026-11-23',
          'earned': 12,
          'spent': 4,
          'tasksDone': 3,
          'redemptions': 1,
          'pendingInbox': 2,
        }),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: MediaQuery(
              data: MediaQueryData(size: size),
              child: const ProfilePage(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('我的页窄屏 320 不溢出', (tester) async {
    tester.view.physicalSize = const Size(640, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildProfile(const Size(320, 1200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('我的页宽屏 600 不溢出', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildProfile(const Size(600, 1200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
