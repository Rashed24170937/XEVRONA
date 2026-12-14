import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/sign_in_screen.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({
    required this.apiClient,
    required this.authRepository,
    required this.locale,
    this.guestMode = false,
    super.key,
  });

  final ApiClient apiClient;
  final AuthRepository authRepository;
  final Locale locale;
  final bool guestMode;

  @override
  State<CustomerDashboardScreen> createState() => _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _products = [];
  final Map<String, Map<String, dynamic>> _knownProducts = {};
  List<Map<String, dynamic>> _orders = [];
  final Map<String, int> _cart = {};
  final _searchController = TextEditingController();
  bool _loadingProfile = true;
  bool _loadingProducts = true;
  bool _loadingOrders = false;
  bool _busy = false;
  late bool _isGuest = widget.guestMode;
  String? _profileError;
  String? _productError;
  int _tab = 0;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;
  String _profileValue(String key) => (_profile?[key] ?? '').toString().trim();
  int get _cartCount => _cart.values.fold(0, (a, b) => a + b);
  List<Map<String, dynamic>> get _cartProducts =>
      _cart.keys.map((id) => _knownProducts[id]).whereType<Map<String, dynamic>>().toList();
  int get _cartTotal => _cartProducts.fold(
      0, (sum, p) => sum + _number(p['price']) * (_cart[p['id']] ?? 0));

  int _number(dynamic value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  @override
  void initState() {
    super.initState();
    if (!_isGuest) { _loadProfile(); }
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() { _loadingProfile = true; _profileError = null; });
    try {
      final result = await widget.apiClient.get('/api/customer/profile');
      if (!mounted) { return; }
      setState(() { _profile = result; _loadingProfile = false; });
      if ((_profileValue('email')).isNotEmpty) { _loadOrders(); }
    } on ApiException catch (e) {
      if (!mounted) { return; }
      setState(() { _profileError = e.message; _loadingProfile = false; });
    } catch (_) {
      if (!mounted) { return; }
      setState(() {
        _profileError = tr('Could not load your account. Check your connection.',
            'অ্যাকাউন্ট লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।');
        _loadingProfile = false;
      });
    }
  }

  Future<void> _loadProducts({String query = ''}) async {
    setState(() { _loadingProducts = true; _productError = null; });
    try {
      final path = query.trim().isEmpty
          ? '/api/mobile/products'
          : '/api/mobile/products?q=${Uri.encodeQueryComponent(query.trim())}';
      final result = await widget.apiClient.get(path);
      final raw = result['products'];
      if (!mounted) { return; }
      final loaded = raw is List
          ? raw.whereType<Map>().map((p) => Map<String, dynamic>.from(p)).toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _products = loaded;
        for (final product in loaded) {
          final id = product['id']?.toString();
          if (id != null && id.isNotEmpty) { _knownProducts[id] = product; }
        }
        _loadingProducts = false;
      });
    } on ApiException catch (e) {
      if (!mounted) { return; }
      setState(() { _productError = e.message; _loadingProducts = false; });
    } catch (_) {
      if (!mounted) { return; }
      setState(() {
        _productError = tr('Could not load products.', 'পণ্য লোড করা যায়নি।');
        _loadingProducts = false;
      });
    }
  }

  Future<void> _loadOrders() async {
    if (_isGuest) { return; }
    setState(() => _loadingOrders = true);
    try {
      final result = await widget.apiClient.get('/api/customer/orders');
      final raw = result['orders'];
      if (!mounted) { return; }
      setState(() {
        _orders = raw is List
            ? raw.whereType<Map>().map((p) => Map<String, dynamic>.from(p)).toList()
            : [];
        _loadingOrders = false;
      });
    } catch (_) {
      if (!mounted) { return; }
      setState(() => _loadingOrders = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _addToCart(Map<String, dynamic> product) {
    final id = product['id']?.toString() ?? '';
    if (id.isEmpty) { return; }
    final stock = _number(product['stock']);
    if (stock < 1) {
      _message(tr('This product is out of stock.', 'পণ্যটি স্টকে নেই।'));
      return;
    }
    final next = (_cart[id] ?? 0) + 1;
    if (next > stock) {
      _message(tr('You have reached the available stock.', 'স্টকের সর্বোচ্চ পরিমাণ যোগ হয়েছে।'));
      return;
    }
    setState(() => _cart[id] = next);
    _message(tr('Added to cart.', 'কার্টে যোগ হয়েছে।'));
  }

  void _changeQty(String id, int delta) {
    final product = _knownProducts[id] ?? {};
    final next = (_cart[id] ?? 0) + delta;
    if (next <= 0) {
      setState(() => _cart.remove(id));
    } else if (next <= _number(product['stock'])) {
      setState(() => _cart[id] = next);
    }
  }

  Future<void> _editProfile() async {
    if (!await _ensureSignedIn() || !mounted) { return; }
    if (_profile == null) {
      await _loadProfile();
      if (!mounted) { return; }
    }
    if (_profile == null) { return; }
    final name = TextEditingController(text: _profileValue('name'));
    final phone = TextEditingController(text: _profileValue('phone'));
    final address = TextEditingController(text: _profileValue('shippingAddress'));
    final city = TextEditingController(text: _profileValue('shippingCity'));
    final postal = TextEditingController(text: _profileValue('shippingPostalCode'));
    final country = TextEditingController(text: _profileValue('shippingCountry').isEmpty ? 'Bangladesh' : _profileValue('shippingCountry'));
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
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _field(name, tr('Full name', 'পূর্ণ নাম'), required: true),
                _field(phone, tr('Phone number', 'ফোন নম্বর')),
                _field(address, tr('Delivery address', 'ডেলিভারি ঠিকানা'), maxLines: 2),
                _field(city, tr('City', 'শহর')),
                _field(postal, tr('Postal code', 'পোস্টাল কোড')),
                _field(country, tr('Country', 'দেশ')),
                _field(dob, tr('Date of birth (YYYY-MM-DD)', 'জন্মতারিখ (YYYY-MM-DD)')),
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('Cancel', 'বাতিল'))),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) { Navigator.pop(dialogContext, true); }
          }, child: Text(tr('Save', 'সংরক্ষণ'))),
        ],
      ),
    );
    if (save == true) {
      setState(() => _busy = true);
      try {
        await widget.apiClient.patch('/api/customer/profile', body: {
          'name': name.text.trim(),
          'phone': phone.text.trim().isEmpty ? null : phone.text.trim(),
          'shippingAddress': address.text.trim().isEmpty ? null : address.text.trim(),
          'shippingCity': city.text.trim().isEmpty ? null : city.text.trim(),
          'shippingPostalCode': postal.text.trim().isEmpty ? null : postal.text.trim(),
          'shippingCountry': country.text.trim().isEmpty ? null : country.text.trim(),
          'dateOfBirth': dob.text.trim().isEmpty ? null : dob.text.trim(),
          'gender': _profile?['gender'],
        });
        await _loadProfile();
        if (mounted) { _message(tr('Profile updated.', 'প্রোফাইল আপডেট হয়েছে।')); }
      } on ApiException catch (e) {
        if (mounted) { _message(e.message); }
      } finally {
        if (mounted) { setState(() => _busy = false); }
      }
    }
    name.dispose(); phone.dispose(); address.dispose(); city.dispose(); postal.dispose(); country.dispose(); dob.dispose();
  }

  Widget _field(TextEditingController controller, String label, {bool required = false, int maxLines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          validator: required ? (v) => (v == null || v.trim().isEmpty) ? tr('Required', 'আবশ্যক') : null : null,
        ),
      );

  Future<void> _checkout() async {
    if (_cart.isEmpty) { return; }
    if (!await _ensureSignedIn() || !mounted) { return; }
    final name = TextEditingController(text: _profileValue('name'));
    final phone = TextEditingController(text: _profileValue('phone'));
    final email = TextEditingController(text: _profileValue('email'));
    final address = TextEditingController(text: _profileValue('shippingAddress'));
    final district = TextEditingController(text: _profileValue('shippingCity'));
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String area = 'OUTSIDE_DHAKA';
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
              child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
                _field(name, tr('Full name', 'পূর্ণ নাম'), required: true),
                _field(phone, tr('Phone number', 'ফোন নম্বর'), required: true),
                _field(email, tr('Email', 'ইমেইল'), required: true),
                _field(address, tr('Full address', 'সম্পূর্ণ ঠিকানা'), required: true, maxLines: 2),
                _field(district, tr('District', 'জেলা'), required: true),
                DropdownButtonFormField<String>(
                  initialValue: area,
                  decoration: InputDecoration(labelText: tr('Delivery area', 'ডেলিভারি এলাকা'), border: const OutlineInputBorder()),
                  items: [
                    DropdownMenuItem(value: 'INSIDE_DHAKA', child: Text(tr('Inside Dhaka', 'ঢাকার ভিতরে'))),
                    DropdownMenuItem(value: 'OUTSIDE_DHAKA', child: Text(tr('Outside Dhaka', 'ঢাকার বাইরে'))),
                  ],
                  onChanged: (v) => setDialogState(() => area = v ?? area),
                ),
                const SizedBox(height: 12),
                _field(note, tr('Order note (optional)', 'অর্ডার নোট (ঐচ্ছিক)'), maxLines: 2),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: accepted,
                  onChanged: (v) => setDialogState(() => accepted = v ?? false),
                  title: Text(tr('I accept the terms and conditions', 'আমি শর্তাবলি মেনে নিচ্ছি')),
                ),
                Align(alignment: Alignment.centerLeft, child: Text(
                  tr('Payment: Cash on Delivery (availability confirmed by server)', 'পেমেন্ট: ক্যাশ অন ডেলিভারি (সার্ভার নিশ্চিত করবে)'),
                  style: Theme.of(context).textTheme.bodySmall,
                )),
              ])),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('Cancel', 'বাতিল'))),
            FilledButton(onPressed: () {
              if (formKey.currentState!.validate() && accepted) { Navigator.pop(dialogContext, true); }
            }, child: Text(tr('Place order', 'অর্ডার করুন'))),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      setState(() => _busy = true);
      try {
        final result = await widget.apiClient.post('/api/checkout', body: {
          'acceptedTerms': true,
          'items': _cart.entries.map((e) => {'id': e.key, 'qty': e.value}).toList(),
          'name': name.text.trim(), 'phone': phone.text.trim(),
          'email': email.text.trim(), 'address': address.text.trim(),
          'district': district.text.trim(), 'area': area, 'note': note.text.trim(),
          'paymentMethod': 'COD',
        });
        if (!mounted) { return; }
        setState(() { _cart.clear(); _tab = 3; });
        await _loadOrders();
        final number = result['number']?.toString() ?? '';
        _message(tr('Order placed: $number', 'অর্ডার সম্পন্ন: $number'));
      } on ApiException catch (e) {
        if (mounted) { _message(e.message); }
      } catch (_) {
        if (mounted) { _message(tr('Could not place the order. Please try again.', 'অর্ডার করা যায়নি। আবার চেষ্টা করুন।')); }
      } finally {
        if (mounted) { setState(() => _busy = false); }
      }
    }
    name.dispose(); phone.dispose(); email.dispose(); address.dispose(); district.dispose(); note.dispose();
  }

  Future<bool> _ensureSignedIn() async {
    if (!_isGuest) { return true; }
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => SignInScreen(repository: widget.authRepository)),
    );
    if (signedIn != true || !mounted) { return false; }
    setState(() { _isGuest = false; _loadingProfile = true; });
    await _loadProfile();
    return mounted && _profile != null;
  }

  Future<void> _selectTab(int index) async {
    if ((index == 3 || index == 4) && !await _ensureSignedIn()) { return; }
    if (!mounted) { return; }
    setState(() => _tab = index);
    if (index == 3) { _loadOrders(); }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await widget.apiClient.logout();
      if (!mounted) { return; }
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
      if (!mounted) { return; }
      setState(() => _busy = false);
      _message(tr('Could not sign out. Please try again.', 'লগআউট করা যায়নি। আবার চেষ্টা করুন।'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = [
      tr('Overview', 'সারসংক্ষেপ'), tr('Shop', 'কেনাকাটা'),
      tr('Cart', 'কার্ট'), tr('My Orders', 'আমার অর্ডার'),
      tr('Profile', 'প্রোফাইল'),
    ][_tab];
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
          if (_isGuest)
            TextButton(onPressed: _busy ? null : _ensureSignedIn, child: Text(tr('Sign in', 'লগইন')))
          else
            IconButton(tooltip: tr('Sign out', 'লগআউট'), onPressed: _busy ? null : _signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: SafeArea(child: _body()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _selectTab,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.dashboard_outlined), label: tr('Home', 'হোম')),
          NavigationDestination(icon: const Icon(Icons.storefront_outlined), label: tr('Shop', 'শপ')),
          NavigationDestination(icon: Badge(label: Text('$_cartCount'), isLabelVisible: _cartCount > 0, child: const Icon(Icons.shopping_cart_outlined)), label: tr('Cart', 'কার্ট')),
          NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), label: tr('Orders', 'অর্ডার')),
          NavigationDestination(icon: const Icon(Icons.person_outline), label: tr('Profile', 'প্রোফাইল')),
        ],
      ),
    );
  }

  Widget _body() {
    if (_tab == 0) { return _overview(); }
    if (_tab == 1) { return _shop(); }
    if (_tab == 2) { return _cartView(); }
    if (_tab == 3) { return _ordersView(); }
    return _profileView();
  }

  Widget _overview() => RefreshIndicator(
    onRefresh: () async { await _loadProfile(); await _loadProducts(); await _loadOrders(); },
    child: ListView(padding: const EdgeInsets.all(18), children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: AppTheme.navy, borderRadius: BorderRadius.circular(24)),
        child: _isGuest
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.public, color: AppTheme.gold, size: 30),
              const SizedBox(height: 12),
              Text(tr('Welcome to XEVRONA', 'XEVRONA-তে স্বাগতম'), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(tr('Browse products and add items to your cart. Sign in only when you are ready to checkout.', 'পণ্য দেখুন ও কার্টে যোগ করুন। অর্ডার করার সময় লগইন করলেই হবে।'), style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _ensureSignedIn, child: Text(tr('Sign in / Create account', 'লগইন / অ্যাকাউন্ট তৈরি'))),
            ])
          : Row(children: [
          CircleAvatar(radius: 28, backgroundColor: Colors.white,
            foregroundImage: _profileValue('image').isNotEmpty ? NetworkImage(_profileValue('image')) : null,
            child: _profileValue('image').isEmpty ? const Icon(Icons.person, color: AppTheme.navy, size: 30) : null),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_loadingProfile ? tr('Loading account…', 'অ্যাকাউন্ট লোড হচ্ছে…') :
              (_profileValue('name').isEmpty ? tr('XEVRONA Customer', 'XEVRONA গ্রাহক') : _profileValue('name')),
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(_profileValue('email'), style: TextStyle(color: Colors.white.withValues(alpha: .82))),
          ])),
        ]),
      ),
      if (_profileError != null) _errorTile(_profileError!, _loadProfile),
      const SizedBox(height: 18),
      Text(tr('Your marketplace', 'আপনার মার্কেটপ্লেস'), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.5, children: [
        _shortcut(Icons.storefront, tr('Browse products', 'পণ্য দেখুন'), () => setState(() => _tab = 1)),
        _shortcut(Icons.shopping_cart, tr('Shopping cart', 'শপিং কার্ট'), () => setState(() => _tab = 2), subtitle: '$_cartCount'),
        _shortcut(Icons.receipt_long, tr('My orders', 'আমার অর্ডার'), () => _selectTab(3), subtitle: '${_orders.length}'),
        _shortcut(Icons.manage_accounts, tr('Edit profile', 'প্রোফাইল সম্পাদনা'), _editProfile),
      ]),
      const SizedBox(height: 18),
      Card(child: ListTile(leading: const Icon(Icons.account_balance_wallet_outlined, color: AppTheme.navy), title: Text(tr('Marketplace base currency', 'মার্কেটপ্লেসের মূল মুদ্রা')), trailing: const Text('৳ BDT', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy)))),
      const SizedBox(height: 12),
      Text(tr('Featured products', 'নির্বাচিত পণ্য'), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      ..._products.take(3).map(_productTile),
      OutlinedButton(onPressed: () => setState(() => _tab = 1), child: Text(tr('View all products', 'সব পণ্য দেখুন'))),
    ]),
  );

  Widget _shortcut(IconData icon, String label, VoidCallback onTap, {String? subtitle}) => Card(
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: AppTheme.navy, size: 27), const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w700)),
        if (subtitle != null) Text(subtitle, style: const TextStyle(color: AppTheme.navySoft)),
      ]),
    )),
  );

  Widget _shop() => Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 6), child: Row(children: [
      Expanded(child: TextField(controller: _searchController, textInputAction: TextInputAction.search,
        onSubmitted: (v) => _loadProducts(query: v),
        decoration: InputDecoration(hintText: tr('Search products', 'পণ্য খুঁজুন'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder(), isDense: true))),
      const SizedBox(width: 8),
      IconButton.filled(onPressed: () => _loadProducts(query: _searchController.text), icon: const Icon(Icons.search)),
    ])),
    Expanded(child: _loadingProducts ? const Center(child: CircularProgressIndicator()) :
      _productError != null ? _errorTile(_productError!, () => _loadProducts(query: _searchController.text)) :
      _products.isEmpty ? Center(child: Text(tr('No products found.', 'কোনো পণ্য পাওয়া যায়নি।'))) :
      ListView.builder(padding: const EdgeInsets.all(12), itemCount: _products.length, itemBuilder: (_, i) => _productTile(_products[i]))),
  ]);

  Widget _productTile(Map<String, dynamic> p) {
    final images = p['images'] is List ? (p['images'] as List) : const [];
    final imageUrl = images.isNotEmpty ? images.first.toString() : '';
    final stock = _number(p['stock']);
    return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 82, height: 82,
          child: imageUrl.isEmpty ? const ColoredBox(color: Color(0xFFECEAE3), child: Icon(Icons.image_outlined, color: AppTheme.navy)) :
            Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFECEAE3), child: Icon(Icons.broken_image_outlined))))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p['name']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy)),
          if (p['category'] is Map) Text((p['category'] as Map)['name']?.toString() ?? '', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text('৳${_number(p['price'])} BDT', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy)),
          Text(stock > 0 ? tr('In stock: $stock', 'স্টকে: $stock') : tr('Out of stock', 'স্টক শেষ'), style: Theme.of(context).textTheme.bodySmall),
        ])),
        const SizedBox(width: 6),
        IconButton.filled(onPressed: stock > 0 && !_busy ? () => _addToCart(p) : null, icon: const Icon(Icons.add_shopping_cart)),
      ]),
    ));
  }

  Widget _cartView() {
    if (_cart.isEmpty) { return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.remove_shopping_cart_outlined, size: 52, color: AppTheme.navySoft),
      const SizedBox(height: 12), Text(tr('Your cart is empty.', 'আপনার কার্ট খালি।')),
      const SizedBox(height: 12), FilledButton(onPressed: () => setState(() => _tab = 1), child: Text(tr('Browse products', 'পণ্য দেখুন'))),
    ])); }
    return ListView(padding: const EdgeInsets.all(16), children: [
      ..._cartProducts.map((p) {
        final id = p['id'].toString();
        final qty = _cart[id] ?? 0;
        return Card(child: ListTile(
          title: Text(p['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('৳${_number(p['price'])} × $qty = ৳${_number(p['price']) * qty}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: () => _changeQty(id, -1), icon: const Icon(Icons.remove_circle_outline)),
            Text('$qty', style: const TextStyle(fontWeight: FontWeight.w800)),
            IconButton(onPressed: () => _changeQty(id, 1), icon: const Icon(Icons.add_circle_outline)),
          ]),
        ));
      }),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        Expanded(child: Text(tr('Subtotal (delivery calculated at checkout)', 'সাবটোটাল (চেকআউটে ডেলিভারি হিসাব হবে)'))),
        Text('৳$_cartTotal BDT', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.navy)),
      ]))),
      FilledButton.icon(onPressed: _busy ? null : _checkout, icon: const Icon(Icons.lock_outline), label: Text(tr('Proceed to checkout', 'চেকআউট করুন'))),
    ]);
  }

  Widget _ordersView() {
    if (_isGuest) { return Center(child: FilledButton(onPressed: _ensureSignedIn, child: Text(tr('Sign in to view orders', 'অর্ডার দেখতে লগইন করুন')))); }
    if (_loadingOrders) { return const Center(child: CircularProgressIndicator()); }
    if (_orders.isEmpty) { return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.receipt_long_outlined, size: 52, color: AppTheme.navySoft),
      const SizedBox(height: 12), Text(tr('No orders found for this account.', 'এই অ্যাকাউন্টে কোনো অর্ডার পাওয়া যায়নি।')),
      const SizedBox(height: 6), Text(tr('Orders placed with this account email will appear here.', 'এই অ্যাকাউন্টের ইমেইল দিয়ে করা অর্ডার এখানে দেখা যাবে।'), textAlign: TextAlign.center),
      const SizedBox(height: 12), OutlinedButton(onPressed: _loadOrders, child: Text(tr('Refresh', 'রিফ্রেশ'))),
    ])); }
    return RefreshIndicator(onRefresh: _loadOrders, child: ListView(padding: const EdgeInsets.all(14), children: _orders.map((o) {
      final items = o['items'] is List ? (o['items'] as List) : [];
      return Card(margin: const EdgeInsets.only(bottom: 12), child: ExpansionTile(
        title: Text(o['number']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy)),
        subtitle: Text('${o['status'] ?? 'PENDING'} • ৳${_number(o['total'])} BDT'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          ...items.whereType<Map>().map((i) => ListTile(dense: true, contentPadding: EdgeInsets.zero,
            title: Text(i['name']?.toString() ?? ''), subtitle: Text('× ${i['qty']}'), trailing: Text('৳${_number(i['price']) * _number(i['qty'])}'))),
          Align(alignment: Alignment.centerLeft, child: Text('${tr('Payment', 'পেমেন্ট')}: ${o['paymentMethod'] ?? ''} • ${o['paymentStatus'] ?? ''}')),
          if ((o['trackingCode'] ?? '').toString().isNotEmpty)
            Align(alignment: Alignment.centerLeft, child: Text('${tr('Tracking', 'ট্র্যাকিং')}: ${o['courier'] ?? ''} ${o['trackingCode']}')),
          Align(alignment: Alignment.centerLeft, child: Text('${o['address'] ?? ''}, ${o['district'] ?? ''}')),
        ],
      ));
    }).toList()));
  }

  Widget _profileView() {
    if (_isGuest) { return Center(child: FilledButton(onPressed: _ensureSignedIn, child: Text(tr('Sign in to view profile', 'প্রোফাইল দেখতে লগইন করুন')))); }
    if (_loadingProfile) { return const Center(child: CircularProgressIndicator()); }
    if (_profileError != null) { return _errorTile(_profileError!, _loadProfile); }
    return ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: AppTheme.navy, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_profileValue('name'), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5), Text(_profileValue('email'), style: const TextStyle(color: Colors.white70)),
      ])),
      const SizedBox(height: 14),
      _infoRow(Icons.phone_outlined, tr('Phone', 'ফোন'), _profileValue('phone')),
      _infoRow(Icons.home_outlined, tr('Address', 'ঠিকানা'), _profileValue('shippingAddress')),
      _infoRow(Icons.location_city_outlined, tr('City', 'শহর'), _profileValue('shippingCity')),
      _infoRow(Icons.markunread_mailbox_outlined, tr('Postal code', 'পোস্টাল কোড'), _profileValue('shippingPostalCode')),
      _infoRow(Icons.public, tr('Country', 'দেশ'), _profileValue('shippingCountry').isEmpty ? 'Bangladesh' : _profileValue('shippingCountry')),
      _infoRow(Icons.verified_user_outlined, tr('Two-factor security', 'দুই ধাপের নিরাপত্তা'), _profile?['twoFactorEnabled'] == true ? tr('Enabled', 'চালু') : tr('Not enabled', 'চালু নেই')),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _editProfile, icon: const Icon(Icons.edit_outlined), label: Text(tr('Edit profile', 'প্রোফাইল সম্পাদনা'))),
      OutlinedButton.icon(onPressed: _loadProfile, icon: const Icon(Icons.refresh), label: Text(tr('Refresh', 'রিফ্রেশ'))),
    ]);
  }

  Widget _infoRow(IconData icon, String label, String value) => Card(child: ListTile(
    leading: Icon(icon, color: AppTheme.navySoft), title: Text(label),
    subtitle: Text(value.isEmpty ? tr('Not added', 'যোগ করা হয়নি') : value),
  ));

  Widget _errorTile(String message, VoidCallback retry) => Center(child: Padding(
    padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.cloud_off, size: 42, color: AppTheme.navySoft),
      const SizedBox(height: 12), Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 12), OutlinedButton(onPressed: retry, child: Text(tr('Try again', 'আবার চেষ্টা করুন'))),
    ]),
  ));
}
