import 'package:material_ui/material_ui.dart';

import '../../data/catalog.dart';
import '../../models/product.dart';
import '../widgets/product_image.dart';

/// Multi-select from the product catalog with search.
class ProductPickerScreen extends StatefulWidget {
  const ProductPickerScreen({
    super.key,
    required this.title,
    required this.selected,
    this.disabled = const {},
  });

  final String title;
  final Set<String> selected;

  /// Already selected in the opposite list (favourite ↔ disliked).
  final Set<String> disabled;

  @override
  State<ProductPickerScreen> createState() => _ProductPickerScreenState();
}

class _ProductPickerScreenState extends State<ProductPickerScreen> {
  late final Set<String> _sel = {...widget.selected};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final visible = kProducts.where((p) => q.isEmpty || p.name.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _sel),
            child: Text('Готово (${_sel.length})'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SearchBar(
              hintText: 'Поиск продукта',
              leading: const Icon(Icons.search),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
        ),
      ),
      body: ListView(
        children: [
          for (final cat in ProductCategory.values)
            if (visible.any((p) => p.category == cat)) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(cat.title, style: Theme.of(context).textTheme.titleSmall),
              ),
              for (final p in visible.where((p) => p.category == cat))
                CheckboxListTile(
                  secondary: ProductImage(productId: p.id, size: 40),
                  value: _sel.contains(p.id),
                  title: Text(p.name),
                  subtitle: widget.disabled.contains(p.id)
                      ? const Text('уже в другом списке')
                      : null,
                  onChanged: widget.disabled.contains(p.id)
                      ? null
                      : (v) => setState(() => v == true ? _sel.add(p.id) : _sel.remove(p.id)),
                ),
            ],
        ],
      ),
    );
  }
}
