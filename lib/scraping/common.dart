import 'dart:convert';
import 'dart:math';

import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;

import '../data/brands.dart';
import '../models/product.dart';
import '../models/store.dart';

/// A product found on a store's site.
class ScrapedItem {
  final String title;
  final double price;
  final int? packGrams;
  final String? url;
  final String? brand;
  final String? imageUrl;
  const ScrapedItem({
    required this.title,
    required this.price,
    this.packGrams,
    this.url,
    this.brand,
    this.imageUrl,
  });

  @override
  String toString() => '$title — $price ₽ (${packGrams ?? '?'} г)';
}

class ScrapeException implements Exception {
  final String message;
  ScrapeException(this.message);
  @override
  String toString() => message;
}

/// Base class for a store scraper.
abstract class StoreScraper {
  StoreScraper(this.client);
  final http.Client client;

  Shop get shop;

  /// Preparation: pick a store in the city, get tokens/cookies.
  Future<void> prepare(City city) async {}

  /// Search for products by query.
  Future<List<ScrapedItem>> search(String query);

  static const userAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36';

  Map<String, String> get baseHeaders => {
        'User-Agent': userAgent,
        'Accept': 'application/json, text/plain, */*',
        'Accept-Language': 'ru-RU,ru;q=0.9',
      };

  Future<dynamic> getJson(Uri uri, {Map<String, String>? headers}) async {
    final r = await client
        .get(uri, headers: {...baseHeaders, ...?headers})
        .timeout(const Duration(seconds: 20));
    return _decode(r, uri);
  }

  Future<dynamic> postJson(Uri uri, Object body, {Map<String, String>? headers}) async {
    final r = await client
        .post(uri,
            headers: {...baseHeaders, 'Content-Type': 'application/json', ...?headers},
            body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));
    return _decode(r, uri);
  }

  Future<String> getHtml(Uri uri, {Map<String, String>? headers}) async {
    final r = await client.get(uri, headers: {
      ...baseHeaders,
      'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      ...?headers,
    }).timeout(const Duration(seconds: 25));
    if (r.statusCode >= 400) {
      throw ScrapeException('${uri.host}: HTTP ${r.statusCode}');
    }
    return utf8.decode(r.bodyBytes, allowMalformed: true);
  }

  dynamic _decode(http.Response r, Uri uri) {
    if (r.statusCode >= 400) {
      throw ScrapeException('${uri.host}: HTTP ${r.statusCode}');
    }
    try {
      return jsonDecode(utf8.decode(r.bodyBytes, allowMalformed: true));
    } on FormatException {
      throw ScrapeException('${uri.host}: ответ не JSON (возможно, защита от ботов)');
    }
  }
}

// ============================================================================
// Generic product extraction. Store sites change their response formats
// often, so instead of rigid field paths we walk the whole JSON tree and look
// for objects that have both a name and a price.

const _nameKeys = ['name', 'title', 'productName', 'product_name', 'displayName', 'fullName'];
const _priceKeys = [
  'price', 'regular', 'regularPrice', 'regular_price', 'current', 'currentPrice',
  'current_price', 'discount', 'discountPrice', 'discount_price', 'promoPrice',
  'promo_price', 'salePrice', 'sale_price', 'cost', 'value', 'actualPrice',
];
const _priceContainers = ['prices', 'priceTag', 'price', 'offers', 'offer', 'pricing'];
const _urlKeys = ['url', 'link', 'href', 'slug'];
const _weightKeys = ['weight', 'netWeight', 'volume', 'packing', 'unitValue', 'quantity'];
const _brandKeys = ['brand', 'brandName', 'brand_name', 'trademark', 'tm', 'manufacturer', 'producer'];
const _imageKeys = [
  'image', 'imageUrl', 'image_url', 'img', 'picture', 'photo', 'photos', 'images',
  'gallery', 'image_links', 'imageLinks', 'mainImage', 'main_image', 'thumbnail', 'preview',
];

/// Finds all "products" in arbitrary JSON.
/// [priceDivisor] — 100 if the site sends prices in kopecks.
List<ScrapedItem> extractItemsFromJson(dynamic json, {double priceDivisor = 1, String? baseUrl}) {
  final out = <ScrapedItem>[];
  final seen = <String>{};
  void walk(dynamic node, int depth) {
    if (depth > 14) return;
    if (node is List) {
      for (final e in node) {
        walk(e, depth + 1);
      }
    } else if (node is Map) {
      final item = _itemFromMap(node, priceDivisor, baseUrl);
      if (item != null && seen.add('${item.title}|${item.price}')) {
        out.add(item);
      }
      for (final v in node.values) {
        if (v is Map || v is List) walk(v, depth + 1);
      }
    }
  }

  walk(json, 0);
  return out;
}

ScrapedItem? _itemFromMap(Map node, double divisor, String? baseUrl) {
  String? title;
  for (final k in _nameKeys) {
    final v = node[k];
    if (v is String && v.trim().length >= 3) {
      title = v.trim();
      break;
    }
  }
  if (title == null) return null;

  final prices = <double>[];
  void addPrice(dynamic v) {
    final d = _toDouble(v);
    if (d != null && d > 0) prices.add(d / divisor);
  }

  for (final k in _priceKeys) {
    final v = node[k];
    if (v is num || v is String) addPrice(v);
  }
  for (final c in _priceContainers) {
    final m = node[c];
    if (m is Map) {
      for (final k in _priceKeys) {
        final v = m[k];
        if (v is num || v is String) addPrice(v);
        if (v is Map) {
          for (final k2 in _priceKeys) {
            if (v[k2] is num || v[k2] is String) addPrice(v[k2]);
          }
        }
      }
    } else if (m is List && m.isNotEmpty && m.first is Map) {
      for (final k in _priceKeys) {
        addPrice((m.first as Map)[k]);
      }
    }
  }
  // Drop implausible values (ids, prices per kg in kopecks, etc.).
  prices.removeWhere((p) => p < 5 || p > 20000);
  if (prices.isEmpty) return null;
  final price = prices.reduce(min);

  int? grams;
  for (final k in _weightKeys) {
    final v = node[k];
    if (v is String) grams ??= parsePackGrams(v);
  }
  grams ??= parsePackGrams(title);

  String? brand;
  for (final k in _brandKeys) {
    final v = node[k];
    if (v is String && v.trim().isNotEmpty) {
      brand = v.trim();
    } else if (v is Map) {
      final n = v['name'] ?? v['title'];
      if (n is String && n.trim().isNotEmpty) brand = n.trim();
    }
    if (brand != null) break;
  }
  brand ??= brandFromTitle(title);

  String? image;
  for (final k in _imageKeys) {
    image = _findImageUrl(node[k], baseUrl);
    if (image != null) break;
  }

  String? url;
  for (final k in _urlKeys) {
    final v = node[k];
    if (v is String && v.isNotEmpty) {
      url = v.startsWith('http') || baseUrl == null ? v : '$baseUrl${v.startsWith('/') ? '' : '/'}$v';
      break;
    }
  }
  return ScrapedItem(
      title: title, price: price, packGrams: grams, url: url, brand: brand, imageUrl: image);
}

/// First image URL in a value of any shape: a string, a list of
/// photos, a map of sizes ({"small": [...], "big": [...]}), or a
/// URL template with %s (Perekrestok: cropUrlTemplate).
String? _findImageUrl(dynamic v, String? baseUrl, [int depth = 0]) {
  if (v == null || depth > 4) return null;
  if (v is String) {
    var s = v.trim();
    if (s.isEmpty) return null;
    s = s.replaceAll('%s', '400x400-fit');
    if (s.startsWith('//')) return 'https:$s';
    if (s.startsWith('http')) return s;
    if (s.startsWith('/') && baseUrl != null && RegExp(r'\.(jpe?g|png|webp)', caseSensitive: false).hasMatch(s)) {
      return '$baseUrl$s';
    }
    return null;
  }
  if (v is List) {
    for (final e in v) {
      final r = _findImageUrl(e, baseUrl, depth + 1);
      if (r != null) return r;
    }
    return null;
  }
  if (v is Map) {
    // Prefer medium sizes: big ones are heavy, small ones are blurry.
    for (final k in ['cropUrlTemplate', 'normal', 'medium', 'url', 'src', 'big', 'large', 'small', 'original']) {
      final r = _findImageUrl(v[k], baseUrl, depth + 1);
      if (r != null) return r;
    }
    for (final e in v.values) {
      final r = _findImageUrl(e, baseUrl, depth + 1);
      if (r != null) return r;
    }
  }
  return null;
}

/// Brand from the product name: «Простоквашино», "Макфа" or a known brand.
String? brandFromTitle(String title) {
  final q = RegExp(r'[«"“]([^»"”]{2,40})[»"”]').firstMatch(title);
  if (q != null) return q.group(1)!.trim();
  final t = _norm(title);
  for (final b in kKnownBrands) {
    if (t.contains(_norm(b))) return b;
  }
  for (final s in Shop.values) {
    if (t.contains(_norm(s.ownLabel))) return s.ownLabel;
  }
  return null;
}

double? _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) {
    final s = v.replaceAll(RegExp(r'[\s ₽руб.]+$'), '').replaceAll(RegExp(r'\s| '), '').replaceAll(',', '.');
    return double.tryParse(s);
  }
  return null;
}

/// Extracts products from an HTML page: JSON-LD, __NEXT_DATA__/__NUXT__
/// and other embedded state.
List<ScrapedItem> extractItemsFromHtml(String page, {double priceDivisor = 1, String? baseUrl}) {
  final doc = html.parse(page);
  final items = <ScrapedItem>[];
  for (final s in doc.querySelectorAll('script')) {
    final type = s.attributes['type'] ?? '';
    final text = s.text.trim();
    if (text.isEmpty) continue;
    dynamic json;
    if (type.contains('ld+json') || s.id == '__NEXT_DATA__' || type == 'application/json') {
      json = _tryJson(text);
    } else {
      final m = RegExp(r'(?:__INITIAL_STATE__|__PRELOADED_STATE__|__NUXT__|__APOLLO_STATE__)\s*=\s*(\{.*\})\s*;?\s*$',
              dotAll: true)
          .firstMatch(text);
      if (m != null) json = _tryJson(m.group(1)!);
    }
    if (json != null) {
      items.addAll(extractItemsFromJson(json, priceDivisor: priceDivisor, baseUrl: baseUrl));
    }
  }
  // Microdata: <div itemtype=".../Product"> ... itemprop="name"/"price"
  for (final el in doc.querySelectorAll('[itemtype*="Product"]')) {
    final name = el.querySelector('[itemprop="name"]')?.text.trim();
    final priceEl = el.querySelector('[itemprop="price"]');
    final price = _toDouble(priceEl?.attributes['content'] ?? priceEl?.text);
    if (name != null && price != null && price > 0) {
      items.add(ScrapedItem(title: name, price: price, packGrams: parsePackGrams(name)));
    }
  }
  return items;
}

dynamic _tryJson(String s) {
  try {
    return jsonDecode(s);
  } catch (_) {
    return null;
  }
}

// ============================================================================

/// Package size in grams from a string such as "Молоко 2,5% 930 мл",
/// "Яйца С1 10шт", "Йогурт 4x100 г", "Картофель, 1 кг".
int? parsePackGrams(String s) {
  final t = s.toLowerCase().replaceAll('ё', 'е');
  final multi = RegExp(r'(\d+)\s*[xх×*]\s*(\d+(?:[.,]\d+)?)\s*(кг|гр|г|мл|л)(?![а-я])').firstMatch(t);
  if (multi != null) {
    final n = int.parse(multi.group(1)!);
    final g = _toGrams(multi.group(2)!, multi.group(3)!);
    if (g != null) return n * g;
  }
  final matches = RegExp(r'(\d+(?:[.,]\d+)?)\s*(кг|гр|г|мл|л|шт)(?![а-я])').allMatches(t).toList();
  if (matches.isEmpty) return null;
  final m = matches.last;
  final unit = m.group(2)!;
  if (unit == 'шт') {
    final n = double.tryParse(m.group(1)!.replaceAll(',', '.'));
    return n == null ? null : (n * 55).round(); // eggs: ~55 g each
  }
  return _toGrams(m.group(1)!, unit);
}

int? _toGrams(String num, String unit) {
  final v = double.tryParse(num.replaceAll(',', '.'));
  if (v == null || v <= 0) return null;
  switch (unit) {
    case 'кг':
    case 'л':
      return (v * 1000).round();
    default:
      return v.round();
  }
}

String _norm(String s) => s.toLowerCase().replaceAll('ё', 'е');

bool matchesProduct(Product p, String title) {
  final t = _norm(title);
  if (p.exclude.any((w) => t.contains(_norm(w)))) return false;
  return p.mustContain.any((group) => group.every((w) => t.contains(_norm(w))));
}

/// All suitable variants of [p] from the search results: matches the name,
/// has a sensible package size and plausible price. Sorted by price per kg,
/// duplicates (same name) removed.
List<StorePrice> matchingVariants(Product p, List<ScrapedItem> items, Shop shop, City city,
    {int limit = 20}) {
  final loose = {
    ProductCategory.vegetables,
    ProductCategory.fruits,
    ProductCategory.meat,
    ProductCategory.fish,
  }.contains(p.category);
  final seedPerKg = p.basePrice / p.packGrams * 1000 * city.priceIndex;
  final now = DateTime.now();

  final byTitle = <String, StorePrice>{};
  for (final it in items) {
    if (!matchesProduct(p, it.title)) continue;
    // Loose goods are often sold by weight, at a price per kg.
    final grams = it.packGrams ?? parsePackGrams(it.title) ?? (loose ? 1000 : null);
    if (grams == null) continue;
    if (grams < p.packGrams * 0.25 || grams > p.packGrams * 3.5) continue;
    final perKg = it.price / grams * 1000;
    if (perKg < seedPerKg * 0.3 || perKg > seedPerKg * 4) continue;
    final v = StorePrice(
      productId: p.id,
      store: shop.name,
      city: city.id,
      price: it.price,
      packGrams: grams,
      title: it.title,
      brand: it.brand,
      imageUrl: it.imageUrl,
      url: it.url,
      source: PriceSource.scraped,
      updatedAt: now,
    );
    final key = _norm(it.title);
    final prev = byTitle[key];
    if (prev == null || v.price < prev.price) byTitle[key] = v;
  }
  final out = byTitle.values.toList()..sort((a, b) => a.pricePerKg.compareTo(b.pricePerKg));
  return out.take(limit).toList();
}

/// Best match for the cart — the cheapest per kilogram.
StorePrice? pickBest(Product p, List<ScrapedItem> items, Shop shop, City city) {
  final v = matchingVariants(p, items, shop, city, limit: 1);
  return v.isEmpty ? null : v.first;
}

/// Finds the first value of [key] anywhere in the JSON.
dynamic findKey(dynamic node, String key, {int depth = 0}) {
  if (depth > 12) return null;
  if (node is Map) {
    if (node.containsKey(key) && node[key] != null) return node[key];
    for (final v in node.values) {
      final r = findKey(v, key, depth: depth + 1);
      if (r != null) return r;
    }
  } else if (node is List) {
    for (final v in node) {
      final r = findKey(v, key, depth: depth + 1);
      if (r != null) return r;
    }
  }
  return null;
}

String randomDeviceId() {
  final r = Random();
  String hex(int n) => List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
  return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
}
