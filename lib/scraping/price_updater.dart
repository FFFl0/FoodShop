import 'package:http/http.dart' as http;

import '../data/catalog.dart';
import '../data/price_db.dart';
import '../models/store.dart';
import 'common.dart' show matchingVariants;
import 'scrapers.dart';

class ShopUpdateResult {
  final Shop shop;
  final int found;
  final int total;
  final String? error;
  const ShopUpdateResult(this.shop, this.found, this.total, this.error);
  bool get success => error == null;
}

typedef UpdateProgress = void Function(Shop shop, int done, int total);

/// Walks the store sites and updates the price database.
class PriceUpdater {
  PriceUpdater(this.db, {http.Client? client}) : client = client ?? http.Client();

  final PriceDb db;
  final http.Client client;

  /// A store update counts as successful if at least this share of the
  /// catalog was found. Otherwise the site has probably changed or blocks
  /// requests; the prices found are still saved, but the status shows an error.
  static const minShareFound = 0.25;

  Future<List<ShopUpdateResult>> updateAll(City city,
      {Set<Shop>? only, UpdateProgress? onProgress}) async {
    final results = <ShopUpdateResult>[];
    for (final shop in only ?? Shop.values.toSet()) {
      results.add(await updateShop(shop, city, onProgress: onProgress));
    }
    return results;
  }

  Future<ShopUpdateResult> updateShop(Shop shop, City city, {UpdateProgress? onProgress}) async {
    final scraper = createScraper(shop, client);
    final total = kProducts.length;
    var found = 0;
    String? lastError;
    var consecutiveErrors = 0;
    try {
      await scraper.prepare(city);
      for (var i = 0; i < kProducts.length; i++) {
        final p = kProducts[i];
        onProgress?.call(shop, i, total);
        try {
          final items = await scraper.search(p.query);
          final variants = matchingVariants(p, items, shop, city);
          if (variants.isNotEmpty) {
            // The cheapest per kg goes into the cart; the full brand list is
            // shown in the product card.
            await db.upsertPrice(variants.first);
            await db.replaceVariants(shop.name, city.id, p.id, variants);
            found++;
          }
          consecutiveErrors = 0;
        } catch (e) {
          lastError = '$e';
          // The site is clearly unavailable — don't hammer it with requests.
          if (++consecutiveErrors >= 5) break;
        }
        // Polite pause between requests.
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
      onProgress?.call(shop, total, total);
    } catch (e) {
      lastError = '$e';
    }

    final ok = found >= total * minShareFound;
    final error = ok
        ? null
        : (lastError ?? 'Найдено только $found из $total товаров — возможно, сайт изменился');
    await db.saveStatus(shop, city, success: ok, error: error, found: found);
    return ShopUpdateResult(shop, found, total, error);
  }
}
