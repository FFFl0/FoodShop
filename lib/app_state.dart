import 'dart:math';

import 'package:flutter/foundation.dart';

import 'data/catalog.dart';
import 'data/cities.dart';
import 'data/price_db.dart';
import 'data/recipes.dart';
import 'data/settings.dart';
import 'logic/planner.dart';
import 'models/plan.dart';
import 'models/product.dart';
import 'models/store.dart';
import 'scraping/background.dart';
import 'scraping/price_updater.dart';

class AppState extends ChangeNotifier {
  AppState(this.settings, this.db);

  final Settings settings;
  final PriceDb db;
  final planner = Planner(products: kProducts, recipes: kRecipes);

  PriceTable prices = {};
  Map<Shop, StoreStatus> statuses = {};

  bool updating = false;
  Shop? updatingShop;
  double updateProgress = 0;
  List<ShopUpdateResult>? lastUpdateResults;

  City get city => cityById(settings.cityId);

  Future<void> init() async {
    await reloadPrices();
    if (settings.autoUpdate && _updateDue() && await BackgroundUpdates.networkAllowed(settings)) {
      // Update in the background without blocking the UI.
      updatePrices();
    }
  }

  bool _updateDue() {
    final limit = DateTime.now().subtract(Duration(days: settings.intervalDays));
    return statuses.values.any((s) => s.lastAttempt == null || s.lastAttempt!.isBefore(limit));
  }

  Future<void> reloadPrices() async {
    prices = await db.pricesForCity(city);
    statuses = await db.statuses(city);
    notifyListeners();
  }

  Future<void> setCity(String id) async {
    settings.cityId = id;
    await reloadPrices();
  }

  Future<void> updateSchedule() async {
    await BackgroundUpdates.schedule(settings);
    notifyListeners();
  }

  Future<List<ShopUpdateResult>?> updatePrices({Set<Shop>? only}) async {
    if (updating) return null;
    updating = true;
    updateProgress = 0;
    notifyListeners();
    final shops = (only ?? Shop.values.toSet()).toList();
    try {
      final results = await PriceUpdater(db).updateAll(city, only: shops.toSet(),
          onProgress: (shop, done, total) {
        updatingShop = shop;
        updateProgress = (shops.indexOf(shop) + done / total) / shops.length;
        notifyListeners();
      });
      lastUpdateResults = results;
      return results;
    } finally {
      updating = false;
      updatingShop = null;
      await reloadPrices();
    }
  }

  /// All variants (brands) of a product in a store.
  Future<List<StorePrice>> variants(Shop shop, Product p) => db.variants(shop, city, p.id);

  Future<void> setManualPrice(Shop shop, Product p, double price, int packGrams) async {
    final cur = prices[shop]?[p.id];
    await db.upsertPrice(
      StorePrice(
        productId: p.id,
        store: shop.name,
        city: city.id,
        price: price,
        packGrams: packGrams,
        source: PriceSource.manual,
        title: cur?.title ?? p.name,
        brand: cur?.brand,
        imageUrl: cur?.imageUrl,
        updatedAt: DateTime.now(),
      ),
      keepManual: false,
    );
    await reloadPrices();
  }

  Future<void> resetPrice(Shop shop, Product p) async {
    await db.deletePrice(shop.name, city.id, p.id);
    await reloadPrices();
  }

  Future<void> resetAllManual() async {
    await db.resetManual();
    await reloadPrices();
  }

  // ---------------------------------------------------------------------------

  PlanResult? result;
  final _rng = Random();

  Future<PlanResult> buildPlan(PlanRequest req) async {
    settings.lastRequest = req;
    final seed = _rng.nextInt(1 << 31);
    final p = prices;
    // The calculation can take a noticeable time for long periods — run it
    // off the UI thread.
    final r = await compute(_runPlanner, _PlanArgs(req, p, seed));
    result = r;
    notifyListeners();
    return r;
  }
}

class _PlanArgs {
  final PlanRequest req;
  final PriceTable prices;
  final int seed;
  _PlanArgs(this.req, this.prices, this.seed);
}

PlanResult _runPlanner(_PlanArgs a) =>
    Planner(products: kProducts, recipes: kRecipes).plan(a.req, a.prices, seed: a.seed);
