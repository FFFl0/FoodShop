enum MealType {
  breakfast('Завтрак'),
  lunch('Обед'),
  dinner('Ужин'),
  snack('Перекус');

  final String title;
  const MealType(this.title);
}

class Ingredient {
  final String productId;

  /// Grams per serving.
  final double grams;
  const Ingredient(this.productId, this.grams);
}

class Recipe {
  final String id;
  final String name;
  final Set<MealType> mealTypes;
  final List<Ingredient> ingredients;
  final List<String> steps;
  final int minutes;

  const Recipe({
    required this.id,
    required this.name,
    required this.mealTypes,
    required this.ingredients,
    required this.steps,
    required this.minutes,
  });
}
