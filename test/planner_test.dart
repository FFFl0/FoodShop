import 'package:flutter_test/flutter_test.dart';
import 'package:food_shop/data/catalog.dart';
import 'package:food_shop/data/cities.dart';
import 'package:food_shop/data/recipes.dart';
import 'package:food_shop/logic/planner.dart';
import 'package:food_shop/models/plan.dart';
import 'package:food_shop/models/product.dart';
import 'package:food_shop/models/recipe.dart';
import 'package:food_shop/models/store.dart';

PriceTable seedTable() => {
      for (final s in Shop.values)
        s: {for (final p in kProducts) p.id: seedPrice(p, s, kCities.first)},
    };

void main() {
  final planner = Planner(products: kProducts, recipes: kRecipes);
  const meals3 = {MealType.breakfast, MealType.lunch, MealType.dinner};

  test('all recipe ingredients exist in the catalog', () {
    for (final r in kRecipes) {
      for (final i in r.ingredients) {
        expect(kProductById.containsKey(i.productId), isTrue, reason: '${r.id}: ${i.productId}');
      }
    }
  });

  test('fits a reasonable budget and fills every slot', () {
    const req = PlanRequest(budget: 7000, people: 2, days: 7, meals: meals3);
    final r = planner.plan(req, seedTable(), seed: 1);
    expect(r.overBudget, isFalse, reason: 'total ${r.total}');
    expect(r.menu, hasLength(7));
    expect(r.menu.every((d) => d.meals.length == 3), isTrue);
    expect(r.shopTotals, hasLength(Shop.values.length));
    final sum = r.cart.fold<double>(0, (s, c) => s + c.total);
    expect(sum, closeTo(r.total, 0.01));
  });

  test('cart covers the grams needed by the menu', () {
    const req = PlanRequest(budget: 9000, people: 3, days: 5, meals: meals3);
    final r = planner.plan(req, seedTable(), seed: 2);
    for (final c in r.cart.where((c) => !c.extra)) {
      expect(c.packs * c.price.packGrams, greaterThanOrEqualTo(c.neededGrams * 0.95),
          reason: c.product.id);
    }
  });

  test('vegan diet excludes animal products', () {
    const req = PlanRequest(budget: 6000, people: 2, days: 5, meals: meals3, diets: {Diet.vegan});
    final r = planner.plan(req, seedTable(), seed: 3);
    for (final c in r.cart) {
      expect(c.product.tags.intersection(Diet.vegan.forbiddenTags), isEmpty, reason: c.product.id);
    }
  });

  test('gluten-free and lactose-free together', () {
    const req = PlanRequest(
        budget: 8000, people: 1, days: 7, meals: meals3, diets: {Diet.noGluten, Diet.noLactose});
    final r = planner.plan(req, seedTable(), seed: 4);
    for (final c in r.cart) {
      expect(c.product.tags.contains(ProductTag.gluten), isFalse);
      expect(c.product.tags.contains(ProductTag.dairy), isFalse);
    }
  });

  test('disliked products never appear, favourites are preferred', () {
    const req = PlanRequest(
      budget: 12000, people: 2, days: 7, meals: meals3,
      disliked: {'cabbage', 'pollock'}, favorites: {'chicken_breast', 'cheese'},
    );
    final r = planner.plan(req, seedTable(), seed: 5);
    final ids = r.cart.map((c) => c.product.id).toSet();
    expect(ids.contains('cabbage'), isFalse);
    expect(ids.contains('pollock'), isFalse);
    expect(ids.contains('chicken_breast'), isTrue);
    expect(ids.contains('cheese'), isTrue);
  });

  test('tiny budget gives a warning and the cheapest cart', () {
    const req = PlanRequest(budget: 300, people: 4, days: 14, meals: meals3);
    final r = planner.plan(req, seedTable(), seed: 6);
    expect(r.overBudget, isTrue);
    expect(r.warnings, isNotEmpty);
  });

  test('chosen shop is respected', () {
    const req = PlanRequest(budget: 5000, people: 2, days: 3, meals: meals3, shop: Shop.magnit);
    final r = planner.plan(req, seedTable(), seed: 7);
    expect(r.shop, Shop.magnit);
    expect(r.cart.every((c) => c.price.store == 'magnit'), isTrue);
  });

  test('30 days × 4 meals for 6 people computes quickly', () {
    const req = PlanRequest(
        budget: 60000, people: 6, days: 30, meals: {...meals3, MealType.snack});
    final sw = Stopwatch()..start();
    final r = planner.plan(req, seedTable(), seed: 8);
    expect(r.menu, hasLength(30));
    expect(sw.elapsedMilliseconds, lessThan(15000));
  });
}
