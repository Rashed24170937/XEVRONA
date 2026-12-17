// ignore_for_file: prefer_const_constructors

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/firebase_push_service.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../cart/data/cart_repository.dart';
import '../../auth/presentation/sign_in_screen.dart';
import 'product_details_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../staff/presentation/staff_sign_in_screen.dart';
import '../../staff/presentation/staff_dashboard_screen.dart';
import 'address_book_screen.dart';
import 'checkout_address_selection.dart';
import '../../wishlist/data/wishlist_repository.dart';
import '../../wishlist/presentation/wishlist_screen.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({
    required this.apiClient,
    required this.authRepository,
    required this.locale,
    required this.onLocaleChanged,
    required this.isDarkMode,
    required this.fontScale,
    required this.onDarkModeChanged,
    required this.onFontScaleChanged,
    this.guestMode = false,
    super.key,
  });

  final ApiClient apiClient;
  final AuthRepository authRepository;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final bool isDarkMode;
  final double fontScale;
  final ValueChanged<bool> onDarkModeChanged;
  final ValueChanged<double> onFontScaleChanged;
  final bool guestMode;

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _newArrivals = [];
  final Map<String, Map<String, dynamic>> _knownProducts = {};
  List<Map<String, dynamic>> _orders = [];
  final Map<String, int> _cart = {};
  final Map<String, String?> _cartVariantIds = {};
  final List<Map<String, dynamic>> _wishlist = [];
  bool _wishlistLoaded = false;
  late final WishlistRepository _wishlistRepository = WishlistRepository();
  late final CartRepository _cartRepository = CartRepository();
  final _searchController = TextEditingController();
  bool _loadingProfile = true;
  bool _loadingProducts = true;
  bool _loadingNewArrivals = true;
  bool _loadingMoreProducts = false;
  bool _productsHasMore = false;
  int _productPage = 1;
  String _activeProductQuery = '';
  bool _activeNewOnly = false;
  bool _loadingOrders = false;
  bool _busy = false;
  bool _photoBusy = false;
  late bool _isGuest = widget.guestMode;
  String? _profileError;
  String? _productError;
  String? _newArrivalsError;
  String? _selectedCategorySlug;
  int _tab = 0;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;
  String _profileValue(String key) => (_profile?[key] ?? '').toString().trim();
  int get _cartCount => _cart.values.fold(0, (a, b) => a + b);
  int _cartUnitPrice(String key, Map<String, dynamic> product) {
    final variantId = _cartVariantIds[key];
    final raw = product['variants'];
    if (variantId != null && raw is List) {
      for (final item in raw.whereType<Map>()) {
        if (item['id']?.toString() == variantId) {
          return _number(item['price']);
        }
      }
    }
    return _number(product['price']);
  }

  int get _cartTotal => _cart.entries.fold(0, (sum, entry) {
        final product = _knownProducts[entry.key.split('::').first];
        return sum +
            (product == null
                ? 0
                : _cartUnitPrice(entry.key, product) * entry.value);
      });

  int _number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  String _deliveryAreaForDistrict(dynamic value) {
    final district = value?.toString().trim().toLowerCase() ?? '';
    return district.contains('dhaka') ? 'INSIDE_DHAKA' : 'OUTSIDE_DHAKA';
  }

  @override
  void initState() {
    super.initState();
    // Restore a previously authenticated customer session before falling back to guest mode.
    _loadProfile();
    _initializeProductsAndCart();
    _loadNewArrivals();
    _loadWishlist();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeProductsAndCart() async {
    await _loadProducts();
    await _restoreCart();
  }

  Future<void> _restoreCart() async {
    List<StoredCartLine> savedLines;
    try {
      savedLines = await _cartRepository.load();
    } catch (_) {
      return;
    }
    if (!mounted || savedLines.isEmpty) {
      return;
    }

    // Search additional catalog pages for products saved in the cart before removing
    // anything. Stop after a bounded number of pages if the catalog is very large.
    for (var attempt = 0; attempt < 20 && _productsHasMore; attempt++) {
      final hasMissingProducts = savedLines.any(
        (line) => !_knownProducts.containsKey(line.productId),
      );
      if (!hasMissingProducts) {
        break;
      }
      await _loadProducts(append: true);
      if (!mounted || _productError != null) {
        break;
      }
    }

    final restored = <StoredCartLine>[];
    for (final line in savedLines) {
      final product = _knownProducts[line.productId];
      if (product == null) {
        if (_productError != null) {
          restored.add(line);
        }
        continue;
      }

      Map? variant;
      if (line.variantId != null) {
        final raw = product['variants'];
        if (raw is List) {
          for (final item in raw.whereType<Map>()) {
            if (item['id']?.toString() == line.variantId) {
              variant = item;
              break;
            }
          }
        }
        if (variant == null) {
          continue;
        }
      }

      final stock = variant == null
          ? _number(product['stock'])
          : _number(variant['stock']);
      if (stock < 1) {
        continue;
      }
      final quantity = line.quantity > stock ? stock : line.quantity;
      if (quantity < 1) {
        continue;
      }

      restored.add(
        StoredCartLine(
          productId: line.productId,
          variantId: line.variantId,
          quantity: quantity,
        ),
      );
    }

    if (!mounted) {
      return;
    }
    setState(() {
      for (final line in restored) {
        _cart[line.key] = line.quantity;
        _cartVariantIds[line.key] = line.variantId;
      }
    });
    if (restored.length != savedLines.length) {
      try {
        await _cartRepository.save(restored);
      } catch (_) {
        // Keep the in-memory cart usable if secure storage is temporarily unavailable.
      }
    }
  }

  void _persistCart() {
    final lines = _cart.entries.map(
      (entry) => StoredCartLine(
        productId: entry.key.split('::').first,
        variantId: _cartVariantIds[entry.key],
        quantity: entry.value,
      ),
    );
    unawaited(_cartRepository.save(lines).catchError((_) {}));
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loadingProfile = true;
      _profileError = null;
    });
    try {
      final result = await widget.apiClient.get('/api/customer/profile');
      if (!mounted) {
        return;
      }
      setState(() {
        _profile = result;
        _isGuest = false;
        _profileError = null;
        _loadingProfile = false;
      });
      unawaited(FirebasePushService.instance
          .restoreCustomerIfEnabled(widget.apiClient));
      if ((_profileValue('email')).isNotEmpty) {
        _loadOrders();
      }
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      if (e.statusCode == 401) {
        await widget.apiClient.clearCustomerSession();
        if (!mounted) {
          return;
        }
        setState(() {
          _profile = null;
          _isGuest = true;
          _profileError = null;
          _loadingProfile = false;
        });
        return;
      }
      setState(() {
        _profileError = e.message;
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _profileError = tr(
          'Could not load your account. Check your connection.',
          'অ্যাকাউন্ট লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।',
        );
        _loadingProfile = false;
      });
    }
  }

  Future<void> _loadProducts({
    String query = '',
    String? category,
    bool append = false,
    bool newOnly = false,
  }) async {
    final effectiveQuery = append ? _activeProductQuery : query.trim();
    final effectiveCategory = category ?? _selectedCategorySlug;
    final effectiveNewOnly = append ? _activeNewOnly : newOnly;
    final page = append ? _productPage : 1;
    if (append && (!_productsHasMore || _loadingMoreProducts)) {
      return;
    }

    setState(() {
      _loadingProducts = !append;
      _loadingMoreProducts = append;
      _productError = null;
      if (!append) {
        _productsHasMore = false;
        _productPage = 1;
        _activeProductQuery = effectiveQuery;
        _activeNewOnly = effectiveNewOnly;
      }
    });

    try {
      final params = <String>[
        'page=$page',
        if (effectiveQuery.isNotEmpty)
          'q=${Uri.encodeQueryComponent(effectiveQuery)}',
        if (effectiveCategory != null && effectiveCategory.isNotEmpty)
          'category=${Uri.encodeQueryComponent(effectiveCategory)}',
        if (effectiveNewOnly) 'newOnly=true',
      ].join('&');
      final result = await widget.apiClient.get('/api/mobile/products?$params');
      final raw = result['products'];
      final batch = raw is List
          ? raw
              .whereType<Map>()
              .map((p) => Map<String, dynamic>.from(p))
              .toList()
          : <Map<String, dynamic>>[];
      final existingIds = append
          ? _products
              .map((p) => p['id']?.toString())
              .whereType<String>()
              .toSet()
          : <String>{};
      final uniqueBatch = batch.where((product) {
        final id = product['id']?.toString() ?? '';
        return id.isEmpty || existingIds.add(id);
      }).toList();

      if (!mounted) {
        return;
      }
      setState(() {
        _products = append ? [..._products, ...uniqueBatch] : uniqueBatch;
        for (final product in uniqueBatch) {
          final id = product['id']?.toString();
          if (id != null && id.isNotEmpty) {
            _knownProducts[id] = product;
          }
        }
        _productsHasMore = result['hasMore'] is bool
            ? result['hasMore'] as bool
            : batch.length >= 100;
        _productPage = page + 1;
        _loadingProducts = false;
        _loadingMoreProducts = false;
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _productError = e.message;
        _loadingProducts = false;
        _loadingMoreProducts = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _productError = tr('Could not load products.', 'পণ্য লোড করা যায়নি।');
        _loadingProducts = false;
        _loadingMoreProducts = false;
      });
    }
  }

  Future<void> _loadNewArrivals() async {
    setState(() {
      _loadingNewArrivals = true;
      _newArrivalsError = null;
    });
    try {
      final result = await widget.apiClient.get(
        '/api/mobile/products?newOnly=true&page=1',
      );
      final raw = result['products'];
      final cutoff = DateTime.now().toUtc().subtract(const Duration(days: 30));
      final fresh = raw is List
          ? raw
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where((product) {
                final createdAt = DateTime.tryParse(
                  product['createdAt']?.toString() ?? '',
                );
                return createdAt != null && !createdAt.toUtc().isBefore(cutoff);
              })
              .take(6)
              .toList()
          : <Map<String, dynamic>>[];
      if (!mounted) {
        return;
      }
      setState(() {
        _newArrivals = fresh;
        _loadingNewArrivals = false;
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _newArrivalsError = e.message;
        _loadingNewArrivals = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _newArrivalsError = tr(
          'Could not load new arrivals.',
          'নতুন পণ্য লোড করা যায়নি।',
        );
        _loadingNewArrivals = false;
      });
    }
  }

  void _openNewArrivals() {
    _searchController.clear();
    setState(() {
      _tab = 1;
      _selectedCategorySlug = null;
      _activeNewOnly = true;
    });
    _loadProducts(newOnly: true);
  }

  Future<void> _loadOrders() async {
    if (_isGuest) {
      return;
    }
    setState(() => _loadingOrders = true);
    try {
      final result = await widget.apiClient.get('/api/customer/orders');
      final raw = result['orders'];
      if (!mounted) {
        return;
      }
      setState(() {
        _orders = raw is List
            ? raw
                .whereType<Map>()
                .map((p) => Map<String, dynamic>.from(p))
                .toList()
            : [];
        _loadingOrders = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _loadingOrders = false);
    }
  }

  Future<void> _loadWishlist() async {
    try {
      final saved = await _wishlistRepository.load();
      if (!mounted) return;
      setState(() {
        _wishlist
          ..clear()
          ..addAll(saved);
        _wishlistLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _wishlistLoaded = true);
      // Keep the shop usable if secure local storage is temporarily unavailable.
    }
  }

  bool _isWishlisted(Map<String, dynamic> product) {
    final id = product['id']?.toString() ?? '';
    return id.isNotEmpty &&
        _wishlist.any((item) => item['id']?.toString() == id);
  }

  Future<void> _toggleWishlist(Map<String, dynamic> product) async {
    if (!_wishlistLoaded) await _loadWishlist();
    final id = product['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final existing = _wishlist.indexWhere(
      (item) => item['id']?.toString() == id,
    );
    if (existing >= 0) {
      setState(() => _wishlist.removeAt(existing));
      _message(
        tr('Removed from wishlist.', 'পছন্দের তালিকা থেকে সরানো হয়েছে.'),
      );
    } else {
      if (_wishlist.length >= WishlistRepository.maxItems) {
        _message(
          tr(
            'Wishlist limit reached (100 products).',
            'পছন্দের তালিকায় সর্বোচ্চ ১০০টি পণ্য রাখা যাবে।',
          ),
        );
        return;
      }
      setState(() => _wishlist.insert(0, Map<String, dynamic>.from(product)));
      _message(
        tr('Saved to wishlist.', 'পছন্দের তালিকায় যোগ হয়েছে।'),
      );
    }
    try {
      await _wishlistRepository.save(_wishlist);
    } catch (_) {
      _message(
        tr(
          'Could not save wishlist on this device.',
          'এই ডিভাইসে পছন্দের তালিকা সংরক্ষণ করা যায়নি।',
        ),
      );
    }
  }

  Future<void> _openWishlist() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WishlistScreen(
          products: List<Map<String, dynamic>>.from(_wishlist),
          isBangla: _bn,
          onOpenProduct: _openProduct,
          onRemove: (product) => _toggleWishlist(product),
          onAddToCart: (product) {
            final variants = product['variants'];
            if (variants is List && variants.isNotEmpty) {
              _openProduct(product);
            } else {
              _addToCart(product);
            }
          },
        ),
      ),
    );
    await _loadWishlist();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _addToCart(
    Map<String, dynamic> product, {
    int quantity = 1,
    String? variantId,
  }) {
    final id = product['id']?.toString() ?? '';
    if (id.isEmpty) {
      return;
    }
    final raw = product['variants'];
    Map? variant;
    if (variantId != null && raw is List) {
      for (final item in raw.whereType<Map>()) {
        if (item['id']?.toString() == variantId) variant = item;
      }
    }
    final stock =
        variant == null ? _number(product['stock']) : _number(variant['stock']);
    final key = '$id::${variantId ?? ''}';
    if (!_cart.containsKey(key) && _cart.length >= 30) {
      _message(
        tr(
          'Your cart can contain up to 30 different items.',
          'কার্টে সর্বোচ্চ ৩০টি ভিন্ন পণ্য রাখা যাবে।',
        ),
      );
      return;
    }
    final next = (_cart[key] ?? 0) + quantity;
    if (stock < 1 || next > stock || next > 100) {
      _message(
        tr(
          'Selected option does not have enough stock.',
          'নির্বাচিত ভ্যারিয়েন্টে পর্যাপ্ত স্টক নেই।',
        ),
      );
      return;
    }
    setState(() {
      _cart[key] = next;
      _cartVariantIds[key] = variantId;
    });
    _persistCart();
    _message(tr('Added to cart.', 'কার্টে যোগ হয়েছে।'));
  }

  Future<void> _openProduct(Map<String, dynamic> product) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailsScreen(
          product: product,
          apiClient: widget.apiClient,
          isBangla: _bn,
          onAddToCart: (quantity, variantId, _) =>
              _addToCart(product, quantity: quantity, variantId: variantId),
          isWishlisted: _isWishlisted(product),
          onToggleWishlist: () => _toggleWishlist(product),
        ),
      ),
    );
  }

  void _changeQty(String key, int delta) {
    final product = _knownProducts[key.split('::').first] ?? {};
    final variantId = _cartVariantIds[key];
    final raw = product['variants'];
    Map? variant;
    if (variantId != null && raw is List) {
      for (final item in raw.whereType<Map>()) {
        if (item['id']?.toString() == variantId) variant = item;
      }
    }
    final stock =
        variant == null ? _number(product['stock']) : _number(variant['stock']);
    final next = (_cart[key] ?? 0) + delta;
    if (next <= 0) {
      setState(() {
        _cart.remove(key);
        _cartVariantIds.remove(key);
      });
      _persistCart();
    } else if (next <= stock && next <= 100) {
      setState(() => _cart[key] = next);
      _persistCart();
    }
  }

  Future<void> _editCartQuantity(String key) async {
    final current = _cart[key];
    if (current == null) return;
    final product = _knownProducts[key.split('::').first] ?? {};
    final variantId = _cartVariantIds[key];
    final raw = product['variants'];
    Map? variant;
    if (variantId != null && raw is List) {
      for (final item in raw.whereType<Map>()) {
        if (item['id']?.toString() == variantId) variant = item;
      }
    }
    final stock =
        variant == null ? _number(product['stock']) : _number(variant['stock']);
    final controller = TextEditingController(text: current.toString());
    String? error;
    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Edit quantity', 'পরিমাণ পরিবর্তন')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 3,
                decoration: InputDecoration(
                  labelText: tr('Quantity (1–100)', 'পরিমাণ (১–১০০)'),
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(controller.text.trim());
                if (value == null || value < 1 || value > 100) {
                  setDialogState(
                    () => error = tr(
                      'Enter a quantity from 1 to 100.',
                      '১ থেকে ১০০-এর মধ্যে পরিমাণ লিখুন।',
                    ),
                  );
                  return;
                }
                if (value > stock) {
                  setDialogState(
                    () => error = tr(
                      'Only $stock units are available.',
                      'মাত্র $stockটি স্টকে আছে।',
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: Text(tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (quantity == null || !mounted) return;
    setState(() => _cart[key] = quantity);
    _persistCart();
  }

  Future<void> _changeProfilePhoto() async {
    if (_photoBusy) return;
    final picker = ImagePicker();
    final selected = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (selected == null || !mounted) return;

    setState(() => _photoBusy = true);
    try {
      final result = await widget.apiClient.uploadFile(
        '/api/customer/profile/photo',
        filePath: selected.path,
      );
      if (!mounted) return;
      setState(() {
        _profile = {...?_profile, 'image': result['image']?.toString() ?? ''};
        _photoBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                tr('Profile photo updated.', 'প্রোফাইল ছবি পরিবর্তন হয়েছে।'))),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _photoBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _photoBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Could not upload the photo. Try again.',
              'ছবি আপলোড করা যায়নি। আবার চেষ্টা করুন।')),
        ),
      );
    }
  }

  Future<void> _editProfile() async {
    if (!await _ensureSignedIn() || !mounted) {
      return;
    }
    if (_profile == null) {
      await _loadProfile();
      if (!mounted) {
        return;
      }
    }
    if (_profile == null) {
      return;
    }
    final name = TextEditingController(text: _profileValue('name'));
    final address = TextEditingController(
      text: _profileValue('shippingAddress'),
    );
    final city = TextEditingController(text: _profileValue('shippingCity'));
    final postal = TextEditingController(
      text: _profileValue('shippingPostalCode'),
    );
    final country = TextEditingController(
      text: _profileValue('shippingCountry').isEmpty
          ? 'Bangladesh'
          : _profileValue('shippingCountry'),
    );
    final dob = TextEditingController(text: _profileValue('dateOfBirth'));
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Edit profile', 'প্রোফাইল সম্পাদনা')),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(name, tr('Full name', 'পূর্ণ নাম'), required: true),
                  _field(
                    address,
                    tr('Delivery address', 'ডেলিভারি ঠিকানা'),
                    maxLines: 2,
                  ),
                  _field(city, tr('City', 'শহর')),
                  _field(postal, tr('Postal code', 'পোস্টাল কোড')),
                  _field(country, tr('Country', 'দেশ')),
                  _field(
                    dob,
                    tr('Date of birth (YYYY-MM-DD)', 'জন্মতারিখ (YYYY-MM-DD)'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(tr('Save', 'সংরক্ষণ')),
          ),
        ],
      ),
    );
    if (save == true) {
      setState(() => _busy = true);
      try {
        await widget.apiClient.patch(
          '/api/customer/profile',
          body: {
            'name': name.text.trim(),
            'shippingAddress':
                address.text.trim().isEmpty ? null : address.text.trim(),
            'shippingCity': city.text.trim().isEmpty ? null : city.text.trim(),
            'shippingPostalCode':
                postal.text.trim().isEmpty ? null : postal.text.trim(),
            'shippingCountry':
                country.text.trim().isEmpty ? null : country.text.trim(),
            'dateOfBirth': dob.text.trim().isEmpty ? null : dob.text.trim(),
            'gender': _profile?['gender'],
          },
        );
        await _loadProfile();
        if (mounted) {
          _message(tr('Profile updated.', 'প্রোফাইল আপডেট হয়েছে।'));
        }
      } on ApiException catch (e) {
        if (mounted) {
          _message(e.message);
        }
      } finally {
        if (mounted) {
          setState(() => _busy = false);
        }
      }
    }
    name.dispose();
    address.dispose();
    city.dispose();
    postal.dispose();
    country.dispose();
    dob.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          maxLines: maxLines,
          onChanged: onChanged,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          validator: required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? tr('Required', 'আবশ্যক')
                  : null
              : null,
        ),
      );

  Future<void> _openAddressBook() async {
    if (!await _ensureSignedIn() || !mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddressBookScreen(
          apiClient: widget.apiClient,
          locale: widget.locale,
        ),
      ),
    );
  }

  Future<void> _showGuestOrderConfirmation({
    required String number,
    required String accessToken,
  }) async {
    final orderUri = number.isNotEmpty && accessToken.isNotEmpty
        ? Uri.https('xevrona.shop', '/order/$number', {'token': accessToken})
        : Uri.https('xevrona.shop', '/track');
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          tr('Order placed successfully', 'অর্ডার সফলভাবে সম্পন্ন হয়েছে'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Your order number:', 'আপনার অর্ডার নম্বর:')),
            const SizedBox(height: 6),
            SelectableText(
              number.isEmpty ? tr('Not available', 'পাওয়া যায়নি') : number,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                'Payment method: Cash on Delivery',
                'পেমেন্ট পদ্ধতি: ক্যাশ অন ডেলিভারি',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'Keep your order number. You can open the order details securely from the button below.',
                'অর্ডার নম্বরটি সংরক্ষণ করুন। নিচের বাটন থেকে নিরাপদে অর্ডারের বিস্তারিত দেখতে পারবেন।',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Continue shopping', 'কেনাকাটা চালিয়ে যান')),
          ),
          FilledButton(
            onPressed: () async {
              final opened = await launchUrl(
                orderUri,
                mode: LaunchMode.externalApplication,
              );
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
              if (!opened && mounted) {
                _message(
                  tr(
                    'Could not open the order page. Use the order number on the Track Order page.',
                    'অর্ডার পেজ খোলা যায়নি। Track Order পেজে অর্ডার নম্বর ব্যবহার করুন।',
                  ),
                );
              }
            },
            child: Text(tr('View order', 'অর্ডার দেখুন')),
          ),
        ],
      ),
    );
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) {
      return;
    }
    if (!mounted) {
      return;
    }
    // Guest checkout is supported by the existing website checkout API.
    // Saved-address loading is optional; guests can enter delivery details manually.
    List<Map<String, dynamic>> savedAddresses = [];
    try {
      final addressResult = await widget.apiClient.get(
        '/api/customer/addresses',
      );
      savedAddresses = normalizeCheckoutAddresses(addressResult['addresses']);
    } catch (_) {
      // Manual checkout remains available if the address book cannot be loaded.
    }
    if (!mounted) {
      return;
    }
    Map<String, dynamic>? selectedAddress = selectDefaultCheckoutAddress(
      savedAddresses,
    );
    final defaultFields = selectedAddress == null
        ? <String, String>{}
        : checkoutFieldsFromAddress(selectedAddress);
    final name = TextEditingController(
      text: defaultFields['name']?.isNotEmpty == true
          ? defaultFields['name']!
          : _profileValue('name'),
    );
    final phone = TextEditingController(
      text: defaultFields['phone']?.isNotEmpty == true
          ? defaultFields['phone']!
          : _profileValue('phone'),
    );
    final email = TextEditingController(text: _profileValue('email'));
    final address = TextEditingController(
      text: defaultFields['address']?.isNotEmpty == true
          ? defaultFields['address']!
          : _profileValue('shippingAddress'),
    );
    final district = TextEditingController(
      text: defaultFields['district']?.isNotEmpty == true
          ? defaultFields['district']!
          : _profileValue('shippingCity'),
    );
    final note = TextEditingController();
    String? selectedAddressId = selectedAddress?['id']?.toString();
    final formKey = GlobalKey<FormState>();
    String area = _deliveryAreaForDistrict(selectedAddress?['district']);
    bool accepted = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Delivery details', 'ডেলিভারি তথ্য')),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (savedAddresses.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: selectedAddressId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: tr(
                            'Saved delivery address',
                            'সংরক্ষিত ডেলিভারি ঠিকানা',
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        items: savedAddresses
                            .map(
                              (item) => DropdownMenuItem<String>(
                                value: item['id']?.toString(),
                                child: Text(
                                  '${item['label'] ?? tr('Address', 'ঠিকানা')} • ${item['district'] ?? ''}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          final chosen = findCheckoutAddressById(
                            savedAddresses,
                            id,
                          );
                          setDialogState(() {
                            selectedAddressId = id;
                            selectedAddress = chosen;
                            area = _deliveryAreaForDistrict(
                              chosen?['district'],
                            );
                            if (chosen != null) {
                              name.text = chosen['recipient']?.toString() ?? '';
                              phone.text = chosen['phone']?.toString() ?? '';
                              address.text =
                                  chosen['address']?.toString() ?? '';
                              district.text =
                                  chosen['district']?.toString() ?? '';
                            }
                          });
                        },
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AddressBookScreen(
                                apiClient: widget.apiClient,
                                locale: widget.locale,
                              ),
                            ),
                          );
                          if (!context.mounted) {
                            return;
                          }
                          try {
                            final refreshedResult = await widget.apiClient.get(
                              '/api/customer/addresses',
                            );
                            final refreshed = normalizeCheckoutAddresses(
                              refreshedResult['addresses'],
                            );
                            final defaultAddress = selectDefaultCheckoutAddress(
                              refreshed,
                            );
                            setDialogState(() {
                              savedAddresses = refreshed;
                              selectedAddress = defaultAddress;
                              selectedAddressId =
                                  defaultAddress?['id']?.toString();
                              area = _deliveryAreaForDistrict(
                                defaultAddress?['district'],
                              );
                              if (defaultAddress != null) {
                                name.text =
                                    defaultAddress['recipient']?.toString() ??
                                        '';
                                phone.text =
                                    defaultAddress['phone']?.toString() ?? '';
                                address.text =
                                    defaultAddress['address']?.toString() ?? '';
                                district.text =
                                    defaultAddress['district']?.toString() ??
                                        '';
                              }
                            });
                          } catch (_) {
                            _message(
                              tr(
                                'Could not refresh saved addresses. Please try again.',
                                'সংরক্ষিত ঠিকানা আপডেট করা যায়নি। আবার চেষ্টা করুন।',
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.manage_accounts_outlined),
                        label: Text(
                          tr('Manage addresses', 'ঠিকানা পরিচালনা করুন'),
                        ),
                      ),
                    ),
                    _field(
                      name,
                      tr('Full name', 'পূর্ণ নাম'),
                      required: true,
                      onChanged: (_) => selectedAddressId = null,
                    ),
                    _field(
                      phone,
                      tr('Phone number', 'ফোন নম্বর'),
                      required: true,
                      onChanged: (_) => selectedAddressId = null,
                    ),
                    _field(email, tr('Email', 'ইমেইল'), required: true),
                    _field(
                      address,
                      tr('Full address', 'সম্পূর্ণ ঠিকানা'),
                      required: true,
                      maxLines: 2,
                      onChanged: (_) => selectedAddressId = null,
                    ),
                    _field(
                      district,
                      tr('District', 'জেলা'),
                      required: true,
                      onChanged: (value) {
                        selectedAddressId = null;
                        setDialogState(
                          () => area = _deliveryAreaForDistrict(value),
                        );
                      },
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: area,
                      decoration: InputDecoration(
                        labelText: tr('Delivery area', 'ডেলিভারি এলাকা'),
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'INSIDE_DHAKA',
                          child: Text(tr('Inside Dhaka', 'ঢাকার ভিতরে')),
                        ),
                        DropdownMenuItem(
                          value: 'OUTSIDE_DHAKA',
                          child: Text(tr('Outside Dhaka', 'ঢাকার বাইরে')),
                        ),
                      ],
                      onChanged: (v) => setDialogState(() => area = v ?? area),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      note,
                      tr('Order note (optional)', 'অর্ডার নোট (ঐচ্ছিক)'),
                      maxLines: 2,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: accepted,
                      onChanged: (v) =>
                          setDialogState(() => accepted = v ?? false),
                      title: Text(
                        tr(
                          'I accept the terms and conditions',
                          'আমি শর্তাবলি মেনে নিচ্ছি',
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        tr('Payment method', 'পেমেন্ট পদ্ধতি'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF4ED),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_shipping_outlined,
                            color: AppTheme.success,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tr(
                                'Cash on Delivery — pay when your order arrives.',
                                'ক্যাশ অন ডেলিভারি — পণ্য হাতে পেয়ে মূল্য পরিশোধ করুন।',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate() && accepted) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(tr('Place order', 'অর্ডার করুন')),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      setState(() => _busy = true);
      try {
        final result = await widget.apiClient.post(
          '/api/checkout',
          body: {
            'acceptedTerms': true,
            'items': _cart.entries
                .map(
                  (e) => {
                    'id': e.key.split('::').first,
                    if (_cartVariantIds[e.key] != null)
                      'variantId': _cartVariantIds[e.key],
                    'qty': e.value,
                  },
                )
                .toList(),
            'name': name.text.trim(),
            'phone': phone.text.trim(),
            'email': email.text.trim(),
            'address': address.text.trim(),
            'district': district.text.trim(),
            'area': area,
            'note': note.text.trim(),
            if (selectedAddressId != null && selectedAddressId!.isNotEmpty)
              'addressId': selectedAddressId,
            'paymentMethod': 'COD',
          },
        );
        if (!mounted) {
          return;
        }
        final number = result['number']?.toString() ?? '';
        final accessToken = result['accessToken']?.toString() ?? '';
        final guestOrder = _isGuest;
        setState(() {
          _cart.clear();
          _tab = guestOrder ? 1 : 3;
        });
        _persistCart();
        if (guestOrder) {
          await _showGuestOrderConfirmation(
            number: number,
            accessToken: accessToken,
          );
        } else {
          await _loadOrders();
          _message(tr('Order placed: $number', 'অর্ডার সম্পন্ন: $number'));
        }
      } on ApiException catch (e) {
        if (mounted) {
          _message(e.message);
        }
      } catch (_) {
        if (mounted) {
          _message(
            tr(
              'Could not place the order. Please try again.',
              'অর্ডার করা যায়নি। আবার চেষ্টা করুন।',
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _busy = false);
        }
      }
    }
    name.dispose();
    phone.dispose();
    email.dispose();
    address.dispose();
    district.dispose();
    note.dispose();
  }

  Future<bool> _ensureSignedIn() async {
    if (!_isGuest) {
      return true;
    }
    if (!mounted) {
      return false;
    }
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SignInScreen(repository: widget.authRepository),
      ),
    );
    if (signedIn != true || !mounted) {
      return false;
    }
    setState(() {
      _isGuest = false;
      _loadingProfile = true;
    });
    await _loadProfile();
    return mounted && _profile != null;
  }

  Future<void> _selectTab(int index) async {
    if ((index == 3 || index == 4) && !await _ensureSignedIn()) {
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _tab = index);
    if (index == 3) {
      _loadOrders();
    }
  }

  Future<void> _openStaffPortal() async {
    final portal = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => StaffSignInScreen(
          repository: widget.authRepository,
          locale: widget.locale,
        ),
      ),
    );
    if (portal == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StaffDashboardScreen(
          apiClient: widget.apiClient,
          portal: portal,
          locale: widget.locale,
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      // Push-token cleanup is best-effort and must never block sign-out.
      try {
        await FirebasePushService.instance.deactivateCustomer(widget.apiClient);
      } catch (_) {
        // Continue with session cleanup even if push delivery is unavailable.
      }

      try {
        await widget.apiClient.logout();
      } catch (_) {
        // ApiClient.logout clears the local customer cookie in its finally block.
        // Keep this extra cleanup defensive if secure storage is temporarily flaky.
        try {
          await widget.apiClient.clearCustomerSession();
        } catch (_) {
          // The signed-out UI must still be restored.
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _profile = null;
          _orders = [];
          _isGuest = true;
          _loadingProfile = false;
          _profileError = null;
          _tab = 0;
          _busy = false;
        });
        _message(tr('You have been signed out.', 'আপনি সফলভাবে লগআউট করেছেন।'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = [
      tr('Overview', 'সারসংক্ষেপ'),
      tr('Shop', 'কেনাকাটা'),
      tr('Cart', 'কার্ট'),
      tr('My Orders', 'আমার অর্ডার'),
      tr('You', 'আমার'),
    ][_tab];
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: tr('Wishlist', 'পছন্দের তালিকা'),
            onPressed: _openWishlist,
            icon: Badge(
              label: Text('${_wishlist.length}'),
              isLabelVisible: _wishlist.isNotEmpty,
              child: const Icon(Icons.favorite_border),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (_isGuest)
            TextButton(
              onPressed: _busy ? null : _ensureSignedIn,
              child: Text(tr('Sign in', 'লগইন')),
            )
          else
            IconButton(
              tooltip: tr('Sign out', 'লগআউট'),
              onPressed: _busy ? null : _signOut,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: SafeArea(child: _body()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _selectTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            label: tr('Home', 'হোম'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            label: tr('Shop', 'শপ'),
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('$_cartCount'),
              isLabelVisible: _cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            label: tr('Cart', 'কার্ট'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            label: tr('Orders', 'অর্ডার'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: tr('You', 'আমার'),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_tab == 0) {
      return _overview();
    }
    if (_tab == 1) {
      return _shop();
    }
    if (_tab == 2) {
      return _cartView();
    }
    if (_tab == 3) {
      return _ordersView();
    }
    return _profileView();
  }

  Widget _overview() => RefreshIndicator(
        onRefresh: () async {
          if (!_isGuest) await _loadProfile();
          await _loadProducts();
          await _loadNewArrivals();
          if (!_isGuest) await _loadOrders();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      setState(() {
                        _tab = 1;
                        _activeNewOnly = false;
                      });
                      _loadProducts(query: value);
                    },
                    decoration: InputDecoration(
                      hintText: tr('Search products', 'পণ্য খুঁজুন'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.camera_alt_outlined),
                        onPressed: () => _message(
                          tr(
                            'Visual search is coming soon.',
                            'ছবি দিয়ে পণ্য খোঁজা শিগগিরই আসছে।',
                          ),
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () => _selectTab(4),
                  icon: const Icon(Icons.person_outline),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _categoryChip(null, tr('All', 'সব')),
                  ..._availableCategories.map(
                    (category) =>
                        _categoryChip(category['slug']!, category['name']!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.navy, AppTheme.navySoft],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('DISCOVER MORE', 'আরও আবিষ্কার করুন'),
                          style: const TextStyle(
                            color: AppTheme.gold,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          tr(
                            'Everything you need, in one place.',
                            'আপনার প্রয়োজনীয় সবকিছু, এক জায়গায়।',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(
                            'Shop across every category',
                            'সব ক্যাটাগরিতে কেনাকাটা করুন',
                          ),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.shopping_bag_outlined,
                    color: AppTheme.gold,
                    size: 48,
                  ),
                ],
              ),
            ),
            if (!_isGuest && _profileError != null)
              _errorTile(_profileError!, _loadProfile),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('New Arrivals', 'নতুন পণ্য'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.navy,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: _openNewArrivals,
                  child: Text(tr('See all', 'সব দেখুন')),
                ),
              ],
            ),
            if (_loadingNewArrivals)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_newArrivalsError != null)
              _errorTile(_newArrivalsError!, _loadNewArrivals)
            else if (_newArrivals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  tr(
                    'No new arrivals in the last 30 days.',
                    'গত ৩০ দিনে নতুন কোনো পণ্য যোগ হয়নি।',
                  ),
                ),
              )
            else
              _productGrid(_newArrivals),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Explore products', 'পণ্য দেখুন'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.navy,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                Text(
                  '৳ BDT',
                  style: TextStyle(
                    color: AppTheme.navySoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_loadingProducts)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_productError != null)
              _errorTile(_productError!, _loadProducts)
            else if (_products.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    tr(
                      'Products will appear here when published by XEVRONA.',
                      'XEVRONA থেকে পণ্য প্রকাশ হলে এখানে দেখা যাবে।',
                    ),
                  ),
                ),
              )
            else
              _productGrid(_products),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                setState(() => _activeNewOnly = false);
                _selectTab(1);
                _loadProducts();
              },
              child: Text(tr('Browse all products', 'সব পণ্য দেখুন')),
            ),
          ],
        ),
      );

  List<Map<String, String>> get _availableCategories {
    final bySlug = <String, String>{};
    for (final product in _knownProducts.values) {
      final raw = product['category'];
      if (raw is Map) {
        final slug = raw['slug']?.toString().trim() ?? '';
        final name = raw['name']?.toString().trim() ?? '';
        if (slug.isNotEmpty && name.isNotEmpty) {
          bySlug[slug] = name;
        }
      }
    }
    final entries = bySlug.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return entries
        .map((entry) => {'slug': entry.key, 'name': entry.value})
        .toList();
  }

  Widget _categoryChip(String? slug, String label) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ActionChip(
          avatar: Icon(
            slug == null ? Icons.grid_view_rounded : Icons.category_outlined,
            size: 17,
            color: AppTheme.navy,
          ),
          label: Text(label),
          onPressed: () {
            setState(() {
              _tab = 1;
              _selectedCategorySlug = slug;
              _activeNewOnly = false;
            });
            _loadProducts(category: slug, query: _searchController.text);
          },
          backgroundColor: _selectedCategorySlug == slug
              ? const Color(0xFFE8D8C2)
              : Colors.white,
          side: BorderSide(color: AppTheme.navy.withValues(alpha: .10)),
        ),
      );

  Widget _productGrid(List<Map<String, dynamic>> products) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: .68,
        ),
        itemBuilder: (context, index) {
          final p = products[index];
          final images = p['images'] is List ? (p['images'] as List) : const [];
          final imageUrl = images.isNotEmpty ? images.first.toString() : '';
          final stock = _number(p['stock']);
          return Card(
            clipBehavior: Clip.antiAlias,
            margin: EdgeInsets.zero,
            child: InkWell(
              onTap: () => _openProduct(p),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SizedBox(
                      width: double.infinity,
                      child: imageUrl.isEmpty
                          ? const ColoredBox(
                              color: Color(0xFFECEAE3),
                              child: Icon(
                                Icons.image_outlined,
                                color: AppTheme.navy,
                                size: 42,
                              ),
                            )
                          : Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const ColoredBox(
                                color: Color(0xFFECEAE3),
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p['name']?.toString() ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '৳${_number(p['price'])} BDT',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFB83B32),
                            fontSize: 16,
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                stock > 0
                                    ? tr('Available', 'পাওয়া যাচ্ছে')
                                    : tr('Sold out', 'স্টক শেষ'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            IconButton.filledTonal(
                              visualDensity: VisualDensity.compact,
                              onPressed: stock > 0 && !_busy
                                  ? () => _addToCart(p)
                                  : null,
                              icon:
                                  const Icon(Icons.add_shopping_cart, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _shop() => Column(
        children: [
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _categoryChip(null, tr('All', 'সব')),
                ..._availableCategories.map(
                  (category) =>
                      _categoryChip(category['slug']!, category['name']!),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) {
                      setState(() => _activeNewOnly = false);
                      _loadProducts(query: v);
                    },
                    decoration: InputDecoration(
                      hintText: tr('Search products', 'পণ্য খুঁজুন'),
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () {
                    setState(() => _activeNewOnly = false);
                    _loadProducts(query: _searchController.text);
                  },
                  icon: const Icon(Icons.search),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _activeNewOnly
                    ? tr('New Arrivals · Last 30 days', 'নতুন পণ্য · গত ৩০ দিন')
                    : tr('All Products', 'সব পণ্য'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loadingProducts
                ? const Center(child: CircularProgressIndicator())
                : _productError != null
                    ? _errorTile(
                        _productError!,
                        () => _loadProducts(query: _searchController.text),
                      )
                    : _products.isEmpty
                        ? Center(
                            child: Text(tr('No products found.',
                                'কোনো পণ্য পাওয়া যায়নি।')),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount:
                                _products.length + (_productsHasMore ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (i < _products.length) {
                                return _productTile(_products[i]);
                              }
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: _loadingMoreProducts
                                      ? const CircularProgressIndicator()
                                      : TextButton(
                                          onPressed: () =>
                                              _loadProducts(append: true),
                                          child: Text(
                                            tr('Load more products',
                                                'আরও পণ্য দেখুন'),
                                          ),
                                        ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      );

  Widget _productTile(Map<String, dynamic> p) {
    final images = p['images'] is List ? (p['images'] as List) : const [];
    final imageUrl = images.isNotEmpty ? images.first.toString() : '';
    final stock = _number(p['stock']);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _openProduct(p),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 82,
                  height: 82,
                  child: imageUrl.isEmpty
                      ? const ColoredBox(
                          color: Color(0xFFECEAE3),
                          child: Icon(
                            Icons.image_outlined,
                            color: AppTheme.navy,
                          ),
                        )
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const ColoredBox(
                            color: Color(0xFFECEAE3),
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['name']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    if (p['category'] is Map)
                      Text(
                        (p['category'] as Map)['name']?.toString() ?? '',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '৳${_number(p['price'])} BDT',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    Text(
                      stock > 0
                          ? tr('In stock: $stock', 'স্টকে: $stock')
                          : tr('Out of stock', 'স্টক শেষ'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: stock > 0 && !_busy ? () => _addToCart(p) : null,
                icon: const Icon(Icons.add_shopping_cart),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartView() {
    if (_cart.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.remove_shopping_cart_outlined,
              size: 52,
              color: AppTheme.navySoft,
            ),
            const SizedBox(height: 12),
            Text(tr('Your cart is empty.', 'আপনার কার্ট খালি।')),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() => _tab = 1),
              child: Text(tr('Browse products', 'পণ্য দেখুন')),
            ),
          ],
        ),
      );
    }
    final hasUnavailableProducts = _cart.keys.any(
      (key) => !_knownProducts.containsKey(key.split('::').first),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (hasUnavailableProducts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              tr(
                'Some saved cart items are not loaded. Connect to the internet and load the missing products, or remove them before checkout.',
                'কার্টের কিছু পণ্যের তথ্য পাওয়া যায়নি। ইন্টারনেট সংযোগ দিয়ে পণ্য লোড করুন অথবা চেকআউটের আগে সেগুলো সরিয়ে দিন।',
              ),
              style: const TextStyle(color: AppTheme.sale),
            ),
          ),
        ..._cart.entries.map((entry) {
          final key = entry.key;
          final p = _knownProducts[key.split('::').first] ?? {};
          final qty = entry.value;
          final unitPrice = _cartUnitPrice(key, p);
          final variantId = _cartVariantIds[key];
          final raw = p['variants'];
          Map? variant;
          if (variantId != null && raw is List) {
            for (final item in raw.whereType<Map>()) {
              if (item['id']?.toString() == variantId) variant = item;
            }
          }
          final option = variant == null
              ? ''
              : [variant['color'], variant['size']]
                  .where((v) => v != null && v.toString().isNotEmpty)
                  .join(' / ');
          final unavailable = p.isEmpty;
          return Card(
            child: ListTile(
              title: Text(
                unavailable
                    ? tr(
                        'Product details unavailable',
                        'পণ্যের তথ্য পাওয়া যায়নি',
                      )
                    : p['name']?.toString() ?? '',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                unavailable
                    ? tr(
                        'Remove this item or load the product details before checkout.',
                        'চেকআউটের আগে পণ্যটি সরান অথবা বিস্তারিত লোড করুন।',
                      )
                    : '${option.isEmpty ? '' : '$option • '}৳$unitPrice × $qty = ৳${unitPrice * qty}',
              ),
              trailing: unavailable
                  ? IconButton(
                      onPressed: () => _changeQty(key, -qty),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppTheme.sale,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _changeQty(key, -1),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _editCartQuantity(key),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Text(
                              '$qty',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _changeQty(key, 1),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
            ),
          );
        }),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr(
                      'Subtotal (delivery calculated at checkout)',
                      'সাবটোটাল (চেকআউটে ডেলিভারি হিসাব হবে)',
                    ),
                  ),
                ),
                Text(
                  '৳$_cartTotal BDT',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
              ],
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: _busy || hasUnavailableProducts ? null : _checkout,
          icon: const Icon(Icons.lock_outline),
          label: Text(tr('Proceed to checkout', 'চেকআউট করুন')),
        ),
      ],
    );
  }

  Widget _ordersView() {
    if (_isGuest) {
      return Center(
        child: FilledButton(
          onPressed: _ensureSignedIn,
          child: Text(tr('Sign in to view orders', 'অর্ডার দেখতে লগইন করুন')),
        ),
      );
    }
    if (_loadingOrders) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 52,
              color: AppTheme.navySoft,
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'No orders found for this account.',
                'এই অ্যাকাউন্টে কোনো অর্ডার পাওয়া যায়নি।',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Orders placed with this account email will appear here.',
                'এই অ্যাকাউন্টের ইমেইল দিয়ে করা অর্ডার এখানে দেখা যাবে।',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadOrders,
              child: Text(tr('Refresh', 'রিফ্রেশ')),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: _orders.map((o) {
          final items = o['items'] is List ? (o['items'] as List) : [];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              title: Text(
                o['number']?.toString() ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              subtitle: Text(
                '${o['status'] ?? 'PENDING'} • ৳${_number(o['total'])} BDT',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                ...items.whereType<Map>().map(
                      (i) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(i['name']?.toString() ?? ''),
                        subtitle: Text(
                          '${(i['variantLabel'] ?? '').toString().isEmpty ? '' : '${i['variantLabel']} • '}× ${i['qty']}',
                        ),
                        trailing: Text(
                          '৳${_number(i['price']) * _number(i['qty'])}',
                        ),
                      ),
                    ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${tr('Payment', 'পেমেন্ট')}: ${o['paymentMethod'] ?? ''} • ${o['paymentStatus'] ?? ''}',
                  ),
                ),
                if ((o['trackingCode'] ?? '').toString().isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${tr('Tracking', 'ট্র্যাকিং')}: ${o['courier'] ?? ''} ${o['trackingCode']}',
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('${o['address'] ?? ''}, ${o['district'] ?? ''}'),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _profileView() {
    if (_isGuest) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                onPressed: _ensureSignedIn,
                icon: const Icon(Icons.login),
                label: Text(
                  tr(
                    'Sign in to view your account',
                    'অ্যাকাউন্ট দেখতে লগইন করুন',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _openStaffPortal,
                icon: const Icon(Icons.admin_panel_settings_outlined),
                label: Text(tr('Staff portal', 'স্টাফ পোর্টাল')),
              ),
            ],
          ),
        ),
      );
    }
    if (_loadingProfile) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_profileError != null) {
      return _errorTile(_profileError!, _loadProfile);
    }

    final displayName = _profileValue('name').isEmpty
        ? tr('XEVRONA customer', 'XEVRONA গ্রাহক')
        : _profileValue('name');
    final email = _profileValue('email');
    final phone = _profileValue('phone');
    final avatar = _profileValue('image');

    return Container(
      color: const Color(0xFFF5EBDD),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          // Profile identity header: avatar on the left, name and contact details beside it.
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.navy,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                InkWell(
                  onTap: _photoBusy ? null : _changeProfilePhoto,
                  customBorder: const CircleBorder(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: const Color(0xFFF5EBDD),
                        foregroundImage:
                            avatar.isNotEmpty ? NetworkImage(avatar) : null,
                        child: avatar.isEmpty
                            ? const Icon(Icons.person,
                                color: AppTheme.navy, size: 38)
                            : null,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: AppTheme.gold,
                          child: _photoBusy
                              ? const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.camera_alt,
                                  size: 13, color: AppTheme.navy),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          phone,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr('Edit profile', 'প্রোফাইল সম্পাদনা'),
                  onPressed: _editProfile,
                  color: Colors.white,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr('My account', 'আমার অ্যাকাউন্ট'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 9),
          Card(
            margin: EdgeInsets.zero,
            color: Colors.white,
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFECEFF3),
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: AppTheme.navy,
                    ),
                  ),
                  title: Text(tr('My Orders', 'আমার অর্ডার')),
                  subtitle: Text(
                    tr(
                      'View your order history',
                      'আপনার অর্ডারের তালিকা দেখুন',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _selectTab(3),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFECEFF3),
                    child: Icon(Icons.person_outline, color: AppTheme.navy),
                  ),
                  title: Text(tr('Personal information', 'ব্যক্তিগত তথ্য')),
                  subtitle: Text(
                    tr('Name and contact details', 'নাম ও যোগাযোগের তথ্য'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editProfile,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFECEFF3),
                    child: Icon(
                      Icons.location_on_outlined,
                      color: AppTheme.navy,
                    ),
                  ),
                  title: Text(tr('Address Book', 'ঠিকানা বই')),
                  subtitle: Text(
                    tr(
                      'Add, edit and choose your default address',
                      'ঠিকানা যোগ, সম্পাদনা ও ডিফল্ট নির্বাচন',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openAddressBook,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr('Personal details', 'ব্যক্তিগত বিবরণ'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          _infoRow(Icons.phone_outlined, tr('Phone', 'ফোন'), phone),
          _infoRow(
            Icons.home_outlined,
            tr('Address', 'ঠিকানা'),
            _profileValue('shippingAddress'),
          ),
          _infoRow(
            Icons.location_city_outlined,
            tr('City', 'শহর'),
            _profileValue('shippingCity'),
          ),
          _infoRow(
            Icons.markunread_mailbox_outlined,
            tr('Postal code', 'পোস্টাল কোড'),
            _profileValue('shippingPostalCode'),
          ),
          _infoRow(
            Icons.public,
            tr('Country', 'দেশ'),
            _profileValue('shippingCountry').isEmpty
                ? 'Bangladesh'
                : _profileValue('shippingCountry'),
          ),
          _infoRow(
            Icons.verified_user_outlined,
            tr('Two-factor security', 'দুই ধাপের নিরাপত্তা'),
            _profile?['twoFactorEnabled'] == true
                ? tr('Enabled', 'চালু')
                : tr('Not enabled', 'চালু নেই'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.edit_outlined),
            label: Text(tr('Edit profile', 'প্রোফাইল সম্পাদনা')),
          ),
          OutlinedButton.icon(
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh),
            label: Text(
              tr('Refresh account details', 'অ্যাকাউন্টের তথ্য রিফ্রেশ'),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr('Settings', 'সেটিংস'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.settings_outlined,
                color: AppTheme.navy,
              ),
              title: Text(tr('Settings', 'সেটিংস')),
              subtitle: Text(
                tr(
                  'Notifications, appearance, help and app information',
                  'নোটিফিকেশন, ডিসপ্লে, সহায়তা ও অ্যাপের তথ্য',
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(
                    locale: widget.locale,
                    apiClient: widget.apiClient,
                    onEmailChanged: (email) {
                      if (mounted) {
                        setState(
                          () => _profile = {...?_profile, 'email': email},
                        );
                      }
                    },
                    onTwoFactorChanged: (enabled) {
                      if (!mounted) {
                        return;
                      }
                      setState(() {
                        _profile = {...?_profile, 'twoFactorEnabled': enabled};
                      });
                    },
                    isDarkMode: widget.isDarkMode,
                    fontScale: widget.fontScale,
                    onLocaleChanged: widget.onLocaleChanged,
                    onDarkModeChanged: widget.onDarkModeChanged,
                    onFontScaleChanged: widget.onFontScaleChanged,
                    phone: _profileValue('phone'),
                    email: _profileValue('email'),
                    xevronaId: _profileValue('xevronaId').isNotEmpty
                        ? _profileValue('xevronaId')
                        : _profileValue('customerNumber'),
                    twoFactorEnabled: _profile?['twoFactorEnabled'] == true,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _openStaffPortal,
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: Text(tr('Staff portal', 'স্টাফ পোর্টাল')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _signOut,
            icon: const Icon(Icons.logout),
            label: Text(tr('Sign out', 'লগআউট')),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF9D332B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Card(
        child: ListTile(
          leading: Icon(icon, color: AppTheme.navySoft),
          title: Text(label),
          subtitle:
              Text(value.isEmpty ? tr('Not added', 'যোগ করা হয়নি') : value),
        ),
      );

  Widget _errorTile(String message, VoidCallback retry) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 42, color: AppTheme.navySoft),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: retry,
                child: Text(tr('Try again', 'আবার চেষ্টা করুন')),
              ),
            ],
          ),
        ),
      );
}
