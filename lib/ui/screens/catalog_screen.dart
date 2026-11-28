import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/catalog.dart';
import '../../models/product.dart';
import '../../models/store.dart';
import '../format.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  Shop _shop = Shop.pyaterochka;
  String _query = '';

  Future<void> _update({required bool all}) async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final res = await app.updatePrices(only: all ? null : {_shop});
    if (res == null) return;
    final text = res
        .map((r) => '${r.shop.title}: ${r.success ? 'найдено ${r.found} из ${r.total}' : 'ошибка'}')
        .join('\n');
    messenger.showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 6)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final prices = app.prices[_shop] ?? const {};
    final status = app.statuses[_shop];
    final q = _query.toLowerCase();
    final visible = kProducts.where((p) => q.isEmpty || p.name.toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Магазины · ${app.city.name}'),
        actions: [
          PopupMenuButton<bool>(
            icon: const Icon(Icons.sync),
            enabled: !app.updating,
            onSelected: (all) => _update(all: all),
            itemBuilder: (_) => [
              PopupMenuItem(value: false, child: Text('Обновить «${_shop.title}»')),
              const PopupMenuItem(value: true, child: Text('Обновить все магазины')),
            ],
          ),
        ],
        bottom: app.updating
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(value: app.updateProgress))
            : null,
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final s in Shop.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: s.color, radius: 6),
                      label: Text(s.title),
                      selected: s == _shop,
                      onSelected: (_) => setState(() => _shop = s),
                    ),
                  ),
              ],
            ),
          ),
          if (status != null)
            ListTile(
              dense: true,
              leading: Icon(
                status.lastError != null ? Icons.error_outline : Icons.check_circle_outline,
                color: status.lastError != null ? theme.colorScheme.error : Colors.green,
              ),
              title: Text(app.updating && app.updatingShop == _shop
                  ? 'Обновление… ${(app.updateProgress * 100).round()}%'
                  : 'Последнее успешное обновление: ${dateShort(status.lastSuccess)}'
                      '${status.lastSuccess != null ? ' (${status.found} товаров)' : ''}'),
              subtitle: status.lastError != null
                  ? Text('Последняя попытка ${dateShort(status.lastAttempt)}: ${status.lastError}\n'
                      'Используются последние загруженные цены или стартовая база.')
                  : null,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Поиск',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final cat in ProductCategory.values)
                  if (visible.any((p) => p.category == cat)) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(cat.title, style: theme.textTheme.titleSmall),
                    ),
                    for (final p in visible.where((p) => p.category == cat))
                      if (prices[p.id] != null) _PriceTile(shop: _shop, product: p, price: prices[p.id]!),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({required this.shop, required this.product, required this.price});
  final Shop shop;
  final Product product;
  final StorePrice price;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = switch (price.source) {
      PriceSource.scraped => Colors.green,
      PriceSource.manual => Colors.orange,
      PriceSource.seed => Colors.grey,
    };
    return ListTile(
      title: Text(product.name),
      subtitle: Text([
        if (price.title != null && price.title != product.name) price.title!,
        '${grams(price.packGrams)} · ${rub(price.pricePerKg)}/кг',
        if (price.updatedAt != null) 'обновлено ${dateShort(price.updatedAt)}',
      ].join('\n')),
      isThreeLine: price.title != null && price.title != product.name,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(rub(price.price, kopecks: true), style: theme.textTheme.titleMedium),
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(price.source.title, style: TextStyle(fontSize: 11, color: badgeColor)),
          ),
        ],
      ),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _EditPriceDialog(shop: shop, product: product, price: price),
      ),
    );
  }
}

class _EditPriceDialog extends StatefulWidget {
  const _EditPriceDialog({required this.shop, required this.product, required this.price});
  final Shop shop;
  final Product product;
  final StorePrice price;

  @override
  State<_EditPriceDialog> createState() => _EditPriceDialogState();
}

class _EditPriceDialogState extends State<_EditPriceDialog> {
  late final _price = TextEditingController(text: widget.price.price.toStringAsFixed(2));
  late final _grams = TextEditingController(text: '${widget.price.packGrams}');

  @override
  void dispose() {
    _price.dispose();
    _grams.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    return AlertDialog(
      title: Text('${widget.product.name} · ${widget.shop.title}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Цена', suffixText: '₽'),
          ),
          TextField(
            controller: _grams,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Размер упаковки', suffixText: 'г / мл'),
          ),
          const SizedBox(height: 8),
          const Text('Цена, введённая вручную, не перезаписывается при обновлении с сайта.',
              style: TextStyle(fontSize: 12)),
        ],
      ),
      actions: [
        if (widget.price.source != PriceSource.seed)
          TextButton(
            onPressed: () {
              app.resetPrice(widget.shop, widget.product);
              Navigator.pop(context);
            },
            child: const Text('Сбросить'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        FilledButton(
          onPressed: () {
            final p = double.tryParse(_price.text.replaceAll(',', '.'));
            final g = int.tryParse(_grams.text);
            if (p == null || p <= 0 || g == null || g <= 0) return;
            app.setManualPrice(widget.shop, widget.product, p, g);
            Navigator.pop(context);
          },
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
