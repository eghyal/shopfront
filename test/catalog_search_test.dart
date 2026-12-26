import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shop/core/erp.dart';
import 'package:shop/core/shop.dart';
import 'package:shop/core/store.dart';
import 'package:shop/core/ui.dart';
import 'package:shop/features/catalog/catalog_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('debounced catalog ignores an older response that arrives last', (
    tester,
  ) async {
    sqfliteFfiInit();
    final db = (await tester.runAsync(
      () => ShopStore.open(
        factory: databaseFactoryFfi,
        filename: inMemoryDatabasePath,
      ),
    ))!;
    addTearDown(db.db.close);

    final old = Completer<void>();
    final queries = <String>[];
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          final q = request.queryParameters['q'] as String? ?? '';
          queries.add(q);
          if (q == 'lama') await old.future;
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'data': q.isEmpty
                    ? []
                    : [
                        {
                          'id': q,
                          'name': 'SKU $q',
                          'uom': 'buah',
                          'moq': 1,
                          'unit_price': 1234,
                          'available_qty': 20,
                        },
                      ],
                'categories': ['Paving'],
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
    final search = TextEditingController();
    addTearDown(search.dispose);
    await tester.pumpWidget(
      ShopScope(
        shop: shop,
        child: MaterialApp(
          theme: shopTheme(),
          home: Scaffold(body: CatalogPage(search: search)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lama');
    await tester.pump(const Duration(milliseconds: 299));
    expect(queries, isNot(contains('lama')));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(queries, contains('lama'));
    await tester.enterText(find.byType(TextField), 'baru');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('SKU baru'), findsOneWidget);
    old.complete();
    await tester.pumpAndSettle();
    expect(find.text('SKU baru'), findsOneWidget);
    expect(find.text('SKU lama'), findsNothing);
  });
}
