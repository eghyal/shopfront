import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shop/core/erp.dart';
import 'package:shop/core/shop.dart';
import 'package:shop/core/store.dart';
import 'package:shop/core/ui.dart';
import 'package:shop/features/cart/cart_page.dart';
import 'package:shop/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Shopfront stays light when Android switches to dark', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    final store = (await tester.runAsync(
      () => ShopStore.open(
        factory: databaseFactoryFfiNoIsolate,
        filename: inMemoryDatabasePath,
      ),
    ))!;
    addTearDown(store.db.close);
    final shop = Shop(Erp(null), store);
    addTearDown(shop.dispose);
    await tester.pumpWidget(ShopApp(shop: shop, start: false));

    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    final home = tester.element(find.byType(ShopHome));
    expect(Theme.of(home).brightness, Brightness.light);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).darkTheme,
      isNull,
    );
  });

  testWidgets(
    'cart explains browser checkout and keeps rows after launch failure',
    (tester) async {
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      const message = 'Toko belum bisa dibuka. Coba lagi setelah browser siap.';
      final messenger = tester.binding.defaultBinaryMessenger;
      final urls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'launch') {
          urls.add(call.arguments['url'] as String);
          return false;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      sqfliteFfiInit();
      final store = (await tester.runAsync(
        () => ShopStore.open(
          factory: databaseFactoryFfiNoIsolate,
          filename: inMemoryDatabasePath,
        ),
      ))!;
      addTearDown(store.db.close);
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) => handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'id': 'A',
                'name': 'Produk A',
                'uom': 'buah',
                'moq': 1,
                'unit_price': 125000,
                'available_qty': 200,
              },
            ),
          ),
        ),
      );
      final shop = Shop(
        Erp(Uri.parse('https://erp.example.test'), transport: dio),
        store,
      );
      addTearDown(shop.dispose);
      await tester.runAsync(() => shop.setQty('A', 12));
      await tester.pumpWidget(
        ShopScope(
          shop: shop,
          child: MaterialApp(
            theme: shopTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const CartPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final qtyField = find.byType(TextField);
      await tester.ensureVisible(qtyField);
      await tester.pumpAndSettle();
      expect(qtyField.hitTestable(), findsOneWidget);
      await tester.enterText(qtyField, '13');
      await tester.pumpAndSettle();
      final rows = await tester.runAsync(() => store.cart(shop.owner));
      expect(rows?.single['qty'], 13);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Pilih produk kembali di browser'),
        findsOneWidget,
      );
      final action = find.widgetWithText(TextButton, 'Buka toko di browser');
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(urls, ['https://erp.example.test/shop']);
      expect(find.text(message), findsOneWidget);
      expect(shop.cart.single['qty'], 13);
      ScaffoldMessenger.of(tester.element(find.byType(CartPage)))
          .removeCurrentSnackBar();
      final row = find.byTooltip('Hapus produk');
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.drag(row, const Offset(-285, 0));
      await tester.pumpAndSettle();
      expect(shop.cart, isEmpty);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(shop.cart.single['qty'], 13);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(390, 844), 1.0),
    (const Size(720, 320), 2.0),
  ]) {
    testWidgets('action bar leaves room for editable contents at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var submitted = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: shopTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            appBar: AppBar(title: const Text('Keranjang')),
            body: ListView(children: const [TextField()]),
            bottomNavigationBar: ActionBar(
              child: PrimaryAction('Tinjau pesanan', () => submitted = true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(ListView)).height, greaterThan(0));
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      final action = find.widgetWithText(FilledButton, 'Tinjau pesanan');
      await tester.ensureVisible(action);
      await tester.tap(action);
      expect(submitted, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
