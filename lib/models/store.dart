import 'package:flutter/painting.dart';

/// Supported store chains.
enum Shop {
  pyaterochka('Пятёрочка', 1.00, Color(0xFFD7262B), 'Красная цена'),
  magnit('Магнит', 0.98, Color(0xFFE30613), 'Моя цена'),
  perekrestok('Перекрёсток', 1.12, Color(0xFF0E7A3B), 'Маркет Перекрёсток'),
  lenta('Лента', 0.95, Color(0xFF003E8A), 'Лента'),
  auchan('Ашан', 0.94, Color(0xFFE2001A), 'Каждый день');

  final String title;

  /// The store's own budget label.
  final String ownLabel;

  /// Price-level multiplier for the starter database (relative to the average).
  final double seedMultiplier;
  final Color color;
  const Shop(this.title, this.seedMultiplier, this.color, this.ownLabel);

  static Shop? byName(String? name) {
    for (final s in Shop.values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

/// City for regional prices.
class City {
  final String id;
  final String name;
  final double lat;
  final double lon;

  /// Average price level relative to Moscow.
  final double priceIndex;

  const City(this.id, this.name, this.lat, this.lon, this.priceIndex);
}
