import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_stars/core/theme/app_theme.dart';
import 'package:love_stars/core/theme/tokens.dart';
import 'package:love_stars/data/models/models.dart';
import 'package:love_stars/data/models/paged_result.dart';
import 'package:love_stars/data/providers/providers.dart';
import 'package:love_stars/features/items/items_page.dart';

class _EmptyPagedRedemptions extends PagedRedemptionsNotifier {
  @override
  Future<PagedResult<Redemption>> build(String scope) async =>
      const PagedResult<Redemption>(items: [], nextCursor: null, total: 0);
}

void main() {
  Widget buildItems(Size size) {
    return ProviderScope(
      overrides: [
        walletProvider.overrideWith(
          (ref) async => const Wallet(balance: 99999, escrowed: 0),
        ),
        inboxRedemptionsProvider.overrideWith((ref) async => <Redemption>[]),
        myRedemptionsProvider.overrideWith((ref) async => <Redemption>[]),
        pagedRedemptionsProvider.overrideWith(_EmptyPagedRedemptions.new),
        itemsProvider.overrideWith(
          (ref) async => [
            const Item(
              id: 'i1',
              name: '一个名字非常非常长的物品用来测试省略',
              priceStars: 999,
              status: 'listed',
            ),
            const Item(id: 'i2', name: '奶茶', priceStars: 15, status: 'listed'),
          ],
        ),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: MediaQuery(
              data: MediaQueryData(size: size),
              child: const ItemsPage(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('物品页窄屏 320 不溢出', (tester) async {
    tester.view.physicalSize = const Size(640, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildItems(const Size(320, 1200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('物品页宽屏 600 不溢出', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildItems(const Size(600, 1200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
