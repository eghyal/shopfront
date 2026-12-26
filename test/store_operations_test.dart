import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shop/core/erp.dart';
import 'package:shop/core/operations.dart';
import 'package:shop/core/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory directory;
  late ShopStore store;
  late String path;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('paving-shop-test-');
    path = p.join(directory.path, 'shop.db');
    store = await ShopStore.open(factory: databaseFactoryFfi, filename: path);
  });

  tearDown(() async {
    await store.db.close();
    await directory.delete(recursive: true);
  });

  test('favorites persist across restarts and are erased per owner', () async {
    await store.setFavorite('customer:1', 'a', true);
    await store.setFavorite('customer:1', 'a', true);
    await store.setFavorite('guest', 'b', true);
    await store.db.close();
    store = await ShopStore.open(factory: databaseFactoryFfi, filename: path);
    expect(await store.favorites('customer:1'), {'a'});
    await store.forget('customer:1');
    expect(await store.favorites('customer:1'), isEmpty);
    expect(await store.favorites('guest'), {'b'});
    await store.setFavorite('guest', 'b', false);
    expect(await store.favorites('guest'), isEmpty);
  });

  test(
    'guest wishlist merges once and stays isolated across accounts',
    () async {
      await store.setFavorite('guest', 'a', true);
      await store.setFavorite('guest', 'b', true);
      await store.setFavorite('customer:1', 'a', true);
      await store.activate('customer:1', 'initial');
      await store.activate('customer:2', 'later');
      expect(await store.favorites('guest'), isEmpty);
      expect(await store.favorites('customer:1'), {'a', 'b'});
      expect(await store.favorites('customer:2'), isEmpty);
    },
  );

  test('WAL persists guest draft and merge is atomic and idempotent', () async {
    final mode = await store.db.rawQuery('PRAGMA journal_mode');
    expect(mode.single.values.single, 'wal');
    await store.setQty(ShopStore.guest, 'sku', 4, 'guest');
    await store.db.close();
    store = await ShopStore.open(factory: databaseFactoryFfi, filename: path);
    expect((await store.cart(ShopStore.guest)).single['qty'], 4);
    await store.setQty('customer:a', 'sku', 7, 'a');
    expect(await store.activate('customer:a', 'merged'), true);
    expect(await store.activate('customer:a', 'second'), false);
    expect((await store.cart('customer:a')).single['qty'], 7);
    expect(await store.cart(ShopStore.guest), isEmpty);
    await store.activate('customer:b', 'second-account');
    expect(await store.cart('customer:b'), isEmpty);
    expect((await store.cart('customer:a')).single['qty'], 7);
  });

  test('migration from version 1 keeps existing cart rows', () async {
    await store.db.close();
    await databaseFactoryFfi.deleteDatabase(path);
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE cart(owner TEXT, item_id TEXT, qty INTEGER, stamp TEXT)',
          );
          await db.execute(
            'CREATE TABLE recent(item_id TEXT, viewed_at INTEGER)',
          );
          await db.insert('cart', {
            'owner': ShopStore.guest,
            'item_id': 'old',
            'qty': 9,
            'stamp': 'v1',
          });
        },
      ),
    );
    await v1.close();
    store = await ShopStore.open(factory: databaseFactoryFfi, filename: path);
    expect((await store.cart(ShopStore.guest)).single['qty'], 9);
    expect(await store.pending('customer:a', 'checkout'), isNull);
    expect(await store.proof('customer:a', 'order-1'), isNull);
  });

  test(
    'lost checkout response survives restart without resubmitting',
    () async {
      const owner = 'customer:a';
      final fixture = _ErpFixture();
      final erp = await fixture.connect();
      var ops = Operations(erp, store, () => owner);
      await store.setQty(owner, 'removed-after-commit', 2, 'original');
      await store.setQty(owner, 'edited-before-reconciliation', 3, 'original');
      final attempted = await store.cart(owner);

      final sent = await ops.submit(
        scope: 'checkout',
        path: '/api/shop/checkout',
        body: {'preview_id': 'review-1'},
        recovery: {'cart': attempted},
      );
      expect(sent.status, 'processing');
      expect(await store.pending(owner, 'checkout'), isNotNull);
      expect(fixture.posts, 1);

      await store.setQty(owner, 'edited-before-reconciliation', 4, 'edited');
      await store.db.close();
      store = await ShopStore.open(factory: databaseFactoryFfi, filename: path);
      ops = Operations(erp, store, () => owner);
      fixture.status = {
        'status': 'succeeded',
        'result': {'order_number': 'ERP-1'},
      };

      final result = await ops.check('checkout');
      expect(result?.result?['order_number'], 'ERP-1');
      expect(fixture.posts, 1);
      expect(fixture.lookups.toSet(), {fixture.keys.single});
      final rows = await store.cart(owner);
      expect(rows.single['item_id'], 'edited-before-reconciliation');
      expect(rows.single['qty'], 4);
      expect(await store.pending(owner, 'checkout'), isNull);
    },
  );

  test(
    'retries preserve key, reject changed payload and scope by owner',
    () async {
      var owner = 'customer:a';
      final fixture = _ErpFixture();
      fixture.status = {'status': 'not_found', 'retry_allowed': true};
      final ops = Operations(await fixture.connect(), store, () => owner);

      await ops.submit(
        scope: 'checkout',
        path: '/api/shop/checkout',
        body: {'preview_id': 'review-1'},
      );
      await ops.submit(
        scope: 'checkout',
        path: '/api/shop/checkout',
        body: {'preview_id': 'different'},
      );
      expect(fixture.posts, 1);
      owner = 'customer:b';
      expect(await ops.check('checkout'), isNull);
      owner = 'customer:a';

      await ops.submit(
        scope: 'checkout',
        path: '/api/shop/checkout',
        body: {'preview_id': 'review-1'},
      );
      expect(fixture.posts, 2);
      expect(fixture.keys.toSet(), hasLength(1));
    },
  );

  test('upload receipt is durable until confirmation succeeds', () async {
    const owner = 'customer:a';
    final fixture = _ErpFixture()..direct = {'proof_id': 'private-proof'};
    final ops = Operations(await fixture.connect(), store, () => owner);
    final uploaded = await ops.submit(
      scope: 'proof:ERP-1',
      path: '/api/shop/orders/ERP-1/proofs',
      body: {'content_base64': 'test'},
    );
    expect(uploaded.status, 'succeeded');
    expect(await store.proof(owner, 'ERP-1'), 'private-proof');
    expect(await store.proof('customer:b', 'ERP-1'), isNull);
    fixture.direct = {'accepted': true};
    final confirmed = await ops.submit(
      scope: 'payment:ERP-1',
      path: '/api/shop/orders/ERP-1/confirm-payment',
      body: {'proof_id': 'private-proof'},
    );
    expect(confirmed.status, 'succeeded');
    expect(await store.proof(owner, 'ERP-1'), isNull);
  });

  test('concurrent taps produce a single outbound operation', () async {
    final fixture = _ErpFixture()..hold = Completer<void>();
    final ops = Operations(await fixture.connect(), store, () => 'customer:a');
    final first = ops.submit(
      scope: 'checkout',
      path: '/api/shop/checkout',
      body: {'preview_id': 'same'},
    );
    await expectLater(
      ops.submit(
        scope: 'checkout',
        path: '/api/shop/checkout',
        body: {'preview_id': 'same'},
      ),
      throwsA(isA<ShopError>()),
    );
    fixture.hold!.complete();
    await first;
    expect(fixture.posts, 1);
  });
}

class _ErpFixture {
  Json status = {'status': 'processing'};
  Json? direct;
  int posts = 0;
  final keys = <String>[], lookups = <String>[];
  Completer<void>? hold;

  Future<Erp> connect() async {
    FlutterSecureStorage.setMockInitialValues({
      'erp-session:https://erp.example.test': 'test-session',
    });
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          expect(options.headers['Cookie'], 'shop_customer_token=test-session');
          if (options.method == 'POST') {
            posts++;
            keys.add(options.headers['Idempotency-Key'] as String);
            if (hold != null) await hold!.future;
            if (direct case final body?) {
              handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: body),
              );
            } else {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.receiveTimeout,
                ),
              );
            }
          } else {
            lookups.add(options.uri.pathSegments.last);
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: status),
            );
          }
        },
      ),
    );
    final erp = Erp(Uri.parse('https://erp.example.test'), transport: dio);
    await erp.restore();
    return erp;
  }
}
