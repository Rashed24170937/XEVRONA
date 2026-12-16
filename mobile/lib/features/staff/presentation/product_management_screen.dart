import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({
    required this.apiClient,
    required this.locale,
    required this.permissions,
    super.key,
  });

  final ApiClient apiClient;
  final Locale locale;
  final Map<String, dynamic> permissions;

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  bool _saving = false;
  String? _error;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;
  bool can(String key) => widget.permissions[key] == true;
  int number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool loadMore = false}) async {
    if (!can('canReadProducts')) {
      if (!mounted) return;
      setState(() {
        _products = [];
        _categories = [];
        _loading = false;
        _loadingMore = false;
        _hasMore = false;
        _error = null;
      });
      return;
    }
    if (loadMore) {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _hasMore = false;
      });
    }
    final requestedPage = loadMore ? _page + 1 : 1;
    try {
      final result = await widget.apiClient.get(
        '/api/staff/mobile/products?page=$requestedPage',
      );
      if (!mounted) return;
      final incoming = result['products'] is List
          ? (result['products'] as List)
              .whereType<Map>()
              .map((v) => Map<String, dynamic>.from(v))
              .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _products = loadMore ? [..._products, ...incoming] : incoming;
        _categories = result['categories'] is List
            ? (result['categories'] as List)
                .whereType<Map>()
                .map((v) => Map<String, dynamic>.from(v))
                .toList()
            : _categories;
        _page = requestedPage;
        _hasMore = result['hasMore'] == true;
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = tr('Could not load products.', 'পণ্য লোড করা যায়নি।');
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _pickProductImages(
    TextEditingController controller,
    StateSetter setDialogState,
    BuildContext dialogContext,
  ) async {
    if (!can('canCreateProducts') && !can('canEditProducts')) return;
    final current = controller.text
        .split('\n')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    final remaining = 8 - current.length;
    if (remaining <= 0) {
      _message(tr(
          'You can add up to 8 images.', 'সর্বোচ্চ ৮টি ছবি যোগ করতে পারবেন।'));
      return;
    }

    final picker = ImagePicker();
    final selected = await picker.pickMultiImage(
      imageQuality: 88,
      maxWidth: 1800,
      maxHeight: 1800,
    );
    if (selected.isEmpty || !mounted) return;

    final files = selected.take(remaining).toList();
    if (selected.length > remaining) {
      _message(tr(
        'Only enough images to reach 8 total can be added.',
        'মোট ৮টি পূর্ণ হওয়া পর্যন্ত ছবি যোগ করা যাবে। অতিরিক্ত ছবি বাদ দেওয়া হয়েছে।',
      ));
    }

    if (!dialogContext.mounted) return;
    setDialogState(() => _saving = true);
    var added = 0;
    try {
      for (final file in files) {
        final size = await file.length();
        if (size < 1 || size > 8 * 1024 * 1024) {
          throw ApiException(tr(
            'Each image must be 8 MB or smaller.',
            'প্রতিটি ছবির আকার ৮ MB বা কম হতে হবে।',
          ));
        }
        final result = await widget.apiClient.uploadFile(
          '/api/admin/product-images',
          filePath: file.path,
          fieldName: 'file',
        );
        final url = result['url']?.toString() ?? '';
        if (url.isEmpty ||
            !(url.startsWith('https://') || url.startsWith('/'))) {
          throw const ApiException(
              'The image service returned an invalid URL.');
        }
        current.add(url);
        added++;
        controller.text = current.join('\n');
      }
      if (mounted) {
        _message(tr(
          '$added image(s) uploaded successfully.',
          '$addedটি ছবি সফলভাবে আপলোড হয়েছে।',
        ));
      }
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) {
        _message(tr(
          'Could not upload all images. Please try again.',
          'সব ছবি আপলোড করা যায়নি। আবার চেষ্টা করুন।',
        ));
      }
    } finally {
      if (dialogContext.mounted) setDialogState(() => _saving = false);
    }
  }

  Future<void> _editProduct([Map<String, dynamic>? product]) async {
    final name = TextEditingController(
      text: product?['name']?.toString() ?? '',
    );
    final price = TextEditingController(
      text: product?['price']?.toString() ?? '',
    );
    final stock = TextEditingController(
      text: product?['stock']?.toString() ?? '0',
    );
    final description = TextEditingController(
      text: product?['description']?.toString() ?? '',
    );
    final images = TextEditingController(
      text: product?['images'] is List
          ? (product!['images'] as List).join('\n')
          : '',
    );
    final selectedCategory = product?['category'] is Map
        ? product!['category']['id']?.toString()
        : product?['categoryId']?.toString();
    final formKey = GlobalKey<FormState>();
    bool publish = product?['active'] == true;
    _formError = null;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            product == null
                ? tr('Add product', 'পণ্য যোগ করুন')
                : tr('Edit product', 'পণ্য সম্পাদনা'),
          ),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_formError != null) ...[
                      Text(
                        _formError!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextFormField(
                      controller: name,
                      maxLength: 200,
                      decoration: InputDecoration(
                        labelText: tr('Product name', 'পণ্যের নাম'),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? tr(
                              'Enter at least 2 characters.',
                              'কমপক্ষে ২ অক্ষর লিখুন।',
                            )
                          : null,
                    ),
                    TextFormField(
                      controller: price,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('Price (BDT ৳)', 'মূল্য (BDT ৳)'),
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        return n == null || n < 1
                            ? tr('Enter a valid price.', 'সঠিক মূল্য লিখুন।')
                            : null;
                      },
                    ),
                    if (can('canManageInventory'))
                      TextFormField(
                        controller: stock,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Stock quantity', 'স্টকের পরিমাণ'),
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          return n == null || n < 0
                              ? tr('Enter valid stock.', 'সঠিক স্টক লিখুন।')
                              : null;
                        },
                      ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: tr('Category', 'ক্যাটাগরি'),
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: '',
                          child: Text(tr('No category', 'কোনো ক্যাটাগরি নয়')),
                        ),
                        ..._categories.map(
                          (c) => DropdownMenuItem<String>(
                            value: c['id']?.toString(),
                            child: Text(c['name']?.toString() ?? ''),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => _selectedCategory = v),
                    ),
                    TextFormField(
                      controller: description,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: tr('Description', 'বিবরণ'),
                      ),
                    ),
                    if (can('canCreateProducts') || can('canEditProducts'))
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _saving
                              ? null
                              : () => _pickProductImages(
                                    images,
                                    setDialogState,
                                    dialogContext,
                                  ),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(tr(
                            'Choose and upload images',
                            'গ্যালারি থেকে ছবি বেছে আপলোড করুন',
                          )),
                        ),
                      ),
                    TextFormField(
                      controller: images,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Image URLs (one per line, max 8)',
                          'ছবির URL (প্রতি লাইনে একটি, সর্বোচ্চ ৮টি)',
                        ),
                      ),
                      validator: (v) {
                        final list = (v ?? '')
                            .split('\n')
                            .map((s) => s.trim())
                            .where((s) => s.isNotEmpty)
                            .toList();
                        if (list.length > 8) {
                          return tr('Maximum 8 images.', 'সর্বোচ্চ ৮টি ছবি।');
                        }
                        if (list.any(
                          (s) => !(s.startsWith('/') ||
                              s.startsWith('https://') ||
                              s.startsWith('http://')),
                        )) {
                          return tr(
                            'Use valid image URLs.',
                            'সঠিক ছবির URL ব্যবহার করুন।',
                          );
                        }
                        return null;
                      },
                    ),
                    if (can('canPublishProducts'))
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: publish,
                        onChanged: (v) =>
                            setDialogState(() => publish = v ?? false),
                        title: Text(
                          tr('Publish immediately', 'সঙ্গে সঙ্গে প্রকাশ করুন'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  _saving ? null : () => Navigator.pop(dialogContext, false),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: _saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        return;
                      }
                      setDialogState(() => _saving = true);
                      final imageList = images.text
                          .split('\n')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();
                      final categoryId = _selectedCategory ?? selectedCategory;
                      final body = <String, dynamic>{
                        'name': name.text.trim(),
                        'price': int.parse(price.text.trim()),
                        'description': description.text.trim(),
                        'images': imageList,
                        'categoryId':
                            categoryId?.isNotEmpty == true ? categoryId : null,
                        if (can('canManageInventory'))
                          'stock': int.parse(stock.text.trim()),
                        if (can('canPublishProducts')) 'active': publish,
                      };
                      try {
                        if (product == null) {
                          await widget.apiClient.post(
                            '/api/staff/mobile/products',
                            body: body,
                          );
                        } else {
                          await widget.apiClient.patch(
                            '/api/staff/mobile/products',
                            body: {'id': product['id'], 'product': body},
                          );
                        }
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } on ApiException catch (e) {
                        setDialogState(() => _formError = e.message);
                      } catch (_) {
                        setDialogState(
                          () => _formError = tr(
                            'Could not save product.',
                            'পণ্য সংরক্ষণ করা যায়নি।',
                          ),
                        );
                      } finally {
                        if (dialogContext.mounted) {
                          setDialogState(() => _saving = false);
                        }
                      }
                    },
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    price.dispose();
    stock.dispose();
    description.dispose();
    images.dispose();
    _selectedCategory = null;
    if (saved == true && mounted) {
      _message(tr('Product saved.', 'পণ্য সংরক্ষণ হয়েছে।'));
      await _load();
    }
  }

  String? _selectedCategory;
  String? _formError;

  Future<void> _visibility(Map<String, dynamic> product) async {
    final active = product['active'] == true;
    final permission = active ? 'canArchiveProducts' : 'canPublishProducts';
    if (!can(permission)) {
      return;
    }
    try {
      await widget.apiClient.patch(
        '/api/staff/mobile/products',
        body: {'id': product['id'], 'action': 'visibility', 'active': !active},
      );
      await _load();
    } on ApiException catch (e) {
      _message(e.message);
    }
  }

  Future<void> _inventory(Map<String, dynamic> product) async {
    if (!can('canManageInventory')) {
      return;
    }
    final controller = TextEditingController(
      text: product['stock']?.toString() ?? '0',
    );
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Update inventory', 'স্টক আপডেট')),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: tr('Stock quantity', 'স্টকের পরিমাণ'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(controller.text.trim());
              if (n != null && n >= 0) {
                Navigator.pop(dialogContext, n);
              }
            },
            child: Text(tr('Save', 'সংরক্ষণ')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) {
      return;
    }
    try {
      await widget.apiClient.patch(
        '/api/staff/mobile/products',
        body: {'id': product['id'], 'action': 'inventory', 'stock': value},
      );
      await _load();
    } on ApiException catch (e) {
      _message(e.message);
    }
  }

  Future<void> _delete(Map<String, dynamic> product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Remove product?', 'পণ্য সরাবেন?')),
        content: Text(
          tr(
            'Products with order history will be archived instead.',
            'অর্ডার ইতিহাস থাকা পণ্য মুছে না গিয়ে আর্কাইভ হবে।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Continue', 'চালিয়ে যান')),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.delete(
        '/api/staff/mobile/products?id=${Uri.encodeQueryComponent(product['id'].toString())}',
      );
      await _load();
    } on ApiException catch (e) {
      _message(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Product management', 'পণ্য ব্যবস্থাপনা')),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          if (can('canCreateProducts'))
            IconButton(
              onPressed: _saving ? null : () => _editProduct(),
              icon: const Icon(Icons.add),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      OutlinedButton(
                        onPressed: _load,
                        child: Text(tr('Retry', 'আবার চেষ্টা করুন')),
                      ),
                    ],
                  ),
                )
              : _products.isEmpty
                  ? Center(
                      child: Text(
                          tr('No products found.', 'কোনো পণ্য পাওয়া যায়নি।')),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _products.length + (_hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _products.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: OutlinedButton(
                                  onPressed: _loadingMore
                                      ? null
                                      : () => _load(loadMore: true),
                                  child: _loadingMore
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          tr('Load more products',
                                              'আরও পণ্য দেখুন'),
                                        ),
                                ),
                              ),
                            );
                          }
                          final p = _products[index];
                          final active = p['active'] == true;
                          final category = p['category'] is Map
                              ? p['category']['name']?.toString()
                              : '';
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          p['name']?.toString() ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          active
                                              ? tr('Published', 'প্রকাশিত')
                                              : tr(
                                                  'Draft / Archived',
                                                  'ড্রাফট / আর্কাইভ',
                                                ),
                                        ),
                                        avatar: Icon(
                                          active
                                              ? Icons.check_circle
                                              : Icons.edit_note,
                                          size: 16,
                                          color: active
                                              ? AppTheme.success
                                              : AppTheme.navySoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '৳${number(p['price'])} BDT • ${category ?? ''}',
                                  ),
                                  Text(
                                    '${tr('Stock: ', 'স্টক: ')}${number(p['stock'])}',
                                  ),
                                  Wrap(
                                    spacing: 4,
                                    children: [
                                      if (can('canEditProducts'))
                                        TextButton.icon(
                                          onPressed: () => _editProduct(p),
                                          icon: const Icon(Icons.edit_outlined),
                                          label: Text(tr('Edit', 'সম্পাদনা')),
                                        ),
                                      if ((active &&
                                              can('canArchiveProducts')) ||
                                          (!active &&
                                              can('canPublishProducts')))
                                        TextButton.icon(
                                          onPressed: () => _visibility(p),
                                          icon: Icon(
                                            active
                                                ? Icons.archive_outlined
                                                : Icons.publish_outlined,
                                          ),
                                          label: Text(
                                            active
                                                ? tr('Archive', 'আর্কাইভ')
                                                : tr('Publish', 'প্রকাশ'),
                                          ),
                                        ),
                                      if (can('canManageInventory'))
                                        TextButton.icon(
                                          onPressed: () => _inventory(p),
                                          icon: const Icon(
                                              Icons.inventory_outlined),
                                          label: Text(tr('Stock', 'স্টক')),
                                        ),
                                      if (can('canDeleteProducts') ||
                                          can('canArchiveProducts'))
                                        TextButton.icon(
                                          onPressed: () => _delete(p),
                                          icon:
                                              const Icon(Icons.delete_outline),
                                          label: Text(tr('Remove', 'সরান')),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
      floatingActionButton: can('canCreateProducts')
          ? FloatingActionButton.extended(
              onPressed: _saving ? null : () => _editProduct(),
              icon: const Icon(Icons.add),
              label: Text(tr('Add product', 'পণ্য যোগ করুন')),
            )
          : null,
    );
  }
}
