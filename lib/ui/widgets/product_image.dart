import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/brands.dart';

/// Product photo from the store site (cached on the device). If there is
/// no photo or it failed to load, shows the product icon.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.productId, this.url, this.size = 48});

  final String productId;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = _EmojiBox(emoji: kProductEmoji[productId] ?? '🛒', size: size);
    final u = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.2),
      child: SizedBox(
        width: size,
        height: size,
        child: u == null || u.isEmpty
            ? fallback
            : ColoredBox(
                color: Colors.white,
                child: CachedNetworkImage(
                  imageUrl: u,
                  fit: BoxFit.contain,
                  memCacheWidth: (size * 3).round(),
                  fadeInDuration: const Duration(milliseconds: 150),
                  placeholder: (_, _) => fallback,
                  errorWidget: (_, _, _) => fallback,
                ),
              ),
      ),
    );
  }
}

class _EmojiBox extends StatelessWidget {
  const _EmojiBox({required this.emoji, required this.size});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.55))),
    );
  }
}
