import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/firebase_push_service.dart';
import '../../../core/theme/app_theme.dart';
import 'product_management_screen.dart';
import 'staff_orders_screen.dart';

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({
    required this.apiClient,
    required this.portal,
    required this.locale,
    super.key,
  });

  final ApiClient apiClient;
  final String portal;
  final Locale locale;

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _pushEnabled = false;
  bool _pushBusy = false;
  String? _error;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;
  int number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  String money(dynamic value) => '৳${number(value)} BDT';

  @override
  void initState() {
    super.initState();
    _restorePushPreference();
    _load();
  }

  Future<void> _restorePushPreference() async {
    final enabled =
        await FirebasePushService.instance.staffNotificationsEnabled();
    if (mounted) setState(() => _pushEnabled = enabled);
  }

  Future<void> _togglePush() async {
    if (_pushBusy) return;
    setState(() => _pushBusy = true);
    try {
      if (_pushEnabled) {
        await FirebasePushService.instance.disableStaff(widget.apiClient);
        if (mounted) setState(() => _pushEnabled = false);
      } else {
        final enabled =
            await FirebasePushService.instance.enableStaff(widget.apiClient);
        if (mounted && enabled) {
          setState(() => _pushEnabled = true);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(tr(
              'Firebase is not configured or notification permission was denied.',
              'Firebase কনফিগার করা নেই অথবা নোটিফিকেশনের অনুমতি দেওয়া হয়নি।',
            ))),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _pushBusy = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.apiClient.get('/api/staff/mobile/dashboard');
      final staff = result['staff'];
      if (widget.portal == 'super' &&
          (staff is! Map || staff['role'] != 'SUPER_ADMIN')) {
        await widget.apiClient.clearStaffSession();
        throw const ApiException(
          'This account is not authorised for Super Admin access.',
          statusCode: 403,
        );
      }
      unawaited(
        FirebasePushService.instance.restoreStaffIfEnabled(widget.apiClient),
      );
      if (!mounted) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = tr(
          'Could not load the staff dashboard.',
          'স্টাফ ড্যাশবোর্ড লোড করা যায়নি।',
        );
        _loading = false;
      });
    }
  }

  Future<void> _signOut() async {
    // Push-token cleanup is best-effort; it must not block local sign-out.
    try {
      await FirebasePushService.instance.deactivateStaff(widget.apiClient);
    } catch (_) {
      // Continue with session cleanup.
    }
    try {
      await widget.apiClient.logoutStaff(portal: widget.portal);
    } catch (_) {
      try {
        await widget.apiClient.clearStaffSession();
      } catch (_) {
        // Restore the signed-out interface even if secure storage is unavailable.
      }
    }
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('You have been signed out.', 'আপনি সফলভাবে লগআউট করেছেন।'),
          ),
        ),
      );
    }
  }

  Widget _stat(String label, String value, IconData icon) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.navy, size: 25),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navy,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final staff = _data?['staff'] is Map
        ? Map<String, dynamic>.from(_data!['staff'] as Map)
        : <String, dynamic>{};
    final stats = _data?['stats'] is Map
        ? Map<String, dynamic>.from(_data!['stats'] as Map)
        : <String, dynamic>{};
    final permissions = _data?['permissions'] is Map
        ? Map<String, dynamic>.from(_data!['permissions'] as Map)
        : <String, dynamic>{};
    final superStats = _data?['superAdmin'] is Map
        ? Map<String, dynamic>.from(_data!['superAdmin'] as Map)
        : <String, dynamic>{};
    final lowStock =
        stats['lowStock'] is List ? stats['lowStock'] as List : const [];
    final recent = stats['recentOrders'] is List
        ? stats['recentOrders'] as List
        : const [];
    final role =
        staff['role']?.toString() == 'SUPER_ADMIN' ? 'Super Admin' : 'Admin';

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('XEVRONA $role', 'XEVRONA $role')),
        actions: [
          IconButton(
            tooltip: _pushEnabled
                ? tr('Disable notifications', 'নোটিফিকেশন বন্ধ করুন')
                : tr('Enable notifications', 'নোটিফিকেশন চালু করুন'),
            onPressed: _loading || _pushBusy ? null : _togglePush,
            icon: Icon(_pushEnabled
                ? Icons.notifications_active_outlined
                : Icons.notifications_off_outlined),
          ),
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(onPressed: _signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _load,
                          child: Text(tr('Try again', 'আবার চেষ্টা করুন')),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: AppTheme.navy,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundImage:
                                (staff['image']?.toString().isNotEmpty == true)
                                    ? NetworkImage(staff['image'].toString())
                                    : null,
                            child: staff['image']?.toString().isNotEmpty == true
                                ? null
                                : const Icon(Icons.person,
                                    color: AppTheme.navy),
                          ),
                          title: Text(
                            staff['name']?.toString() ?? 'XEVRONA Staff',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            staff['email']?.toString() ?? '',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr('Business overview', 'ব্যবসার সারসংক্ষেপ'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppTheme.navy,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      if (permissions['canReadOrders'] == true ||
                          permissions['canManageOrders'] == true) ...[
                        _stat(
                          tr("Today's sales", 'আজকের বিক্রি'),
                          money(stats['todaySales']),
                          Icons.today_outlined,
                        ),
                        _stat(
                          tr("Today's orders", 'আজকের অর্ডার'),
                          '${number(stats['todayCount'])}',
                          Icons.receipt_long_outlined,
                        ),
                        _stat(
                          tr('Last 30 days sales', 'গত ৩০ দিনের বিক্রি'),
                          money(stats['monthSales']),
                          Icons.trending_up,
                        ),
                        _stat(
                          tr('Pending orders', 'অপেক্ষমাণ অর্ডার'),
                          '${number(stats['pending'])}',
                          Icons.pending_actions_outlined,
                        ),
                      ],
                      if (permissions['canReadProducts'] == true)
                        _stat(
                          tr('Active products', 'সক্রিয় পণ্য'),
                          '${number(stats['activeProducts'])}',
                          Icons.inventory_2_outlined,
                        ),
                      if (staff['role'] == 'SUPER_ADMIN') ...[
                        const SizedBox(height: 12),
                        Text(
                          tr('Super Admin overview',
                              'সুপার অ্যাডমিন সারসংক্ষেপ'),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppTheme.navy,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        _stat(
                          tr('Total sales', 'মোট বিক্রি'),
                          money(superStats['totalSales']),
                          Icons.account_balance_wallet_outlined,
                        ),
                        _stat(
                          tr('Collected payments', 'আদায়কৃত পেমেন্ট'),
                          money(superStats['collected']),
                          Icons.payments_outlined,
                        ),
                        _stat(
                          tr('Active staff', 'সক্রিয় স্টাফ'),
                          '${number(superStats['activeStaff'])}',
                          Icons.groups_outlined,
                        ),
                        _stat(
                          tr('Customers', 'গ্রাহক'),
                          '${number(superStats['customerCount'])}',
                          Icons.people_outline,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        tr('Product permissions', 'পণ্য ব্যবস্থাপনার অনুমতি'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppTheme.navy,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in {
                                'canReadProducts': tr('View', 'দেখা'),
                                'canCreateProducts': tr('Create', 'তৈরি'),
                                'canEditProducts': tr('Edit', 'সম্পাদনা'),
                                'canPublishProducts': tr('Publish', 'প্রকাশ'),
                                'canArchiveProducts': tr('Archive', 'আর্কাইভ'),
                                'canDeleteProducts': tr('Delete', 'মুছে ফেলা'),
                                'canManageInventory':
                                    tr('Inventory', 'ইনভেন্টরি'),
                              }.entries)
                                Chip(
                                  avatar: Icon(
                                    permissions[entry.key] == true
                                        ? Icons.check_circle
                                        : Icons.lock_outline,
                                    size: 16,
                                    color: permissions[entry.key] == true
                                        ? AppTheme.success
                                        : AppTheme.navySoft,
                                  ),
                                  label: Text(entry.value),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (permissions['canReadOrders'] == true ||
                          permissions['canManageOrders'] == true)
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.receipt_long_outlined,
                              color: AppTheme.navy,
                            ),
                            title: Text(
                              tr('Order management', 'অর্ডার ব্যবস্থাপনা'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              tr(
                                'Review orders and update delivery tracking',
                                'অর্ডার দেখুন এবং ডেলিভারি ট্র্যাকিং আপডেট করুন',
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => StaffOrdersScreen(
                                  apiClient: widget.apiClient,
                                  locale: widget.locale,
                                  canManageOrders:
                                      permissions['canManageOrders'] == true,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (permissions['canReadProducts'] == true ||
                          permissions['canCreateProducts'] == true) ...[
                        const SizedBox(height: 12),
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.inventory_2_outlined,
                              color: AppTheme.navy,
                            ),
                            title: Text(
                              tr('Product management', 'পণ্য ব্যবস্থাপনা'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              tr(
                                'View, add, edit and manage inventory',
                                'পণ্য দেখা, যোগ, সম্পাদনা ও স্টক ব্যবস্থাপনা',
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProductManagementScreen(
                                  apiClient: widget.apiClient,
                                  locale: widget.locale,
                                  permissions: permissions,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (permissions['canReadOrders'] == true ||
                          permissions['canManageOrders'] == true) ...[
                        const SizedBox(height: 12),
                        Text(
                          tr('Recent orders', 'সাম্প্রতিক অর্ডার'),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppTheme.navy,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        if (recent.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              tr('No recent orders.', 'সাম্প্রতিক অর্ডার নেই।'),
                            ),
                          )
                        else
                          ...recent.whereType<Map>().map(
                                (order) => Card(
                                  child: ListTile(
                                    title:
                                        Text(order['number']?.toString() ?? ''),
                                    subtitle: Text(
                                      '${order['name'] ?? ''} • ${order['status'] ?? ''}',
                                    ),
                                    trailing: Text(
                                      money(order['total']),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ],
                      const SizedBox(height: 12),
                      if (permissions['canManageInventory'] == true) ...[
                        Text(
                          tr('Low stock', 'কম স্টক'),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppTheme.navy,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        if (lowStock.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              tr('No low-stock products.',
                                  'কম স্টকের পণ্য নেই।'),
                            ),
                          )
                        else
                          ...lowStock.whereType<Map>().map(
                                (item) => ListTile(
                                  title: Text(item['name']?.toString() ?? ''),
                                  trailing: Text('${number(item['stock'])}'),
                                ),
                              ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
