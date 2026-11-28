/// Product categories (in display order).
enum ProductCategory {
  grains('Крупы и макароны'),
  bakery('Хлеб и мука'),
  meat('Мясо и птица'),
  fish('Рыба'),
  dairy('Молочное и яйца'),
  vegetables('Овощи'),
  fruits('Фрукты'),
  canned('Консервы и заморозка'),
  other('Прочее');

  final String title;
  const ProductCategory(this.title);
}

/// Product tags used for diet filtering.
abstract class ProductTag {
  static const meat = 'meat';
  static const fish = 'fish';
  static const dairy = 'dairy';
  static const egg = 'egg';
  static const gluten = 'gluten';
}

/// A "canonical" product the selection algorithm works with.
/// Each store has its own concrete SKU for it, found by the scraper.
class Product {
  final String id;
  final String name;
  final ProductCategory category;

  /// Typical package size in grams (millilitres are treated as grams).
  final int packGrams;

  /// Human-readable package label, e.g. "1 кг" or "10 шт".
  final String packLabel;

  /// Calories per 100 g.
  final double kcal;
  final Set<String> tags;

  /// Store search query.
  final String query;

  /// Words that must appear in the store product name (any of the groups;
  /// all words within a group). Lowercase.
  final List<List<String>> mustContain;

  /// Words that disqualify a match (e.g. "шоколадное" for milk).
  final List<String> exclude;

  /// Average price (₽) per [packGrams] package in Moscow, used as the
  /// starter database when scraping hasn't run yet or failed.
  final double basePrice;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.packGrams,
    required this.packLabel,
    required this.kcal,
    required this.query,
    required this.mustContain,
    required this.basePrice,
    this.tags = const {},
    this.exclude = const [],
  });
}

enum PriceSource {
  seed('база'),
  scraped('сайт'),
  manual('вручную');

  final String title;
  const PriceSource(this.title);
}

/// A product price in a specific store.
class StorePrice {
  final String productId;
  final String store;
  final String city;
  final double price;

  /// Size of the actual package in the store (grams).
  final int packGrams;

  /// Product name in the store.
  final String? title;

  /// Brand (manufacturer or store label).
  final String? brand;

  /// Product photo (URL from the store's site).
  final String? imageUrl;
  final String? url;
  final PriceSource source;
  final DateTime? updatedAt;

  const StorePrice({
    required this.productId,
    required this.store,
    required this.city,
    required this.price,
    required this.packGrams,
    required this.source,
    this.title,
    this.brand,
    this.imageUrl,
    this.url,
    this.updatedAt,
  });

  double get pricePerKg => price / packGrams * 1000;

  StorePrice copyWith({PriceSource? source, String? brand, String? imageUrl}) => StorePrice(
        productId: productId,
        store: store,
        city: city,
        price: price,
        packGrams: packGrams,
        source: source ?? this.source,
        title: title,
        brand: brand ?? this.brand,
        imageUrl: imageUrl ?? this.imageUrl,
        url: url,
        updatedAt: updatedAt,
      );

  Map<String, Object?> toRow() => {
        'store': store,
        'city': city,
        'product_id': productId,
        'price': price,
        'pack_grams': packGrams,
        'title': title,
        'brand': brand,
        'image_url': imageUrl,
        'url': url,
        'source': source.name,
        'updated_at': updatedAt?.millisecondsSinceEpoch,
      };

  factory StorePrice.fromRow(Map<String, Object?> r) => StorePrice(
        store: r['store'] as String,
        city: r['city'] as String,
        productId: r['product_id'] as String,
        price: (r['price'] as num).toDouble(),
        packGrams: (r['pack_grams'] as num).toInt(),
        title: r['title'] as String?,
        brand: r['brand'] as String?,
        imageUrl: r['image_url'] as String?,
        url: r['url'] as String?,
        source: PriceSource.values.firstWhere(
          (s) => s.name == r['source'],
          orElse: () => PriceSource.scraped,
        ),
        updatedAt: r['updated_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch((r['updated_at'] as num).toInt()),
      );
}
