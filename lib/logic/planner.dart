import 'dart:math';

import '../models/plan.dart';
import '../models/product.dart';
import '../models/recipe.dart';
import '../models/store.dart';

/// Product prices: shop -> productId -> price.
typedef PriceTable = Map<Shop, Map<String, StorePrice>>;

/// Calorie norm for an adult, per day.
const double kDailyKcal = 2000;

/// Share of the daily calories per meal.
const Map<MealType, double> kMealKcalShare = {
  MealType.breakfast: 0.25,
  MealType.lunch: 0.35,
  MealType.dinner: 0.30,
  MealType.snack: 0.10,
};

/// Servings can be at most this many times the recipe's base amount.
const double kMaxPortionFactor = 1.6;

/// Picks the menu and cart for budget, number of people, duration,
/// diet and preferences.
///
/// Algorithm:
///  1. Filter out recipes containing disliked products, products the diet
///     forbids, or products with no price in the store.
///  2. Greedily fill meal slots (day × meal), weighing favourite products,
///     the per-serving cost and variety (penalty for repeats).
///  3. Build the cart: sum the grams of every product for all servings and
///     round up to whole packages.
///  4. If over budget, swap the most expensive dishes for cheaper ones
///     (checking the real cart total, including packages shared between
///     dishes).
///  5. If there is money left, swap in dishes with favourite products and
///     add favourite products to the cart "for yourself".
class Planner {
  final List<Product> products;
  final List<Recipe> recipes;
  final Map<String, Product> _byId;

  Planner({required this.products, required this.recipes})
      : _byId = {for (final p in products) p.id: p};

  PlanResult plan(PlanRequest req, PriceTable prices, {int seed = 0}) {
    final shops = req.shop != null ? [req.shop!] : prices.keys.toList();
    final results = <Shop, PlanResult>{};
    for (final shop in shops) {
      final table = prices[shop];
      if (table == null || table.isEmpty) continue;
      results[shop] = _planForShop(req, shop, table, Random(seed));
    }
    if (results.isEmpty) {
      throw StateError('Нет цен ни для одного магазина');
    }
    final sorted = results.values.toList()
      ..sort((a, b) {
        if (a.overBudget != b.overBudget) return a.overBudget ? 1 : -1;
        // Within budget: more favourites first, then the cheaper one.
        final fa = _favoriteHits(a), fb = _favoriteHits(b);
        if (fa != fb) return fb.compareTo(fa);
        return a.total.compareTo(b.total);
      });
    final best = sorted.first;
    return PlanResult(
      request: best.request,
      shop: best.shop,
      cart: best.cart,
      menu: best.menu,
      total: best.total,
      kcalPerPersonDay: best.kcalPerPersonDay,
      portionFactor: best.portionFactor,
      warnings: best.warnings,
      shopTotals: req.shop == null
          ? {for (final r in results.values) r.shop: r.total}
          : const {},
    );
  }

  int _favoriteHits(PlanResult r) {
    final fav = r.request.favorites;
    var n = 0;
    for (final d in r.menu) {
      for (final m in d.meals) {
        n += m.recipe.ingredients.where((i) => fav.contains(i.productId)).length;
      }
    }
    return n + r.cart.where((c) => c.extra).length;
  }

  // ---------------------------------------------------------------------------

  PlanResult _planForShop(
      PlanRequest req, Shop shop, Map<String, StorePrice> table, Random rng) {
    final warnings = <String>[];
    final forbidden = req.diets.expand((d) => d.forbiddenTags).toSet();

    bool productAllowed(String id) {
      final p = _byId[id];
      if (p == null) return false;
      if (req.disliked.contains(id)) return false;
      if (p.tags.any(forbidden.contains)) return false;
      return table.containsKey(id);
    }

    double servingCost(Recipe r) {
      var c = 0.0;
      for (final i in r.ingredients) {
        final sp = table[i.productId]!;
        c += i.grams / sp.packGrams * sp.price;
      }
      return c;
    }

    int favScore(Recipe r) =>
        r.ingredients.where((i) => req.favorites.contains(i.productId)).length;

    final mealOrder = MealType.values.where(req.meals.contains).toList();
    final candidates = <MealType, List<Recipe>>{};
    final cost = <String, double>{};
    for (final type in mealOrder) {
      final list = recipes
          .where((r) =>
              r.mealTypes.contains(type) &&
              r.ingredients.every((i) => productAllowed(i.productId)))
          .toList();
      if (list.isEmpty) {
        warnings.add('Не нашлось блюд для «${type.title}» с учётом ограничений — приём пищи пропущен.');
        continue;
      }
      candidates[type] = list;
      for (final r in list) {
        cost[r.id] = servingCost(r);
      }
    }

    // Slots: (day, meal type) -> recipe.
    final slots = <_Slot>[];
    for (var d = 0; d < req.days; d++) {
      for (final type in mealOrder) {
        if (candidates.containsKey(type)) slots.add(_Slot(d, type));
      }
    }

    // Target cost per serving — so we aim for the budget from the start.
    final targetPerServing =
        slots.isEmpty ? 0.0 : req.budget / (slots.length * req.people);

    double utility(Recipe r, _Slot slot, List<_Slot> assigned) {
      var u = 2.0 * favScore(r) + rng.nextDouble() * 1.2;
      final c = cost[r.id]!;
      if (c > targetPerServing) u -= 3.0 * (c / targetPerServing - 1);
      // Variety: penalty for repeats, especially on adjacent days.
      for (final s in assigned) {
        if (s.recipe?.id != r.id) continue;
        final gap = (slot.day - s.day).abs();
        u -= gap == 0 ? 10 : (gap == 1 ? 3.5 : 2.0);
      }
      return u;
    }

    for (final slot in slots) {
      final list = candidates[slot.type]!;
      Recipe? best;
      var bestU = double.negativeInfinity;
      for (final r in list) {
        final u = utility(r, slot, slots);
        if (u > bestU) {
          bestU = u;
          best = r;
        }
      }
      slot.recipe = best;
    }

    var factor = 1.0;
    var cart = _buildCart(slots, req, table, factor);
    var total = _total(cart);

    // ---- Fitting the budget
    var guard = 0;
    while (total > req.budget && guard++ < 400) {
      final ranked = [...slots]
        ..sort((a, b) => cost[b.recipe!.id]!.compareTo(cost[a.recipe!.id]!));
      _Slot? swapSlot;
      Recipe? swapTo;
      var bestTotal = total;
      for (final slot in ranked.take(6)) {
        final cur = slot.recipe!;
        for (final r in candidates[slot.type]!) {
          if (r.id == cur.id) continue;
          slot.recipe = r;
          final t = _total(_buildCart(slots, req, table, factor));
          if (t < bestTotal - 0.01) {
            bestTotal = t;
            swapSlot = slot;
            swapTo = r;
          }
        }
        slot.recipe = cur;
      }
      if (swapSlot == null) break;
      swapSlot.recipe = swapTo;
      cart = _buildCart(slots, req, table, factor);
      total = _total(cart);
    }
    if (total > req.budget) {
      warnings.add('Бюджета не хватает: самая экономная корзина в «${shop.title}» '
          'стоит ≈ ${total.round()} ₽. Увеличьте бюджет, уменьшите срок или число приёмов пищи.');
    }

    // ---- Upgrade with favourite products if there's money left
    if (req.favorites.isNotEmpty && total < req.budget) {
      final order = [...slots]..shuffle(rng);
      for (final slot in order) {
        final cur = slot.recipe!;
        final better = candidates[slot.type]!
            .where((r) => favScore(r) > favScore(cur))
            .toList()
          ..sort((a, b) => favScore(b).compareTo(favScore(a)));
        for (final r in better) {
          final repeatsNearby = slots.any((s) =>
              s != slot && s.recipe?.id == r.id && (s.day - slot.day).abs() <= 1);
          if (repeatsNearby) continue;
          slot.recipe = r;
          final t = _total(_buildCart(slots, req, table, factor));
          if (t <= req.budget) {
            total = t;
            break;
          }
          slot.recipe = cur;
        }
      }
      cart = _buildCart(slots, req, table, factor);
      total = _total(cart);
    }

    // ---- Portions by calories: if the menu is "light", scale servings up
    // to the norm while the budget allows.
    final baseKcal = _kcalPerDay(slots, req.days);
    final targetKcal = mealOrder.fold(0.0, (s, m) => s + kMealKcalShare[m]!) * kDailyKcal;
    if (total <= req.budget && baseKcal > 0 && baseKcal < targetKcal * 0.95) {
      var f = min(kMaxPortionFactor, targetKcal / baseKcal);
      while (f > 1.0) {
        final c = _buildCart(slots, req, table, f);
        final t = _total(c);
        if (t <= req.budget) {
          factor = f;
          cart = c;
          total = t;
          break;
        }
        f -= 0.05;
      }
      if (factor == 1.0 && targetKcal / baseKcal > 1.1) {
        warnings.add('Бюджет позволяет только небольшие порции '
            '(≈ ${baseKcal.round()} ккал при норме ≈ ${targetKcal.round()}).');
      }
    }

    if (req.favorites.isNotEmpty && total < req.budget) {
      // Favourite products not yet in the cart — one pack "for yourself".
      final inCart = cart.map((c) => c.product.id).toSet();
      for (final id in req.favorites) {
        if (inCart.contains(id) || !productAllowed(id)) continue;
        final sp = table[id]!;
        if (total + sp.price <= req.budget) {
          cart.add(CartItem(
              product: _byId[id]!, price: sp, packs: 1, neededGrams: 0, extra: true));
          total += sp.price;
        }
      }
    }

    // ---- Menu
    final menu = <MenuDay>[
      for (var d = 0; d < req.days; d++)
        MenuDay(d + 1, [
          for (final s in slots.where((s) => s.day == d)) PlannedMeal(s.type, s.recipe!),
        ]),
    ];

    cart.sort((a, b) {
      final c = a.product.category.index.compareTo(b.product.category.index);
      return c != 0 ? c : a.product.name.compareTo(b.product.name);
    });

    return PlanResult(
      request: req,
      shop: shop,
      cart: cart,
      menu: menu,
      total: total,
      kcalPerPersonDay: _kcalPerDay(slots, req.days) * factor,
      portionFactor: factor,
      warnings: warnings,
    );
  }

  double _kcalPerDay(List<_Slot> slots, int days) {
    if (days == 0) return 0;
    var kcal = 0.0;
    for (final s in slots) {
      for (final i in s.recipe!.ingredients) {
        kcal += i.grams * _byId[i.productId]!.kcal / 100;
      }
    }
    return kcal / days;
  }

  List<CartItem> _buildCart(List<_Slot> slots, PlanRequest req,
      Map<String, StorePrice> table, double factor) {
    final grams = <String, double>{};
    for (final s in slots) {
      for (final i in s.recipe!.ingredients) {
        grams[i.productId] = (grams[i.productId] ?? 0) + i.grams * req.people * factor;
      }
    }
    return [
      for (final e in grams.entries)
        () {
          final sp = table[e.key]!;
          // 5% tolerance: don't buy a whole extra pack because of a couple of grams.
          final packs = max(1, (e.value / sp.packGrams - 0.05).ceil());
          return CartItem(
              product: _byId[e.key]!, price: sp, packs: packs, neededGrams: e.value);
        }(),
    ];
  }

  double _total(List<CartItem> cart) =>
      cart.fold(0.0, (sum, c) => sum + c.total);
}

class _Slot {
  final int day;
  final MealType type;
  Recipe? recipe;
  _Slot(this.day, this.type);
}
