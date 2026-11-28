import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/store.dart';
import 'common.dart';

// Store sites have no official public API. The scrapers below use the
// endpoints the sites' own web frontends call. If a site changes them, that
// store's update fails, and the app keeps the last loaded prices (or falls
// back to the starter database). Endpoints are kept in constants for easy
// updating.

StoreScraper createScraper(Shop shop, http.Client client) => switch (shop) {
      Shop.pyaterochka => PyaterochkaScraper(client),
      Shop.magnit => MagnitScraper(client),
      Shop.perekrestok => PerekrestokScraper(client),
      Shop.lenta => LentaScraper(client),
      Shop.auchan => AuchanScraper(client),
    };

// ---------------------------------------------------------------------------
class PyaterochkaScraper extends StoreScraper {
  PyaterochkaScraper(super.client);
  static const api = 'https://5d.5ka.ru/api';
  final _deviceId = randomDeviceId();
  String? _storeCode;

  @override
  Shop get shop => Shop.pyaterochka;

  @override
  Map<String, String> get baseHeaders => {
        ...super.baseHeaders,
        'X-PLATFORM': 'webapp',
        'X-DEVICE-ID': _deviceId,
        'X-APP-VERSION': '0.1.1.dev',
        'Origin': 'https://5ka.ru',
        'Referer': 'https://5ka.ru/',
      };

  @override
  Future<void> prepare(City city) async {
    final json = await getJson(Uri.parse(
        '$api/orders/v1/orders/stores/?lon=${city.lon}&lat=${city.lat}'));
    final code = findKey(json, 'sap_code') ?? findKey(json, 'store_id');
    if (code == null) throw ScrapeException('Пятёрочка: не найден магазин рядом с ${city.name}');
    _storeCode = '$code';
  }

  @override
  Future<List<ScrapedItem>> search(String query) async {
    final uri = Uri.parse('$api/catalog/v3/stores/$_storeCode/search').replace(
        queryParameters: {'mode': 'delivery', 'include_restrict': 'true', 'q': query, 'limit': '24'});
    final json = await getJson(uri);
    return extractItemsFromJson(json, baseUrl: 'https://5ka.ru');
  }
}

// ---------------------------------------------------------------------------
class MagnitScraper extends StoreScraper {
  MagnitScraper(super.client);
  static const api = 'https://magnit.ru/webgate';
  final _deviceId = randomDeviceId();
  String? _storeCode;

  @override
  Shop get shop => Shop.magnit;

  @override
  Map<String, String> get baseHeaders => {
        ...super.baseHeaders,
        'x-device-id': _deviceId,
        'x-device-platform': 'Web',
        'x-device-tag': 'disabled',
        'x-platform-version': 'window.navigator.userAgent',
        'x-app-version': '0.1.0',
        'x-client-name': 'magnit',
        'Origin': 'https://magnit.ru',
        'Referer': 'https://magnit.ru/',
      };

  @override
  Future<void> prepare(City city) async {
    final uri = Uri.parse('$api/v1/store-search/geo').replace(queryParameters: {
      'latitude': '${city.lat}',
      'longitude': '${city.lon}',
      'radius': '10',
      'sort': 'distance',
      'limit': '5',
    });
    final json = await getJson(uri);
    final code = findKey(json, 'code') ?? findKey(json, 'storeCode') ?? findKey(json, 'id');
    if (code == null) throw ScrapeException('Магнит: не найден магазин рядом с ${city.name}');
    _storeCode = '$code';
  }

  @override
  Future<List<ScrapedItem>> search(String query) async {
    final json = await postJson(Uri.parse('$api/v2/goods/search'), {
      'term': query,
      'pagination': {'limit': 24, 'offset': 0},
      'sort': {'order': 'desc', 'type': 'popularity'},
      'includeAdultGoods': false,
      'storeCode': _storeCode,
      'storeType': '1',
      'catalogType': '1',
    });
    // Magnit sends prices in kopecks.
    return extractItemsFromJson(json, priceDivisor: 100, baseUrl: 'https://magnit.ru');
  }
}

// ---------------------------------------------------------------------------
class PerekrestokScraper extends StoreScraper {
  PerekrestokScraper(super.client);
  static const site = 'https://www.perekrestok.ru';
  static const api = '$site/api/customer/1.4.1.0';
  String? _token;

  @override
  Shop get shop => Shop.perekrestok;

  @override
  Map<String, String> get baseHeaders => {
        ...super.baseHeaders,
        if (_token != null) 'Authorization': 'Bearer $_token',
        'Origin': site,
        'Referer': '$site/',
      };

  @override
  Future<void> prepare(City city) async {
    // An anonymous token is issued in the `session` cookie on the first visit.
    final r = await client
        .get(Uri.parse(site), headers: {'User-Agent': StoreScraper.userAgent})
        .timeout(const Duration(seconds: 20));
    final cookie = r.headers['set-cookie'] ?? '';
    final m = RegExp(r'session=([^;]+)').firstMatch(cookie);
    if (m == null) throw ScrapeException('Перекрёсток: не удалось получить сессию');
    try {
      final session = jsonDecode(Uri.decodeComponent(m.group(1)!)) as Map;
      _token = session['accessToken'] as String?;
    } catch (_) {
      throw ScrapeException('Перекрёсток: неизвестный формат сессии');
    }
    if (_token == null) throw ScrapeException('Перекрёсток: нет токена');

    // Pick the nearest store to get regional prices (best effort).
    try {
      final shops = await getJson(Uri.parse('$api/shop/points').replace(queryParameters: {
        'lat': '${city.lat}',
        'lng': '${city.lon}',
      }));
      final shopId = findKey(shops, 'id');
      if (shopId != null) {
        await client.put(Uri.parse('$api/delivery/mode/pickup/$shopId'), headers: baseHeaders);
      }
    } catch (_) {/* keep the default region's prices */}
  }

  @override
  Future<List<ScrapedItem>> search(String query) async {
    final uri = Uri.parse('$api/catalog/search/all').replace(queryParameters: {
      'textQuery': query,
      'entityTypes[]': 'product',
    });
    final json = await getJson(uri);
    // Prices in kopecks.
    return extractItemsFromJson(json, priceDivisor: 100, baseUrl: site);
  }
}

// ---------------------------------------------------------------------------
class LentaScraper extends StoreScraper {
  LentaScraper(super.client);
  static const site = 'https://lenta.com';

  @override
  Shop get shop => Shop.lenta;

  @override
  Future<List<ScrapedItem>> search(String query) async {
    // First the JSON API of the search page, then plain HTML.
    try {
      final json = await postJson(Uri.parse('$site/api-gateway/v1/catalog/items/search'),
          {'query': query, 'limit': 24, 'offset': 0},
          headers: {'Origin': site, 'Referer': '$site/'});
      final items = extractItemsFromJson(json, baseUrl: site);
      if (items.isNotEmpty) return items;
    } catch (_) {}
    final page = await getHtml(Uri.parse('$site/search/').replace(queryParameters: {'searchText': query}));
    return extractItemsFromHtml(page, baseUrl: site);
  }
}

// ---------------------------------------------------------------------------
class AuchanScraper extends StoreScraper {
  AuchanScraper(super.client);
  static const site = 'https://www.auchan.ru';

  @override
  Shop get shop => Shop.auchan;

  @override
  Future<List<ScrapedItem>> search(String query) async {
    try {
      final json = await getJson(
          Uri.parse('$site/v1/search').replace(queryParameters: {
            'query': query,
            'merchantId': '1',
            'page': '1',
            'perPage': '30',
          }),
          headers: {'Referer': '$site/'});
      final items = extractItemsFromJson(json, baseUrl: site);
      if (items.isNotEmpty) return items;
    } catch (_) {}
    final page = await getHtml(Uri.parse('$site/search/').replace(queryParameters: {'text': query}));
    return extractItemsFromHtml(page, baseUrl: site);
  }
}
