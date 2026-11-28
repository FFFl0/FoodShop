import 'package:flutter_test/flutter_test.dart';
import 'package:food_shop/data/catalog.dart';
import 'package:food_shop/data/cities.dart';
import 'package:food_shop/models/store.dart';
import 'package:food_shop/scraping/common.dart';

void main() {
  test('parsePackGrams', () {
    expect(parsePackGrams('Молоко Простоквашино 2,5% 930 мл'), 930);
    expect(parsePackGrams('Картофель, 1 кг'), 1000);
    expect(parsePackGrams('Масло подсолнечное 0,9 л'), 900);
    expect(parsePackGrams('Йогурт 4x100 г'), 400);
    expect(parsePackGrams('Яйца С1 10шт'), 550);
    expect(parsePackGrams('Сыр Российский 200г'), 200);
    expect(parsePackGrams('Лук репчатый'), isNull);
  });

  test('matchesProduct', () {
    final milk = kProductById['milk']!;
    expect(matchesProduct(milk, 'Молоко Домик в деревне 2,5% 930 мл'), isTrue);
    expect(matchesProduct(milk, 'Молоко шоколадное 2%'), isFalse);
    expect(matchesProduct(milk, 'Молоко сгущённое'), isFalse);
    final eggs = kProductById['eggs']!;
    expect(matchesProduct(eggs, 'Яйца куриные С1 10 шт'), isTrue);
    expect(matchesProduct(eggs, 'Яйца перепелиные 20 шт'), isFalse);
  });

  test('extracts items from Pyaterochka-like JSON', () {
    final json = {
      'products': [
        {'plu': 1, 'name': 'Молоко Простоквашино 2,5% 930мл', 'prices': {'regular': '99.99', 'discount': '84.99'}},
        {'plu': 2, 'name': 'Молоко шоколадное 200мл', 'prices': {'regular': '49.99', 'discount': null}},
        {'name': 'Категория без цены'},
      ],
    };
    final items = extractItemsFromJson(json);
    expect(items, hasLength(2));
    expect(items.first.price, 84.99);
    expect(items.first.packGrams, 930);
    final best = pickBest(kProductById['milk']!, items, Shop.pyaterochka, kCities.first);
    expect(best, isNotNull);
    expect(best!.price, 84.99);
  });

  test('extracts kopeck prices (Magnit-like)', () {
    final json = {
      'items': [
        {'name': 'Гречка ядрица 900 г', 'price': 8990, 'id': 123456789},
      ],
    };
    final items = extractItemsFromJson(json, priceDivisor: 100);
    expect(items.single.price, 89.9);
  });

  test('extracts JSON-LD from HTML', () {
    const page = '''<html><head><script type="application/ld+json">
      {"@type":"ItemList","itemListElement":[{"@type":"Product","name":"Рис круглозерный 900 г",
       "offers":{"@type":"Offer","price":"109.90","priceCurrency":"RUB"}}]}
      </script></head><body></body></html>''';
    final items = extractItemsFromHtml(page);
    expect(items.single.title, 'Рис круглозерный 900 г');
    expect(items.single.price, 109.9);
  });

  test('loose vegetables without size are treated as per-kg', () {
    final items = [const ScrapedItem(title: 'Морковь мытая', price: 49.99)];
    final best = pickBest(kProductById['carrot']!, items, Shop.lenta, kCities.first);
    expect(best?.packGrams, 1000);
  });
}
