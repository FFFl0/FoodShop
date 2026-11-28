import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models/product.dart';
import '../../models/store.dart';
import '../format.dart';
import '../widgets/product_image.dart';

const _noBrand = 'Без бренда';

/// Product card in a store: the price used in the cart and a breakdown of
/// every variant by brand.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.shop, required this.product});
  final Shop shop;
  final Product product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<List<StorePrice>> _variants;

  @override
  void initState() {
    super.initState();
    _variants = context.read<AppState>().variants(widget.shop, widget.product);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final current = app.prices[widget.shop]?[widget.product.id];

    return Scaffold(
      appBar: AppBar(title: Text('${widget.product.name} · ${widget.shop.title}')),
      body: FutureBuilder<List<StorePrice>>(
        future: _variants,
        builder: (context, snap) {
          final variants = snap.data ?? const <StorePrice>[];
          final image = current?.imageUrl ??
              variants.map((v) => v.imageUrl).whereType<String>().firstOrNull;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductImage(productId: widget.product.id, url: image, size: 96),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.product.name, style: theme.textTheme.titleLarge),
                          if (current != null) ...[
                            const SizedBox(height: 4),
                            Text('В корзину идёт:', style: theme.textTheme.labelMedium),
                            Text(current.title ?? widget.product.name),
                            Text(
                              '${rub(current.price, kopecks: true)} · ${grams(current.packGrams)} · '
                              '${rub(current.pricePerKg)}/кг · ${current.source.title}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text('Изменить цену'),
                            onPressed: current == null
                                ? null
                                : () => showDialog<void>(
                                      context: context,
                                      builder: (_) => EditPriceDialog(
                                          shop: widget.shop, product: widget.product, price: current),
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                ..._brandSections(context, variants, current),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _brandSections(
      BuildContext context, List<StorePrice> variants, StorePrice? current) {
    final theme = Theme.of(context);
    if (variants.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Вариантов пока нет. Обновите цены магазина.'),
        ),
      ];
    }

    final groups = <String, List<StorePrice>>{};
    for (final v in variants) {
      groups.putIfAbsent(v.brand ?? _noBrand, () => []).add(v);
    }
    final ordered = groups.entries.toList()
      ..sort((a, b) {
        // "No brand" goes last, the rest by minimum price per kg.
        if (a.key == _noBrand && groups.length > 1) return 1;
        if (b.key == _noBrand && groups.length > 1) return -1;
        return a.value.first.pricePerKg.compareTo(b.value.first.pricePerKg);
      });
    final cheapest = variants.first;
    final minKg = variants.map((v) => v.pricePerKg).reduce((a, b) => a < b ? a : b);
    final maxKg = variants.map((v) => v.pricePerKg).reduce((a, b) => a > b ? a : b);
    final fromSeed = variants.every((v) => v.source == PriceSource.seed);

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          'Бренды: ${groups.keys.where((k) => k != _noBrand).length} · '
          'вариантов: ${variants.length}',
          style: theme.textTheme.titleMedium,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          minKg == maxKg
              ? 'Цена за кг: ${rub(minKg)}'
              : 'Цена за кг: от ${rub(minKg)} до ${rub(maxKg)}',
          style: theme.textTheme.bodyMedium,
        ),
      ),
      if (fromSeed)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'Примерные цены из стартовой базы. Реальные товары, бренды и фото появятся '
            'после обновления с сайта магазина.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
      for (final g in ordered) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(g.key,
                    style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
              ),
              Text('от ${rub(g.value.first.pricePerKg)}/кг', style: theme.textTheme.labelMedium),
            ],
          ),
        ),
        for (final v in g.value)
          ListTile(
            leading: ProductImage(productId: widget.product.id, url: v.imageUrl, size: 52),
            title: Text(v.title ?? widget.product.name),
            subtitle: Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${grams(v.packGrams)} · ${rub(v.pricePerKg)}/кг'),
                if (identical(v, cheapest) || v.title == cheapest.title)
                  _Tag('дешевле всех за кг', Colors.green),
                if (current != null && v.title == current.title) _Tag('в корзине', theme.colorScheme.primary),
              ],
            ),
            trailing: Text(rub(v.price, kopecks: true), style: theme.textTheme.titleMedium),
          ),
      ],
    ];
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text, style: TextStyle(fontSize: 11, color: color)),
      );
}

class EditPriceDialog extends StatefulWidget {
  const EditPriceDialog({super.key, required this.shop, required this.product, required this.price});
  final Shop shop;
  final Product product;
  final StorePrice price;

  @override
  State<EditPriceDialog> createState() => _EditPriceDialogState();
}

class _EditPriceDialogState extends State<EditPriceDialog> {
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
