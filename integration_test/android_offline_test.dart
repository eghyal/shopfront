import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:shop/core/erp.dart';
import 'package:shop/core/shop.dart';
import 'package:shop/core/store.dart';
import 'package:shop/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android retains a guest draft after reopening SQLite offline', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp(
      'shop-integration-',
    );
    final path = p.join(directory.path, 'offline.db');
    var store = await ShopStore.open(filename: path);
    await store.setQty(ShopStore.guest, 'integration-sku', 10, 'test');
    await store.db.close();
    store = await ShopStore.open(filename: path);
    addTearDown(() async {
      await store.db.close();
      await directory.delete(recursive: true);
    });
    final shop = Shop(Erp(null), store);
    await shop.refreshCart();
    Future<void> openDraft() async {
      await tester.pumpWidget(ShopApp(shop: shop, start: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Keranjang, 1 jenis produk'));
      await tester.pumpAndSettle();
      expect(find.text('Produk integration-sku'), findsOneWidget);
      expect(find.text('Katalog belum terverifikasi.'), findsOneWidget);
    }

    if (kProfileMode) {
      await binding.watchPerformance(
        openDraft,
        reportKey: 'offline_guest_cart',
      );
    } else {
      await openDraft();
    }
    expect(shop.signedIn, isFalse);
  });
}
