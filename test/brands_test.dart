import 'package:flutter_test/flutter_test.dart';
import 'package:food_shop/data/brands.dart';
import 'package:food_shop/data/catalog.dart';
import 'package:food_shop/data/cities.dart';
import 'package:food_shop/models/store.dart';
import 'package:food_shop/scraping/common.dart';

void main() {
  final msk = kCities.first;

  test('brand table and emoji reference existing products', () {
    for (final id in kProductBrands.keys) {
      expect(kProductById.containsKey(id), isTrue, reason: id);
    }
    for (final p in kProducts) {
      expect(kProductEmoji.containsKey(p.id), isTrue, reason: p.id);
    }
  });

  test('seed variants: store label + brands, sorted, cheapest is the seed price', () {
    final milk = kProductById['milk']!;
    final v = seedVariants(milk, Shop.magnit, msk);
    expect(v.map((e) => e.brand), containsAll(['Моя цена', 'Простоквашино', 'Parmalat']));
    for (var i = 1; i < v.length; i++) {
      expect(v[i].pricePerKg, greaterThanOrEqualTo(v[i - 1].pricePerKg));
    }
    expect(seedPrice(milk, Shop.magnit, msk).title, v.first.title);
    // Loose goods — one brandless variant.
    expect(seedVariants(kProductById['potato']!, Shop.lenta, msk).single.brand, isNull);
  });

  test('extracts brand and image (Pyaterochka-like)', () {
    final json = {
      'products': [
        {
          'name': 'Молоко Простоквашино пастеризованное 2,5% 930 мл',
          'prices': {'regular': '99.99'},
          'image_links': {
            'small': ['https://media.5ka.ru/small/1.jpg'],
            'normal': ['https://media.5ka.ru/normal/1.jpg'],
          },
        },
      ],
    };
    final it = extractItemsFromJson(json).single;
    expect(it.brand, 'Простоквашино');
    expect(it.imageUrl, 'https://media.5ka.ru/normal/1.jpg');
  });

  test('extracts brand object and URL template (Perekrestok-like)', () {
    final json = {
      'items': [
        {
          'title': 'Гречка ядрица 900г',
          'priceTag': {'price': 10990},
          'brand': {'id': 5, 'name': 'Увелка'},
          'image': {'cropUrlTemplate': 'https://cdn-img.perekrestok.ru/i/%s/xdelivery/files/ab.jpg'},
        },
      ],
    };
    final it = extractItemsFromJson(json, priceDivisor: 100).single;
    expect(it.price, 109.9);
    expect(it.brand, 'Увелка');
    expect(it.imageUrl, 'https://cdn-img.perekrestok.ru/i/400x400-fit/xdelivery/files/ab.jpg');
  });

  test('brandFromTitle: quotes, known brands, store labels', () {
    expect(brandFromTitle('Сметана «Брест-Литовск» 15% 300 г'), 'Брест-Литовск');
    expect(brandFromTitle('Макароны MAKFA спираль'), isNull);
    expect(brandFromTitle('Макароны Макфа рожки 450 г'), 'Макфа');
    expect(brandFromTitle('Сахар Моя цена 1 кг'), 'Моя цена');
  });

  test('matchingVariants keeps all brands sorted by price per kg', () {
    const items = [
      ScrapedItem(title: 'Молоко Домик в деревне 2,5% 930 мл', price: 109.99, brand: 'Домик в деревне'),
      ScrapedItem(title: 'Молоко Простоквашино 2,5% 930 мл', price: 99.99, brand: 'Простоквашино'),
      ScrapedItem(title: 'Молоко Моя цена 2,5% 900 мл', price: 74.99),
      ScrapedItem(title: 'Молоко шоколадное 200 мл', price: 39.99),
      ScrapedItem(title: 'Молоко Простоквашино 2,5% 930 мл', price: 105.0),
    ];
    final v = matchingVariants(kProductById['milk']!, items, Shop.magnit, msk);
    expect(v.map((e) => e.title), [
      'Молоко Моя цена 2,5% 900 мл',
      'Молоко Простоквашино 2,5% 930 мл',
      'Молоко Домик в деревне 2,5% 930 мл',
    ]);
    expect(v[1].price, 99.99); // the duplicate keeps the lower price
    expect(pickBest(kProductById['milk']!, items, Shop.magnit, msk)!.title, v.first.title);
  });
}
