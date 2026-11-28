import 'product.dart';
import 'recipe.dart';
import 'store.dart';

enum Diet {
  vegetarian('Вегетарианство', {ProductTag.meat, ProductTag.fish}),
  vegan('Веганство',
      {ProductTag.meat, ProductTag.fish, ProductTag.dairy, ProductTag.egg}),
  noLactose('Без лактозы', {ProductTag.dairy}),
  noGluten('Без глютена', {ProductTag.gluten});

  final String title;
  final Set<String> forbiddenTags;
  const Diet(this.title, this.forbiddenTags);
}

/// User's selection parameters.
class PlanRequest {
  final double budget;
  final int people;
  final int days;
  final Set<MealType> meals;
  final Set<Diet> diets;
  final Set<String> favorites;
  final Set<String> disliked;

  /// null = automatically pick the cheapest store.
  final Shop? shop;

  const PlanRequest({
    required this.budget,
    required this.people,
    required this.days,
    required this.meals,
    this.diets = const {},
    this.favorites = const {},
    this.disliked = const {},
    this.shop,
  });

  Map<String, Object?> toJson() => {
        'budget': budget,
        'people': people,
        'days': days,
        'meals': meals.map((m) => m.name).toList(),
        'diets': diets.map((d) => d.name).toList(),
        'favorites': favorites.toList(),
        'disliked': disliked.toList(),
        'shop': shop?.name,
      };

  factory PlanRequest.fromJson(Map<String, dynamic> j) => PlanRequest(
        budget: (j['budget'] as num?)?.toDouble() ?? 5000,
        people: (j['people'] as num?)?.toInt() ?? 2,
        days: (j['days'] as num?)?.toInt() ?? 7,
        meals: ((j['meals'] as List?) ?? const ['breakfast', 'lunch', 'dinner'])
            .map((e) => MealType.values.where((m) => m.name == e))
            .expand((e) => e)
            .toSet(),
        diets: ((j['diets'] as List?) ?? const [])
            .map((e) => Diet.values.where((d) => d.name == e))
            .expand((e) => e)
            .toSet(),
        favorites: ((j['favorites'] as List?) ?? const []).cast<String>().toSet(),
        disliked: ((j['disliked'] as List?) ?? const []).cast<String>().toSet(),
        shop: Shop.byName(j['shop'] as String?),
      );
}

/// A cart line item.
class CartItem {
  final Product product;
  final StorePrice price;
  final int packs;

  /// How many grams the menu actually needs.
  final double neededGrams;

  /// Added as a favourite product (not tied to a recipe).
  final bool extra;

  const CartItem({
    required this.product,
    required this.price,
    required this.packs,
    required this.neededGrams,
    this.extra = false,
  });

  double get total => price.price * packs;
}

class PlannedMeal {
  final MealType type;
  final Recipe recipe;
  const PlannedMeal(this.type, this.recipe);
}

class MenuDay {
  final int day;
  final List<PlannedMeal> meals;
  const MenuDay(this.day, this.meals);
}

class PlanResult {
  final PlanRequest request;
  final Shop shop;
  final List<CartItem> cart;
  final List<MenuDay> menu;
  final double total;

  /// Calories per person per day (estimate).
  final double kcalPerPersonDay;

  /// Serving multiplier relative to the base recipe (for the calorie norm).
  final double portionFactor;

  /// Totals for all stores (when the store was picked automatically).
  final Map<Shop, double> shopTotals;
  final List<String> warnings;

  const PlanResult({
    required this.request,
    required this.shop,
    required this.cart,
    required this.menu,
    required this.total,
    required this.kcalPerPersonDay,
    this.portionFactor = 1.0,
    this.shopTotals = const {},
    this.warnings = const [],
  });

  bool get overBudget => total > request.budget;

  List<Recipe> get uniqueRecipes {
    final seen = <String>{};
    final out = <Recipe>[];
    for (final d in menu) {
      for (final m in d.meals) {
        if (seen.add(m.recipe.id)) out.add(m.recipe);
      }
    }
    return out;
  }
}
