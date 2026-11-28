import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/product.dart';
import '../models/store.dart';
import 'catalog.dart';
import 'cities.dart';

/// Status of a store's last update.
class StoreStatus {
  final Shop shop;
  final DateTime? lastSuccess;
  final DateTime? lastAttempt;
  final String? lastError;
  final int found;

  const StoreStatus(this.shop,
      {this.lastSuccess, this.lastAttempt, this.lastError, this.found = 0});
}

/// Local price database. Stores only data actually received from the sites
/// (or entered by hand); missing prices are filled in from the starter
/// database ([seedPrice]).
class PriceDb {
  PriceDb._(this._db);
  final Database _db;

  static Future<PriceDb> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'foodshop.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE prices(
            store TEXT NOT NULL,
            city TEXT NOT NULL,
            product_id TEXT NOT NULL,
            price REAL NOT NULL,
            pack_grams INTEGER NOT NULL,
            title TEXT,
            url TEXT,
            source TEXT NOT NULL,
            updated_at INTEGER,
            PRIMARY KEY(store, city, product_id)
          )''');
        await db.execute('''
          CREATE TABLE store_status(
            store TEXT NOT NULL,
            city TEXT NOT NULL,
            last_success INTEGER,
            last_attempt INTEGER,
            last_error TEXT,
            found INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY(store, city)
          )''');
      },
    );
    return PriceDb._(db);
  }

  /// Full price table for a city: DB data takes priority, the rest comes
  /// from the starter database.
  Future<Map<Shop, Map<String, StorePrice>>> pricesForCity(City city) async {
    final rows = await _db.query('prices', where: 'city = ?', whereArgs: [city.id]);
    final out = <Shop, Map<String, StorePrice>>{
      for (final s in Shop.values)
        s: {for (final prod in kProducts) prod.id: seedPrice(prod, s, city)},
    };
    for (final r in rows) {
      final sp = StorePrice.fromRow(r);
      final shop = Shop.byName(sp.store);
      if (shop == null || !kProductById.containsKey(sp.productId)) continue;
      out[shop]![sp.productId] = sp;
    }
    return out;
  }

  Future<void> upsertPrice(StorePrice sp, {bool keepManual = true}) async {
    if (keepManual) {
      final existing = await _db.query('prices',
          columns: ['source'],
          where: 'store = ? AND city = ? AND product_id = ?',
          whereArgs: [sp.store, sp.city, sp.productId]);
      if (existing.isNotEmpty && existing.first['source'] == PriceSource.manual.name) {
        return;
      }
    }
    await _db.insert('prices', sp.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deletePrice(String store, String city, String productId) =>
      _db.delete('prices',
          where: 'store = ? AND city = ? AND product_id = ?',
          whereArgs: [store, city, productId]);

  Future<int> resetManual() =>
      _db.delete('prices', where: 'source = ?', whereArgs: [PriceSource.manual.name]);

  Future<void> saveStatus(Shop shop, City city,
      {required bool success, String? error, int found = 0}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final old = await _db.query('store_status',
        where: 'store = ? AND city = ?', whereArgs: [shop.name, city.id]);
    final prevSuccess = old.isEmpty ? null : old.first['last_success'];
    await _db.insert(
        'store_status',
        {
          'store': shop.name,
          'city': city.id,
          'last_attempt': now,
          'last_success': success ? now : prevSuccess,
          'last_error': success ? null : error,
          'found': success ? found : (old.isEmpty ? 0 : old.first['found']),
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<Shop, StoreStatus>> statuses(City city) async {
    final rows = await _db.query('store_status', where: 'city = ?', whereArgs: [city.id]);
    DateTime? ts(Object? v) =>
        v == null ? null : DateTime.fromMillisecondsSinceEpoch((v as num).toInt());
    final out = {for (final s in Shop.values) s: StoreStatus(s)};
    for (final r in rows) {
      final shop = Shop.byName(r['store'] as String?);
      if (shop == null) continue;
      out[shop] = StoreStatus(shop,
          lastSuccess: ts(r['last_success']),
          lastAttempt: ts(r['last_attempt']),
          lastError: r['last_error'] as String?,
          found: (r['found'] as num?)?.toInt() ?? 0);
    }
    return out;
  }
}
