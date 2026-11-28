import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/catalog.dart';
import '../../models/plan.dart';
import '../../models/recipe.dart';
import '../../models/store.dart';
import '../format.dart';
import 'product_picker_screen.dart';
import 'result_screen.dart';

class PlanFormScreen extends StatefulWidget {
  const PlanFormScreen({super.key});

  @override
  State<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends State<PlanFormScreen> {
  late final TextEditingController _budget;
  late int _people;
  late int _days;
  late Set<MealType> _meals;
  late Set<Diet> _diets;
  late Set<String> _favorites;
  late Set<String> _disliked;
  Shop? _shop;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final r = context.read<AppState>().settings.lastRequest;
    _budget = TextEditingController(text: r.budget.round().toString());
    _people = r.people;
    _days = r.days;
    _meals = {...r.meals};
    _diets = {...r.diets};
    _favorites = {...r.favorites};
    _disliked = {...r.disliked};
    _shop = r.shop;
  }

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final budget = double.tryParse(_budget.text.replaceAll(RegExp(r'\s'), ''));
    if (budget == null || budget <= 0) {
      _snack('Укажите бюджет');
      return;
    }
    if (_meals.isEmpty) {
      _snack('Выберите хотя бы один приём пищи');
      return;
    }
    final req = PlanRequest(
      budget: budget,
      people: _people,
      days: _days,
      meals: _meals,
      diets: _diets,
      favorites: _favorites,
      disliked: _disliked,
      shop: _shop,
    );
    setState(() => _busy = true);
    try {
      await context.read<AppState>().buildPlan(req);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ResultScreen()));
    } catch (e) {
      _snack('Не удалось подобрать: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> _pick({required bool favorites}) async {
    final picked = await Navigator.of(context).push<Set<String>>(MaterialPageRoute(
      builder: (_) => ProductPickerScreen(
        title: favorites ? 'Любимые продукты' : 'Нелюбимые продукты',
        selected: favorites ? _favorites : _disliked,
        disabled: favorites ? _disliked : _favorites,
      ),
    ));
    if (picked != null) {
      setState(() => favorites ? _favorites = picked : _disliked = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final perPersonDay = (double.tryParse(_budget.text) ?? 0) / (_people * _days);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Подбор корзины'),
        bottom: app.updating
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(value: app.updateProgress))
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          TextField(
            controller: _budget,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Бюджет на корзину',
              suffixText: '₽',
              border: const OutlineInputBorder(),
              helperText: perPersonDay.isFinite && perPersonDay > 0
                  ? '≈ ${rub(perPersonDay)} на человека в день'
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          _Stepper(
            icon: Icons.people_outline,
            label: 'Количество человек',
            value: _people,
            min: 1,
            max: 12,
            format: (v) => '$v',
            onChanged: (v) => setState(() => _people = v),
          ),
          _Stepper(
            icon: Icons.calendar_month_outlined,
            label: 'На какой срок',
            value: _days,
            min: 1,
            max: 30,
            format: (v) => '$v ${plural(v, 'день', 'дня', 'дней')}',
            onChanged: (v) => setState(() => _days = v),
          ),
          const SizedBox(height: 12),
          Text('Приёмы пищи', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final m in MealType.values)
                FilterChip(
                  label: Text(m.title),
                  selected: _meals.contains(m),
                  onSelected: (v) => setState(() => v ? _meals.add(m) : _meals.remove(m)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Диета и ограничения', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final d in Diet.values)
                FilterChip(
                  label: Text(d.title),
                  selected: _diets.contains(d),
                  onSelected: (v) => setState(() => v ? _diets.add(d) : _diets.remove(d)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _ProductsField(
            title: 'Любимые продукты',
            icon: Icons.favorite_outline,
            color: Colors.pink,
            ids: _favorites,
            onTap: () => _pick(favorites: true),
            onRemove: (id) => setState(() => _favorites.remove(id)),
          ),
          const SizedBox(height: 8),
          _ProductsField(
            title: 'Нелюбимые продукты',
            icon: Icons.block,
            color: Colors.blueGrey,
            ids: _disliked,
            onTap: () => _pick(favorites: false),
            onRemove: (id) => setState(() => _disliked.remove(id)),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Shop?>(
            initialValue: _shop,
            decoration: const InputDecoration(
                labelText: 'Магазин', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: null, child: Text('Автоматически — самый выгодный')),
              for (final s in Shop.values) DropdownMenuItem(value: s, child: Text(s.title)),
            ],
            onChanged: (v) => setState(() => _shop = v),
          ),
          const SizedBox(height: 8),
          Text(
            'Город: ${app.city.name}. Цены: ${_pricesNote(app)}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _submit,
        icon: _busy
            ? const SizedBox(
                width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.auto_awesome),
        label: const Text('Подобрать'),
      ),
    );
  }

  String _pricesNote(AppState app) {
    final dates = app.statuses.values.map((s) => s.lastSuccess).whereType<DateTime>().toList();
    if (dates.isEmpty) return 'стартовая база (сайты ещё не загружались)';
    dates.sort();
    return 'обновлены ${dateShort(dates.last)}';
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.format,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final int value, min, max;
  final String Function(int) format;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.outlined(
            icon: const Icon(Icons.remove),
            onPressed: value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 72,
            child: Text(format(value),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton.outlined(
            icon: const Icon(Icons.add),
            onPressed: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _ProductsField extends StatelessWidget {
  const _ProductsField({
    required this.title,
    required this.icon,
    required this.color,
    required this.ids,
    required this.onTap,
    required this.onRemove,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Set<String> ids;
  final VoidCallback onTap;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
                const Icon(Icons.chevron_right),
              ]),
              if (ids.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Не выбрано — нажмите, чтобы выбрать',
                      style: Theme.of(context).textTheme.bodySmall),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final id in ids)
                        if (kProductById[id] != null)
                          InputChip(
                            label: Text(kProductById[id]!.name),
                            onDeleted: () => onRemove(id),
                            visualDensity: VisualDensity.compact,
                          ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
