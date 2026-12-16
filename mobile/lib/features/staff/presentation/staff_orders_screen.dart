import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';

class StaffOrdersScreen extends StatefulWidget {
  const StaffOrdersScreen({
    required this.apiClient,
    required this.locale,
    required this.canManageOrders,
    super.key,
  });

  final ApiClient apiClient;
  final Locale locale;
  final bool canManageOrders;

  @override
  State<StaffOrdersScreen> createState() => _StaffOrdersScreenState();
}

class _StaffOrdersScreenState extends State<StaffOrdersScreen> {
  static const _statuses = <String, String>{
    'PENDING': 'New order',
    'CONFIRMED': 'Confirmed',
    'PROCESSING': 'Processing',
    'SHIPPED': 'Shipped',
    'DELIVERED': 'Delivered',
    'CANCELLED': 'Cancelled',
    'RETURNED': 'Returned',
  };

  final _search = TextEditingController();
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  bool _saving = false;
  String? _statusFilter;
  String? _error;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;
  int number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  String money(dynamic value) => '৳${number(value)} BDT';
  String statusLabel(String? value) => _bn
      ? const {
            'PENDING': 'নতুন অর্ডার',
            'CONFIRMED': 'নিশ্চিত',
            'PROCESSING': 'প্রসেসিং',
            'SHIPPED': 'পাঠানো হয়েছে',
            'DELIVERED': 'ডেলিভারি সম্পন্ন',
            'CANCELLED': 'বাতিল',
            'RETURNED': 'ফেরত',
          }[value] ??
          value ??
          ''
      : _statuses[value] ?? value ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool loadMore = false}) async {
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
      final query = <String, String>{
        if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
        if (_statusFilter != null) 'status': _statusFilter!,
        'page': '$requestedPage',
      };
      final result = await widget.apiClient.get(
        '/api/staff/mobile/orders?${Uri(queryParameters: query).query}',
      );
      if (!mounted) return;
      final incoming = result['orders'] is List
          ? (result['orders'] as List)
              .whereType<Map>()
              .map((v) => Map<String, dynamic>.from(v))
              .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _orders = loadMore ? [..._orders, ...incoming] : incoming;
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
        _error = tr('Could not load orders.', 'অর্ডার লোড করা যায়নি।');
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _editOrder(Map<String, dynamic> order) async {
    String status = order['status']?.toString() ?? 'PENDING';
    final courier = TextEditingController(
      text: order['courier']?.toString() ?? '',
    );
    final tracking = TextEditingController(
      text: order['trackingCode']?.toString() ?? '',
    );
    final note = TextEditingController(
      text: order['adminNote']?.toString() ?? '',
    );
    final items = order['items'] is List ? order['items'] as List : const [];
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${tr('Order', 'অর্ডার')} ${order['number'] ?? ''}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${order['name'] ?? ''} • ${order['phone'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text('${order['address'] ?? ''}, ${order['district'] ?? ''}'),
                  const Divider(height: 20),
                  for (final raw in items.whereType<Map>())
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${raw['name'] ?? ''} × ${raw['qty'] ?? 0}',
                            ),
                          ),
                          Text(
                            money(number(raw['price']) * number(raw['qty'])),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 20),
                  Text(
                    '${tr('Subtotal', 'সাবটোটাল')}: ${money(order['subtotal'])}',
                  ),
                  Text(
                    '${tr('Delivery', 'ডেলিভারি')}: ${money(order['shipping'])}',
                  ),
                  Text(
                    '${tr('Total', 'মোট')}: ${money(order['total'])}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('Order status', 'অর্ডারের অবস্থা'),
                    ),
                    items: _statuses.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(_bn ? statusLabel(e.key) : e.value),
                          ),
                        )
                        .toList(),
                    onChanged: widget.canManageOrders
                        ? (v) => setDialogState(() => status = v ?? status)
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${tr('Payment status', 'পেমেন্ট অবস্থা')}: ${order['paymentStatus'] ?? 'UNPAID'}',
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: courier,
                    readOnly: !widget.canManageOrders,
                    decoration: InputDecoration(
                      labelText: tr('Courier', 'কুরিয়ার'),
                    ),
                  ),
                  TextField(
                    controller: tracking,
                    readOnly: !widget.canManageOrders,
                    decoration: InputDecoration(
                      labelText: tr('Tracking code', 'ট্র্যাকিং কোড'),
                    ),
                  ),
                  TextField(
                    controller: note,
                    readOnly: !widget.canManageOrders,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: tr(
                        'Internal admin note',
                        'অভ্যন্তরীণ অ্যাডমিন নোট',
                      ),
                    ),
                  ),
                  if (status == 'DELIVERED' && order['paymentMethod'] == 'COD')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        tr(
                          'COD will automatically be marked as paid when delivered.',
                          'COD অর্ডার ডেলিভারি হলে স্বয়ংক্রিয়ভাবে পরিশোধিত হবে।',
                        ),
                        style: const TextStyle(color: AppTheme.success),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  _saving ? null : () => Navigator.pop(dialogContext, false),
              child: Text(
                widget.canManageOrders
                    ? tr('Cancel', 'বাতিল')
                    : tr('Close', 'বন্ধ করুন'),
              ),
            ),
            if (widget.canManageOrders)
              FilledButton(
                onPressed: _saving
                    ? null
                    : () async {
                        setDialogState(() => _saving = true);
                        try {
                          await widget.apiClient.patch(
                            '/api/staff/mobile/orders',
                            body: {
                              'id': order['id'],
                              'status': status,
                              'courier': courier.text.trim(),
                              'trackingCode': tracking.text.trim(),
                              'adminNote': note.text.trim(),
                            },
                          );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } on ApiException catch (e) {
                          _message(e.message);
                        } catch (_) {
                          _message(
                            tr(
                              'Could not update order.',
                              'অর্ডার আপডেট করা যায়নি।',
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
                    : Text(tr('Save changes', 'পরিবর্তন সংরক্ষণ')),
              ),
          ],
        ),
      ),
    );
    courier.dispose();
    tracking.dispose();
    note.dispose();
    if (saved == true && mounted) {
      _message(tr('Order updated.', 'অর্ডার আপডেট হয়েছে।'));
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Order management', 'অর্ডার ব্যবস্থাপনা')),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: tr(
                        'Order no. / phone / customer',
                        'অর্ডার নম্বর / ফোন / গ্রাহক',
                      ),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: _load,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String?>(
                  value: _statusFilter,
                  hint: Text(tr('All', 'সব')),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(tr('All', 'সব')),
                    ),
                    ..._statuses.entries.map(
                      (e) => DropdownMenuItem<String?>(
                        value: e.key,
                        child: Text(_bn ? statusLabel(e.key) : e.value),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _statusFilter = v);
                    _load();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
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
                    : _orders.isEmpty
                        ? Center(
                            child: Text(
                              tr('No orders found.',
                                  'কোনো অর্ডার পাওয়া যায়নি।'),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _orders.length + (_hasMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == _orders.length) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    child: Center(
                                      child: OutlinedButton(
                                        onPressed: _loadingMore
                                            ? null
                                            : () => _load(loadMore: true),
                                        child: _loadingMore
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : Text(
                                                tr(
                                                  'Load more orders',
                                                  'আরও অর্ডার দেখুন',
                                                ),
                                              ),
                                      ),
                                    ),
                                  );
                                }
                                final order = _orders[index];
                                return Card(
                                  child: ListTile(
                                    onTap: () => _editOrder(order),
                                    title: Text(
                                      order['number']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${order['name'] ?? ''} • ${order['phone'] ?? ''}\n${statusLabel(order['status']?.toString())} • ${order['paymentStatus'] ?? ''}',
                                    ),
                                    isThreeLine: true,
                                    trailing: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          money(order['total']),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.navy,
                                          ),
                                        ),
                                        Text(
                                          order['paymentMethod']?.toString() ??
                                              '',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
