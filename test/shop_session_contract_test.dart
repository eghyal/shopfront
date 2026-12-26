import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop/core/erp.dart';
import 'package:shop/core/shop.dart';
import 'package:shop/core/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('default builds use the public ERP origin', () {
    expect(Erp.buildOrigin?.origin, 'https://pavingjoss.onrender.com');
    expect(
      Erp.configuredOrigin(' https://pavingjoss.onrender.com/ ')?.origin,
      'https://pavingjoss.onrender.com',
    );
  });

  final origin = Uri.parse('https://erp.example.test');
  const fixtureCookie = 'shop_customer_token=fixture-session';
  final transport = Dio();
  late Completer<void> verifyResponse;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    verifyResponse = Completer<void>()..complete();
    transport.interceptors.clear();
    transport.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final headers = Headers();
          Json body = {'success': true};
          final path = options.uri.path;
          if (path == '/api/shop/auth/login/verify-otp') {
            expect(options.data, {
              'challenge_id': 'challenge',
              'otp_code': '123456',
            });
            await verifyResponse.future;
            headers.add(
              'set-cookie',
              '$fixtureCookie; HttpOnly; Secure; Max-Age=600; Path=/',
            );
            body['data'] = {'id': 'canonical'};
          } else {
            expect(options.headers['Cookie'], fixtureCookie);
            if (path == '/api/shop/customer-session') {
              body['data'] = {
                'id': 'canonical',
                'auth_provider': 'APPLE',
                'company': 'ERP Fixture',
              };
            } else {
              expect(path, '/api/shop/auth/logout');
            }
          }
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              headers: headers,
              data: body,
            ),
          );
        },
      ),
    );
  });

  Future<void> signIn(Erp erp) => erp.post(
    '/api/shop/auth/login/verify-otp',
    data: {'challenge_id': 'challenge', 'otp_code': '123456'},
    acceptSession: () => true,
  );

  test(
    'flat data session restores via its own cookie and keeps the owner draft',
    () async {
      final store = await ShopStore.open(
        factory: databaseFactoryFfi,
        filename: inMemoryDatabasePath,
      );
      addTearDown(store.db.close);
      final erp = Erp(origin, transport: transport);
      await signIn(erp);

      final other = Erp(
        Uri.parse('https://other.example.test'),
        transport: transport,
      );
      await other.restore();
      expect(other.hasSession, false);

      final reopened = Erp(origin, transport: transport);
      await reopened.restore();
      expect(reopened.sessionExpiry, isNotNull);
      final shop = Shop(reopened, store);
      addTearDown(shop.dispose);
      expect(await shop.verify(), true);
      expect(shop.owner, 'customer:canonical');
      expect(shop.customer!['company'], 'ERP Fixture');
      expect(shop.customer!.containsKey('auth_provider'), false);
      await shop.setQty('sku', 4);
      await shop.logout();

      final afterLogout = Erp(origin, transport: transport);
      await afterLogout.restore();
      expect(afterLogout.hasSession, false);
      expect((await store.cart('customer:canonical')).single['qty'], 4);
      expect(await store.cart(ShopStore.guest), isEmpty);
    },
  );

  test('late OTP response cannot restore the session after logout', () async {
    verifyResponse = Completer<void>();
    final store = await ShopStore.open(
      factory: databaseFactoryFfi,
      filename: inMemoryDatabasePath,
    );
    addTearDown(store.db.close);
    final erp = Erp(origin, transport: transport);
    final shop = Shop(erp, store);
    addTearDown(shop.dispose);
    final pending = expectLater(signIn(erp), throwsA(isA<ShopError>()));
    await shop.logout();
    verifyResponse.complete();
    await pending;
    await erp.restore();
    expect(erp.hasSession, false);
    expect(shop.signedIn, false);
  });
}
