import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shop/core/erp.dart';
import 'package:shop/core/shop.dart';
import 'package:shop/core/store.dart';
import 'package:shop/core/ui.dart';
import 'package:shop/features/catalog/reviews.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('customer can publish and update a rating with a comment', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      'erp-session:https://erp.example.test': 'fixture',
    });
    final db = (await tester.runAsync(
      () => ShopStore.open(
        factory: databaseFactoryFfiNoIsolate,
        filename: inMemoryDatabasePath,
      ),
    ))!;
    addTearDown(db.db.close);
    final dio = Dio();
    final history = <Json>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.headers['Cookie'], 'shop_customer_token=fixture');
          expect(options.uri.path, '/api/shop/products/sku/reviews');
          if (options.method == 'POST') history.add(object(options.data));
          final mine = history.lastOrNull;
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{
                'data': [?mine],
                'summary': <String, dynamic>{
                  'rating': mine?['rating'],
                  'review_count': mine == null ? 0 : 1,
                },
                'mine': mine,
              },
            ),
          );
        },
      ),
    );
    final erp = Erp(Uri.parse('https://erp.example.test'), transport: dio);
    await erp.restore();
    final shop = Shop(erp, db)..customer = {'id': 'buyer'};
    addTearDown(shop.dispose);
    await tester.pumpWidget(
      ShopScope(
        shop: shop,
        child: MaterialApp(
          theme: shopTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductReviews(id: 'sku', login: () async => false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('4 bintang'));
    await tester.enterText(find.byType(TextField), 'Rapi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    expect(history.single, {'rating': 4, 'comment': 'Rapi'});
    await tester.tap(find.byTooltip('5 bintang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perbarui ulasan'));
    await tester.pumpAndSettle();
    expect(history.last['rating'], 5);
    expect(find.textContaining('5.0 / 5'), findsOneWidget);
  });
}
