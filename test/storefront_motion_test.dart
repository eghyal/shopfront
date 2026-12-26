import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shop/core/erp.dart';
import 'package:shop/core/shop.dart';
import 'package:shop/core/store.dart';
import 'package:shop/core/ui.dart';
import 'package:shop/features/catalog/catalog_page.dart';
import 'package:shop/main.dart';
import 'package:shop/features/cart/cart_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Plus Jakarta Sans');
    for (final weight in [400, 600, 700, 800]) {
      font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await font.load();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
      await loader.load();
    }
  });
  testWidgets('search field scales and skips motion with large type', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: shopTheme(),
        home: MediaQuery(
          data: const MediaQueryData(
            disableAnimations: true,
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ListView(children: [SearchField(controller: controller)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
  });
  testWidgets(
    'shop tabs retain query and animate a product into its detail view',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = (await tester.runAsync(
        () => ShopStore.open(
          factory: databaseFactoryFfiNoIsolate,
          filename: inMemoryDatabasePath,
        ),
      ))!;
      addTearDown(db.db.close);
      final rows = [
        for (final (i, name) in [
          'Paving Bata',
          'Paving Hexagon',
          'Kanstin',
          'U-Ditch',
        ].indexed)
          {
            'id': 'PJ-$i',
            'name': name,
            'uom': 'buah',
            'unit_price': 2500,
            'available_qty': 300,
            'image_url': '/item-$i.webp',
          },
      ];
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final listing = options.path.endsWith('/products');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': listing ? rows : rows.first,
                  'categories': ['Paving', 'Kanstin', 'Saluran air'],
                },
              ),
            );
          },
        ),
      );
      final shop = Shop(
        Erp(Uri.parse('https://erp.example.test'), transport: dio),
        db,
      );
      addTearDown(shop.dispose);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final context = tester.element(find.byType(ScaffoldMessenger));
      await tester.runAsync(
        () => Future.wait([
          for (final asset in [
            'assets/brand/paving_mark.png',
            'assets/brand/paving-hex.webp',
            'assets/brand/paving-single-640.webp',
          ])
            precacheImage(AssetImage(asset), context),
        ]),
      );
      await tester.pumpWidget(ShopApp(shop: shop, start: false));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ShopHome),
        matchesGoldenFile('goldens/storefront.png'),
      );
      await tester.dragFrom(const Offset(180, 400), const Offset(0, -490));
      await tester.pumpAndSettle();
      expect(find.text('Paving Hexagon').hitTestable(), findsOneWidget);
      expect(shop.cart, isEmpty);
      await tester.dragFrom(const Offset(280, 400), const Offset(-195, 0));
      await tester.pumpAndSettle();
      expect(shop.isFavorite('PJ-1'), isTrue);
      await tester.dragFrom(const Offset(280, 400), const Offset(-195, 0));
      await tester.pumpAndSettle();
      expect(shop.isFavorite('PJ-1'), isTrue);
      await tester.tap(find.byTooltip('Hapus dari favorit').hitTestable());
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(180, 400), const Offset(0, 500));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(65, 400), const Offset(195, 0));
      await tester.pumpAndSettle();
      expect(shop.cart.single['item_id'], 'PJ-0');
      expect(shop.cart.single['qty'], 1);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CartIcon).hitTestable());
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(CartPage)).width, lessThan(390));
      await expectLater(
        find.byType(Navigator),
        matchesGoldenFile('goldens/cart-panel.png'),
      );
      await tester.tapAt(const Offset(8, 380));
      await tester.pumpAndSettle();
      expect(find.byType(CartPage), findsNothing);
      await tester.tap(find.byTooltip('Simpan sebagai favorit').hitTestable());
      await tester.pumpAndSettle();
      expect(shop.isFavorite('PJ-0'), isTrue);
      expect(find.byTooltip('Hapus dari favorit'), findsOneWidget);
      expect(find.text('Detail produk'), findsNothing);
      await tester.tap(find.byTooltip('Wishlist'));
      await tester.pumpAndSettle();
      expect(find.text('Paving Bata'), findsOneWidget);
      expect(find.text('Paving Hexagon'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Katalog'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ShopHome),
        matchesGoldenFile('goldens/catalog.png'),
      );
      await tester.tap(find.byTooltip('Tampilan daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Belum dinilai'), findsWidgets);
      await expectLater(
        find.byType(ShopHome),
        matchesGoldenFile('goldens/list.png'),
      );
      await tester.tap(find.byTooltip('Tampilan grid'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bata');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Bata'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hanya favorit'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Terapkan'));
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(find.text('Paving Hexagon'), findsNothing);
      await tester.tap(find.text('Paving Bata'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Hero), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Detail produk'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Bata'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
