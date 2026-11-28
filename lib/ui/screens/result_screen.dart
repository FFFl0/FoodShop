import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/catalog.dart';
import '../../models/plan.dart';
import '../../models/product.dart';
import '../../models/recipe.dart';
import '../format.dart';
import '../widgets/product_image.dart';
import 'product_detail_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _bought = <String>{};
  bool _busy = false;

  Future<void> _regenerate(PlanResult r) async {
    setState(() => _busy = true);
    try {
      await context.read<AppState>().buildPlan(r.request);
      _bought.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _copy(PlanResult r) {
    final b = StringBuffer('Список покупок (${r.shop.title}), ≈ ${rub(r.total)}\n');
    for (final c in r.cart) {
      b.writeln('• ${c.product.name} — ${c.packs} × ${grams(c.price.packGrams)} (${rub(c.total)})');
    }
    Clipboard.setData(ClipboardData(text: b.toString().replaceAll(' ', ' ')));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Список скопирован')));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.watch<AppState>().result;
    if (r == null) return const Scaffold(body: Center(child: Text('Нет результата')));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${r.shop.title} · ${rub(r.total)}'),
          actions: [
            IconButton(
                tooltip: 'Скопировать список', icon: const Icon(Icons.copy), onPressed: () => _copy(r)),
            IconButton(
              tooltip: 'Подобрать заново',
              icon: _busy
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
              onPressed: _busy ? null : () => _regenerate(r),
            ),
          ],
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.shopping_cart_outlined), text: 'Корзина'),
            Tab(icon: Icon(Icons.restaurant_menu), text: 'Меню'),
            Tab(icon: Icon(Icons.menu_book_outlined), text: 'Рецепты'),
          ]),
        ),
        body: TabBarView(children: [
          _CartTab(result: r, bought: _bought, onToggle: (id) {
            setState(() => _bought.contains(id) ? _bought.remove(id) : _bought.add(id));
          }),
          _MenuTab(result: r),
          _RecipesTab(result: r),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
class _CartTab extends StatelessWidget {
  const _CartTab({required this.result, required this.bought, required this.onToggle});
  final PlanResult result;
  final Set<String> bought;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = result;
    final left = r.request.budget - r.total;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Card(
          margin: const EdgeInsets.all(16),
          color: r.overBudget ? theme.colorScheme.errorContainer : theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Итого ${rub(r.total)} из ${rub(r.request.budget)}',
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(r.overBudget
                    ? 'Превышение на ${rub(-left)}'
                    : 'Остаток ${rub(left)}'),
                Text('${r.request.people} ${plural(r.request.people, 'человек', 'человека', 'человек')}, '
                    '${r.request.days} ${plural(r.request.days, 'день', 'дня', 'дней')} · '
                    '≈ ${r.kcalPerPersonDay.round()} ккал на человека в день'),
                const SizedBox(height: 4),
                Text('Соль, специи и вода в расчёт не входят.', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        for (final w in r.warnings)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.warning_amber, color: theme.colorScheme.error),
              const SizedBox(width: 8),
              Expanded(child: Text(w)),
            ]),
          ),
        if (r.shopTotals.length > 1) _ShopComparison(result: r),
        for (final cat in ProductCategory.values)
          if (r.cart.any((c) => c.product.category == cat)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(cat.title, style: theme.textTheme.titleSmall),
            ),
            for (final c in r.cart.where((c) => c.product.category == cat))
              ListTile(
                contentPadding: const EdgeInsets.only(left: 4, right: 16),
                leading: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: bought.contains(c.product.id),
                      onChanged: (_) => onToggle(c.product.id),
                    ),
                    ProductImage(productId: c.product.id, url: c.price.imageUrl),
                  ],
                ),
                title: Text(
                  c.product.name,
                  style: bought.contains(c.product.id)
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
                ),
                subtitle: Text([
                  if (c.price.brand != null) c.price.brand!,
                  '${c.packs} × ${grams(c.price.packGrams)} по ${rub(c.price.price, kopecks: true)}',
                  if (c.extra) 'любимый продукт — «для себя»'
                  else 'нужно ${grams(c.neededGrams)}',
                  'цена: ${c.price.source.title}',
                ].join('\n')),
                isThreeLine: true,
                trailing: Text(rub(c.total), style: theme.textTheme.titleMedium),
                // Product card with the brand list in this store.
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ProductDetailScreen(shop: r.shop, product: c.product))),
              ),
          ],
      ],
    );
  }
}

class _ShopComparison extends StatelessWidget {
  const _ShopComparison({required this.result});
  final PlanResult result;

  @override
  Widget build(BuildContext context) {
    final entries = result.shopTotals.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return ExpansionTile(
      leading: const Icon(Icons.compare_arrows),
      title: const Text('Сравнение магазинов'),
      subtitle: Text('Выбран: ${result.shop.title}'),
      children: [
        for (final e in entries)
          ListTile(
            dense: true,
            leading: CircleAvatar(radius: 6, backgroundColor: e.key.color),
            title: Text(e.key.title),
            trailing: Text(rub(e.value),
                style: e.key == result.shop ? const TextStyle(fontWeight: FontWeight.bold) : null),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text('Меню в каждом магазине подбирается отдельно под его цены. '
              'Выбирается магазин, где в бюджет помещается больше любимых продуктов, '
              'а при равенстве — самый дешёвый.'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
class _MenuTab extends StatelessWidget {
  const _MenuTab({required this.result});
  final PlanResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: result.menu.length,
      itemBuilder: (context, i) {
        final day = result.menu[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text('День ${day.day}', style: theme.textTheme.titleMedium),
                ),
                for (final m in day.meals)
                  ListTile(
                    dense: true,
                    leading: Icon(_mealIcon(m.type)),
                    title: Text(m.recipe.name),
                    subtitle: Text(m.type.title),
                    trailing: m.recipe.minutes > 0 ? Text('${m.recipe.minutes} мин') : null,
                    onTap: () => _showRecipe(context, m.recipe, result.request.people, result.portionFactor),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

IconData _mealIcon(MealType t) => switch (t) {
      MealType.breakfast => Icons.free_breakfast_outlined,
      MealType.lunch => Icons.lunch_dining_outlined,
      MealType.dinner => Icons.dinner_dining_outlined,
      MealType.snack => Icons.apple,
    };

// ---------------------------------------------------------------------------
class _RecipesTab extends StatelessWidget {
  const _RecipesTab({required this.result});
  final PlanResult result;

  @override
  Widget build(BuildContext context) {
    final recipes = result.uniqueRecipes;
    final counts = <String, int>{};
    for (final d in result.menu) {
      for (final m in d.meals) {
        counts[m.recipe.id] = (counts[m.recipe.id] ?? 0) + 1;
      }
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final rec in recipes)
          ExpansionTile(
            title: Text(rec.name),
            subtitle: Text('${rec.mealTypes.map((m) => m.title).join(', ')} · '
                '${rec.minutes} мин · в меню ${counts[rec.id]} раз'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [_RecipeBody(recipe: rec, people: result.request.people, factor: result.portionFactor)],
          ),
      ],
    );
  }
}

void _showRecipe(BuildContext context, Recipe recipe, int people, double factor) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(recipe.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          _RecipeBody(recipe: recipe, people: people, factor: factor),
        ],
      ),
    ),
  );
}

class _RecipeBody extends StatelessWidget {
  const _RecipeBody({required this.recipe, required this.people, this.factor = 1.0});
  final Recipe recipe;
  final int people;
  final double factor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ингредиенты на $people ${plural(people, 'порцию', 'порции', 'порций')}:',
            style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        for (final i in recipe.ingredients)
          Text('• ${kProductById[i.productId]?.name ?? i.productId} — ${_amount(i, people)}'),
        const SizedBox(height: 12),
        Text('Приготовление:', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        for (var s = 0; s < recipe.steps.length; s++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('${s + 1}. ${recipe.steps[s]}'),
          ),
      ],
    );
  }

  String _amount(Ingredient i, int people) {
    final g = i.grams * people * factor;
    if (i.productId == 'eggs') {
      final n = (g / 55).round().clamp(1, 1000);
      return '$n шт';
    }
    if (const {'milk', 'kefir', 'oil'}.contains(i.productId)) {
      return grams(g).replaceAll(' г', ' мл').replaceAll(' кг', ' л');
    }
    return grams(g);
  }
}
