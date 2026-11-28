import '../models/product.dart';
import '../models/store.dart';

const List<City> kCities = [
  City('msk', 'Москва', 55.7558, 37.6173, 1.00),
  City('spb', 'Санкт-Петербург', 59.9343, 30.3351, 0.98),
  City('nsk', 'Новосибирск', 55.0084, 82.9357, 0.93),
  City('ekb', 'Екатеринбург', 56.8389, 60.6057, 0.94),
  City('kzn', 'Казань', 55.7963, 49.1088, 0.92),
  City('nnov', 'Нижний Новгород', 56.2965, 43.9361, 0.92),
  City('krd', 'Краснодар', 45.0355, 38.9753, 0.93),
  City('sam', 'Самара', 53.1959, 50.1002, 0.91),
  City('rnd', 'Ростов-на-Дону', 47.2357, 39.7015, 0.92),
  City('ufa', 'Уфа', 54.7388, 55.9721, 0.90),
  City('vrn', 'Воронеж', 51.6608, 39.2003, 0.90),
  City('perm', 'Пермь', 58.0105, 56.2502, 0.92),
  City('chel', 'Челябинск', 55.1644, 61.4368, 0.90),
  City('omsk', 'Омск', 54.9885, 73.3242, 0.90),
  City('krsk', 'Красноярск', 56.0153, 92.8932, 0.96),
];

City cityById(String id) =>
    kCities.firstWhere((c) => c.id == id, orElse: () => kCities.first);

/// Price from the starter database: average price × store price level ×
/// regional index × a small stable per-product spread (±6%), so stores
/// differ realistically from one another.
StorePrice seedPrice(Product p, Shop shop, City city) {
  final h = _stableHash('${p.id}/${shop.name}');
  final jitter = 0.94 + (h % 1000) / 1000 * 0.12;
  final price = p.basePrice * shop.seedMultiplier * city.priceIndex * jitter;
  return StorePrice(
    productId: p.id,
    store: shop.name,
    city: city.id,
    price: (price * 10).roundToDouble() / 10 - 0.01,
    packGrams: p.packGrams,
    source: PriceSource.seed,
    title: p.name,
  );
}

int _stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  return h;
}
