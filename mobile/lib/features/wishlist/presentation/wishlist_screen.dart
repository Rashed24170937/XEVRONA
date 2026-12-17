import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({
    required this.products,
    required this.isBangla,
    required this.onOpenProduct,
    required this.onRemove,
    required this.onAddToCart,
    super.key,
  });

  final List<Map<String, dynamic>> products;
  final bool isBangla;
  final ValueChanged<Map<String, dynamic>> onOpenProduct;
  final ValueChanged<Map<String, dynamic>> onRemove;
  final ValueChanged<Map<String, dynamic>> onAddToCart;

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late List<Map<String, dynamic>> _products;

  @override
  void initState() {
    super.initState();
    _products = List<Map<String, dynamic>>.from(widget.products);
  }

  String tr(String en, String bn) => widget.isBangla ? bn : en;

  int number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Wishlist', 'পছন্দের তালিকা'))),
      body: _products.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.favorite_border,
                      size: 58,
                      color: AppTheme.navySoft,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      tr(
                        'Your wishlist is empty.',
                        'আপনার পছন্দের তালিকা খালি।',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(
                        'Save products you would like to revisit.',
                        'পরে দেখতে চান এমন পণ্য এখানে সংরক্ষণ করুন।',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _products.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final product = _products[index];
                final name = product['name']?.toString() ?? '';
                final price = number(product['price']);
                final variants = product['variants'];
                final variantStock = variants is List
                    ? variants
                        .whereType<Map>()
                        .fold<int>(
                          0,
                          (total, variant) => total + number(variant['stock']),
                        )
                    : 0;
                final stock = variants is List && variants.isNotEmpty
                    ? variantStock
                    : number(product['stock']);
                final stockLabel = stock > 0
                    ? tr('In stock', 'স্টকে আছে')
                    : tr('Out of stock', 'স্টক শেষ');
                final images = product['images'];
                final image = images is List && images.isNotEmpty
                    ? images.first.toString()
                    : '';

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    leading: SizedBox(
                      width: 58,
                      height: 58,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: image.isEmpty
                            ? const ColoredBox(
                                color: Color(0xFFECEAE3),
                                child: Icon(Icons.image_outlined),
                              )
                            : Image.network(
                                image,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(
                                  color: Color(0xFFECEAE3),
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                      ),
                    ),
                    title: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('৳$price BDT • $stockLabel'),
                    onTap: () => widget.onOpenProduct(product),
                    trailing: PopupMenuButton<String>(
                      tooltip: tr('Product actions', 'পণ্যের কাজ'),
                      onSelected: (value) {
                        if (value == 'remove') {
                          setState(
                            () => _products.removeWhere(
                              (item) =>
                                  item['id']?.toString() ==
                                  product['id']?.toString(),
                            ),
                          );
                          widget.onRemove(product);
                        }
                        if (value == 'cart' && stock > 0) {
                          widget.onAddToCart(product);
                        }
                      },
                      itemBuilder: (_) => [
                        if (stock > 0)
                          PopupMenuItem(
                            value: 'cart',
                            child: Text(tr('Add to cart', 'কার্টে যোগ করুন')),
                          ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(tr('Remove', 'সরিয়ে ফেলুন')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
