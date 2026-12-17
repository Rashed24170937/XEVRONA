import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    required this.product,
    required this.apiClient,
    required this.isBangla,
    required this.onAddToCart,
    required this.isWishlisted,
    required this.onToggleWishlist,
    super.key,
  });

  final Map<String, dynamic> product;
  final ApiClient apiClient;
  final bool isBangla;
  final void Function(int quantity, String? variantId, int unitPrice)
      onAddToCart;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _imageIndex = 0;
  int _quantity = 1;
  late bool _isWishlisted = widget.isWishlisted;
  String? _selectedColor;
  String? _selectedSize;
  final TextEditingController _reviewCommentController =
      TextEditingController();
  List<Map<String, dynamic>> _reviews = [];
  double _averageRating = 0;
  int _reviewCount = 0;
  int _reviewRating = 5;
  bool _reviewsLoading = true;
  String? _reviewsError;
  bool _reviewSubmitting = false;

  String tr(String en, String bn) => widget.isBangla ? bn : en;

  @override
  void initState() {
    super.initState();
    _loadReviews();
    final raw = widget.product['variants'];
    if (raw is List && raw.whereType<Map>().isNotEmpty) {
      final first = raw.whereType<Map>().first;
      _selectedColor = (first['color'] ?? first['colour'] ?? '').toString();
      _selectedSize = (first['size'] ?? '').toString();
    }
  }

  @override
  void dispose() {
    _reviewCommentController.dispose();
    super.dispose();
  }

  Future<void> _loadReviews() async {
    final id = widget.product['id']?.toString() ?? '';
    if (id.isEmpty) {
      if (mounted) setState(() => _reviewsLoading = false);
      return;
    }
    try {
      final result = await widget.apiClient.get(
        '/api/mobile/products/${Uri.encodeComponent(id)}/reviews',
      );
      if (!mounted) return;
      final raw = result['reviews'];
      setState(() {
        _reviews = raw is List
            ? raw
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : [];
        _averageRating = (result['averageRating'] as num?)?.toDouble() ?? 0;
        _reviewCount = result['reviewCount'] is num
            ? (result['reviewCount'] as num).toInt()
            : 0;
        _reviewsLoading = false;
        _reviewsError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _reviewsLoading = false;
          _reviewsError = tr(
            'Reviews could not be loaded. Check your connection and try again.',
            'রিভিউ লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
          );
        });
      }
    }
  }

  Future<void> _submitReview() async {
    final id = widget.product['id']?.toString() ?? '';
    if (id.isEmpty || _reviewSubmitting) return;
    setState(() => _reviewSubmitting = true);
    try {
      await widget.apiClient.post(
        '/api/mobile/products/${Uri.encodeComponent(id)}/reviews',
        body: {
          'rating': _reviewRating,
          'comment': _reviewCommentController.text.trim(),
        },
      );
      _reviewCommentController.clear();
      await _loadReviews();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(tr('Your verified review was saved.',
                'আপনার যাচাইকৃত রিভিউ সংরক্ষিত হয়েছে।'))),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.statusCode == 401
          ? tr('Sign in to submit a review.', 'রিভিউ দিতে আগে লগইন করুন।')
          : error.statusCode == 403
              ? tr(
                  'A delivered and paid order for this product is required.',
                  'এই পণ্যের ডেলিভারি সম্পন্ন ও পরিশোধিত অর্ডার প্রয়োজন।',
                )
              : error.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                tr('Could not submit your review.', 'রিভিউ জমা দেওয়া যায়নি।'))),
      );
    } finally {
      if (mounted) setState(() => _reviewSubmitting = false);
    }
  }

  int number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  List<String> get images {
    final raw = widget.product['images'];
    if (raw is List) {
      return raw
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .take(5)
          .toList();
    }
    return [];
  }

  List<Map<String, dynamic>> get variants {
    final raw = widget.product['variants'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<String> get colors => variants
      .map((v) => (v['color'] ?? v['colour'] ?? '').toString())
      .where((v) => v.isNotEmpty)
      .toSet()
      .toList();
  List<String> get sizes => variants
      .where(
        (v) =>
            _selectedColor == null ||
            (v['color'] ?? v['colour'] ?? '').toString() == _selectedColor,
      )
      .map((v) => (v['size'] ?? '').toString())
      .where((v) => v.isNotEmpty)
      .toSet()
      .toList();

  Map<String, dynamic>? get selectedVariant {
    if (variants.isEmpty) return null;
    for (final variant in variants) {
      if ((_selectedColor == null ||
              (variant['color'] ?? variant['colour'] ?? '').toString() ==
                  _selectedColor) &&
          (_selectedSize == null ||
              (variant['size'] ?? '').toString() == _selectedSize)) {
        return variant;
      }
    }
    return null;
  }

  int get price => variants.isEmpty
      ? number(widget.product['price'])
      : number(selectedVariant?['price']);
  String? get selectedVariantId => selectedVariant?['id']?.toString();
  int get stock => variants.isEmpty
      ? number(widget.product['stock'])
      : number(selectedVariant?['stock']);

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final name = product['name']?.toString() ?? '';
    final variantImage = selectedVariant?['image']?.toString() ?? '';
    final selectedImage = variantImage.isNotEmpty
        ? variantImage
        : (images.isEmpty
            ? ''
            : images[_imageIndex.clamp(0, images.length - 1)]);
    return Scaffold(
      appBar: AppBar(
        title: const Text('XEVRONA'),
        actions: [
          IconButton(
            tooltip: tr('Wishlist', 'পছন্দের তালিকা'),
            onPressed: () {
              setState(() => _isWishlisted = !_isWishlisted);
              widget.onToggleWishlist();
            },
            icon: Icon(
              _isWishlisted ? Icons.favorite : Icons.favorite_border,
              color: _isWishlisted ? AppTheme.sale : null,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 18),
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: selectedImage.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFFECEAE3),
                      child: Icon(
                        Icons.image_outlined,
                        size: 64,
                        color: AppTheme.navy,
                      ),
                    )
                  : Image.network(
                      selectedImage,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFECEAE3),
                        child: Icon(Icons.broken_image_outlined, size: 56),
                      ),
                    ),
            ),
            if (images.length > 1)
              SizedBox(
                height: 76,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => setState(() => _imageIndex = i),
                    child: Container(
                      width: 60,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _imageIndex == i
                              ? AppTheme.navy
                              : Colors.transparent,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.network(
                        images[i],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '৳$price BDT',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFB83B32),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stock > 0
                        ? tr(
                            'Available • $stock in stock',
                            'পাওয়া যাচ্ছে • স্টকে $stockটি',
                          )
                        : tr('Out of stock', 'স্টক শেষ'),
                    style: TextStyle(
                      color: stock > 0 ? Colors.green.shade700 : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Divider(height: 28),
                  if (colors.isNotEmpty) ...[
                    Text(
                      tr('Colour', 'রঙ'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: colors
                          .map(
                            (c) => ChoiceChip(
                              label: Text(c),
                              selected: _selectedColor == c,
                              onSelected: (_) => setState(() {
                                _selectedColor = c;
                                _selectedSize =
                                    sizes.isEmpty ? null : sizes.first;
                                _imageIndex = 0;
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (sizes.isNotEmpty) ...[
                    Text(
                      tr('Size', 'সাইজ'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: sizes
                          .map(
                            (s) => ChoiceChip(
                              label: Text(s),
                              selected: _selectedSize == s,
                              onSelected: (_) =>
                                  setState(() => _selectedSize = s),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (variants.isEmpty)
                    Text(
                      tr(
                        'Variant options will appear when provided by the product listing.',
                        'পণ্যের তালিকায় ভ্যারিয়েন্ট যুক্ত হলে রঙ ও সাইজ এখানে দেখাবে।',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const Divider(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('Quantity', 'পরিমাণ'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        onPressed: _quantity < stock && _quantity < 100
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Payment options are shown at checkout. Cash on Delivery is available where supported.',
                      'চেকআউটে পেমেন্ট পদ্ধতি দেখানো হবে। যেখানে সমর্থিত সেখানে ক্যাশ অন ডেলিভারি পাওয়া যাবে।',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Divider(height: 32),
                  Text(
                    tr('Customer reviews', 'ক্রেতাদের রিভিউ'),
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navy),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Color(0xFFE5A000)),
                      const SizedBox(width: 5),
                      Text(
                        _reviewCount == 0
                            ? tr('No ratings yet', 'এখনও কোনো রেটিং নেই')
                            : '${_averageRating.toStringAsFixed(1)} / 5  •  $_reviewCount',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(tr('Write a review (delivered order required)',
                      'রিভিউ লিখুন (ডেলিভারি সম্পন্ন অর্ডার প্রয়োজন)')),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(
                        5,
                        (index) => IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _reviewSubmitting
                                  ? null
                                  : () =>
                                      setState(() => _reviewRating = index + 1),
                              icon: Icon(
                                  index < _reviewRating
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: const Color(0xFFE5A000),
                                  size: 28),
                            )),
                  ),
                  TextField(
                    controller: _reviewCommentController,
                    maxLength: 1000,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: tr('Share your experience...',
                          'আপনার অভিজ্ঞতা লিখুন...'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _reviewSubmitting ? null : _submitReview,
                      icon: _reviewSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.rate_review_outlined),
                      label: Text(tr('Submit review', 'রিভিউ জমা দিন')),
                    ),
                  ),
                  if (_reviewsLoading)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_reviewsError != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_reviewsError!),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _reviewsLoading = true;
                                _reviewsError = null;
                              });
                              _loadReviews();
                            },
                            icon: const Icon(Icons.refresh),
                            label: Text(tr('Try again', 'আবার চেষ্টা করুন')),
                          ),
                        ],
                      ),
                    )
                  else if (_reviews.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(tr(
                          'Be the first to share feedback after your delivery.',
                          'ডেলিভারির পর প্রথম রিভিউটি আপনিই দিন।')),
                    )
                  else
                    ..._reviews.map((review) {
                      final customer = review['customer'] is Map
                          ? Map<String, dynamic>.from(review['customer'] as Map)
                          : <String, dynamic>{};
                      final rating = number(review['rating']).clamp(1, 5);
                      final comment = review['comment']?.toString() ?? '';
                      return Card(
                        margin: const EdgeInsets.only(top: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                      child: Text(
                                          customer['name']?.toString() ??
                                              tr('Customer', 'ক্রেতা'),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800))),
                                  if (review['verifiedPurchase'] == true)
                                    const Icon(Icons.verified,
                                        size: 17, color: Colors.green),
                                  const SizedBox(width: 4),
                                  Text('$rating/5'),
                                ],
                              ),
                              if (comment.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(comment),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: stock > 0
                ? () {
                    widget.onAddToCart(_quantity, selectedVariantId, price);
                    Navigator.pop(context);
                  }
                : null,
            icon: const Icon(Icons.shopping_cart_outlined),
            label: Text(
              tr('Add to cart • ৳$price', 'কার্টে যোগ করুন • ৳$price'),
            ),
          ),
        ),
      ),
    );
  }
}
