import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'erp.dart';

class ShopStore {
  ShopStore(this.db);
  final Database db;
  static const guest = 'guest';

  static Future<ShopStore> open({
    DatabaseFactory? factory,
    String? filename,
    String namespace = 'offline',
  }) async {
    final driver = factory ?? databaseFactory;
    final db = await driver.openDatabase(
      filename ??
          p.join(await driver.getDatabasesPath(), 'paving_shop_$namespace.db'),
      options: OpenDatabaseOptions(
        version: 4,
        onConfigure: (db) async {
          await db.rawQuery('PRAGMA journal_mode = WAL');
          await db.execute('PRAGMA synchronous = FULL');
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''CREATE TABLE cart (
            owner TEXT NOT NULL, item_id TEXT NOT NULL,
            qty INTEGER NOT NULL CHECK(qty > 0), stamp TEXT NOT NULL,
            PRIMARY KEY(owner, item_id)
          )''');
          await db.execute('''CREATE TABLE recent (
            item_id TEXT PRIMARY KEY, viewed_at INTEGER NOT NULL
          )''');
          await _createOperations(db);
          await _createProofs(db);
          await _createFavorites(db);
        },
        onUpgrade: (db, old, next) async {
          if (old < 2) await _createOperations(db);
          if (old < 3) await _createProofs(db);
          if (old < 4) await _createFavorites(db);
        },
      ),
    );
    return ShopStore(db);
  }

  static Future<void> _createOperations(Database db) async {
    await db.execute('''CREATE TABLE operation (
      operation_id TEXT PRIMARY KEY, owner TEXT NOT NULL, scope TEXT NOT NULL,
      fingerprint TEXT NOT NULL, recovery TEXT NOT NULL, created_at INTEGER NOT NULL,
      UNIQUE(owner, scope)
    )''');
    await db.execute('''CREATE TABLE rfq_reference (
      owner TEXT NOT NULL, quotation_number TEXT NOT NULL, created_at INTEGER NOT NULL,
      PRIMARY KEY(owner, quotation_number)
    )''');
  }

  static Future<void> _createProofs(Database db) => db.execute("""
    CREATE TABLE proof_reference (
      owner TEXT NOT NULL, order_number TEXT NOT NULL, proof_id TEXT NOT NULL,
      PRIMARY KEY(owner, order_number)
    )
  """);

  Future<String?> proof(String owner, String order) async {
    final rows = await db.query(
      'proof_reference',
      where: 'owner = ? AND order_number = ?',
      whereArgs: [owner, order],
      limit: 1,
    );
    return rows.firstOrNull?['proof_id'] as String?;
  }

  static Future<void> _createFavorites(Database db) => db.execute(
    'CREATE TABLE favorite (owner TEXT NOT NULL, item_id TEXT NOT NULL, PRIMARY KEY(owner,item_id))',
  );

  Future<Set<String>> favorites(String owner) async {
    final rows = await db.query(
      'favorite',
      columns: ['item_id'],
      where: 'owner = ?',
      whereArgs: [owner],
    );
    return rows.map((row) => row['item_id'] as String).toSet();
  }

  Future<void> setFavorite(String owner, String id, bool enabled) async {
    if (enabled) {
      await db.insert('favorite', {
        'owner': owner,
        'item_id': id,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete(
        'favorite',
        where: 'owner = ? AND item_id = ?',
        whereArgs: [owner, id],
      );
    }
  }

  Future<List<Json>> cart(String owner) => db.query(
    'cart',
    where: 'owner = ?',
    whereArgs: [owner],
    orderBy: 'rowid',
  );

  Future<void> setQty(String owner, String item, int? qty, String stamp) =>
      db.transaction((txn) async {
        if (qty == null) {
          await txn.delete(
            'cart',
            where: 'owner = ? AND item_id = ?',
            whereArgs: [owner, item],
          );
        } else {
          await txn.insert('cart', {
            'owner': owner,
            'item_id': item,
            'qty': qty,
            'stamp': stamp,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });

  Future<bool> activate(String owner, String stamp) =>
      db.transaction((txn) async {
        await txn.rawInsert(
          'INSERT OR IGNORE INTO favorite(owner,item_id) SELECT ?,item_id FROM favorite WHERE owner=?',
          [owner, guest],
        );
        await txn.delete('favorite', where: 'owner = ?', whereArgs: [guest]);
        final guests = await txn.query(
          'cart',
          where: 'owner = ?',
          whereArgs: [guest],
        );
        for (final row in guests) {
          await txn.rawInsert(
            '''INSERT INTO cart(owner, item_id, qty, stamp)
        VALUES (?, ?, ?, ?) ON CONFLICT(owner, item_id) DO UPDATE SET
        qty = excluded.qty, stamp = excluded.stamp WHERE excluded.qty > cart.qty''',
            [owner, row['item_id'], row['qty'], stamp],
          );
        }
        await txn.delete('cart', where: 'owner = ?', whereArgs: [guest]);
        return guests.isNotEmpty;
      });

  Future<void> forget(String owner) => db.transaction((txn) async {
    for (final table in [
      'cart',
      'operation',
      'rfq_reference',
      'proof_reference',
      'favorite',
    ]) {
      await txn.delete(table, where: 'owner = ?', whereArgs: [owner]);
    }
    await txn.delete('recent');
  });

  Future<void> replaceCart(String owner, List<Json> rows) =>
      db.transaction((txn) async {
        await txn.delete('cart', where: 'owner = ?', whereArgs: [owner]);
        final stamp = const Uuid().v4();
        for (final line in rows) {
          await txn.insert('cart', {
            'owner': owner,
            'item_id': line['item_id'],
            'qty': line['qty'],
            'stamp': stamp,
          });
        }
      });

  Future<bool> addReview(String owner, Map<String, (int, int)> additions) =>
      db.transaction((txn) async {
        final rows = await txn.query(
          'cart',
          where: 'owner = ?',
          whereArgs: [owner],
        );
        final quantities = {for (final row in rows) row['item_id']: row['qty']};
        for (final entry in additions.entries) {
          if ((quantities[entry.key] ?? 0) != entry.value.$1) return false;
        }
        final stamp = const Uuid().v4();
        for (final entry in additions.entries) {
          await txn.insert('cart', {
            'owner': owner,
            'item_id': entry.key,
            'qty': entry.value.$1 + entry.value.$2,
            'stamp': stamp,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        return true;
      });

  Future<void> viewed(String item) => db.transaction((txn) async {
    await txn.insert('recent', {
      'item_id': item,
      'viewed_at': DateTime.now().microsecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await txn.execute(
      'DELETE FROM recent WHERE item_id NOT IN '
      '(SELECT item_id FROM recent ORDER BY viewed_at DESC LIMIT 12)',
    );
  });

  Future<List<String>> recent() async => (await db.query(
    'recent',
    orderBy: 'viewed_at DESC',
  )).map((row) => row['item_id'] as String).toList();

  Future<void> forgetRecent(String id) async {
    await db.delete('recent', where: 'item_id = ?', whereArgs: [id]);
  }

  Future<Json?> pending(String owner, String scope) async {
    final rows = await db.query(
      'operation',
      where: 'owner = ? AND scope = ?',
      whereArgs: [owner, scope],
      limit: 1,
    );
    return rows.firstOrNull;
  }

  Future<Json> begin(
    String owner,
    String scope,
    String id,
    String hash,
    Json recovery,
  ) => db.transaction((txn) async {
    await txn.insert('operation', {
      'operation_id': id,
      'owner': owner,
      'scope': scope,
      'fingerprint': hash,
      'recovery': jsonEncode(recovery),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final rows = await txn.query(
      'operation',
      where: 'owner = ? AND scope = ?',
      whereArgs: [owner, scope],
    );
    return rows.single;
  });

  Future<void> resolve(
    Json row, {
    String? quotation,
    String? proof,
    String? payment,
    bool ordered = false,
  }) => db.transaction((txn) async {
    final owner = row['owner'];
    final id = row['operation_id'];
    final deleted = await txn.delete(
      'operation',
      where: 'owner = ? AND operation_id = ?',
      whereArgs: [owner, id],
    );
    if (deleted == 0) return;
    if (ordered) {
      final recovery = object(jsonDecode(row['recovery'] as String));
      for (final line in objects(recovery['cart'])) {
        await txn.delete(
          'cart',
          where: 'owner = ? AND item_id = ? AND stamp = ?',
          whereArgs: [owner, line['item_id'], line['stamp']],
        );
      }
    }
    if (proof != null) {
      final order = (row['scope'] as String).substring('proof:'.length);
      await txn.insert('proof_reference', {
        'owner': owner,
        'order_number': order,
        'proof_id': proof,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    if (payment != null) {
      await txn.delete(
        'proof_reference',
        where: 'owner = ? AND order_number = ?',
        whereArgs: [owner, payment],
      );
    }
    if (quotation != null) {
      await txn.insert('rfq_reference', {
        'owner': owner,
        'quotation_number': quotation,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  });

  Future<List<Json>> rfqs(String owner) => db.query(
    'rfq_reference',
    where: 'owner = ?',
    whereArgs: [owner],
    orderBy: 'created_at DESC',
  );
}
