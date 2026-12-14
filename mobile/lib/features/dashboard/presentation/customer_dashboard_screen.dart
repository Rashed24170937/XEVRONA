import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({
    required this.apiClient,
    required this.locale,
    super.key,
  });

  final ApiClient apiClient;
  final Locale locale;

  @override
  State<CustomerDashboardScreen> createState() => _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _signingOut = false;
  String? _error;

  bool get _isBangla => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _isBangla ? bn : en;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.apiClient.get('/api/customer/profile');
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = tr('Could not load your account. Check your connection.',
            'অ্যাকাউন্ট লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।');
        _loading = false;
      });
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await widget.apiClient.logout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not sign out. Please try again.',
            'লগআউট করা যায়নি। আবার চেষ্টা করুন।'))),
      );
    }
  }

  String _value(String key) => (_profile?[key] ?? '').toString().trim();

  @override
  Widget build(BuildContext context) {
    final name = _value('name');
    final email = _value('email');

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('My Account', 'আমার অ্যাকাউন্ট')),
        actions: [
          IconButton(
            tooltip: tr('Sign out', 'লগআউট'),
            onPressed: _signingOut ? null : _signOut,
            icon: _signingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off, size: 44, color: AppTheme.navySoft),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _loadProfile,
                            child: Text(tr('Try again', 'আবার চেষ্টা করুন')),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadProfile,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppTheme.navy,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: Colors.white,
                                foregroundImage: _value('image').isNotEmpty
                                    ? NetworkImage(_value('image'))
                                    : null,
                                child: _value('image').isEmpty
                                    ? const Icon(Icons.person, color: AppTheme.navy, size: 30)
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name.isEmpty ? tr('XEVRONA Customer', 'XEVRONA গ্রাহক') : name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      email,
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.82)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          tr('Account overview', 'অ্যাকাউন্টের সারসংক্ষেপ'),
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: AppTheme.navy,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Column(
                            children: [
                              _ProfileRow(
                                icon: Icons.phone_outlined,
                                label: tr('Phone', 'ফোন'),
                                value: _value('phone').isEmpty ? tr('Not added', 'যোগ করা হয়নি') : _value('phone'),
                              ),
                              const Divider(height: 1),
                              _ProfileRow(
                                icon: Icons.location_on_outlined,
                                label: tr('Delivery city', 'ডেলিভারির শহর'),
                                value: _value('shippingCity').isEmpty
                                    ? tr('Not added', 'যোগ করা হয়নি')
                                    : _value('shippingCity'),
                              ),
                              const Divider(height: 1),
                              _ProfileRow(
                                icon: Icons.public,
                                label: tr('Country', 'দেশ'),
                                value: _value('shippingCountry').isEmpty
                                    ? tr('Bangladesh', 'বাংলাদেশ')
                                    : _value('shippingCountry'),
                              ),
                              const Divider(height: 1),
                              _ProfileRow(
                                icon: Icons.verified_user_outlined,
                                label: tr('Two-factor security', 'দুই ধাপের নিরাপত্তা'),
                                value: _profile?['twoFactorEnabled'] == true
                                    ? tr('Enabled', 'চালু')
                                    : tr('Not enabled', 'চালু নেই'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                const Icon(Icons.account_balance_wallet_outlined, color: AppTheme.navy),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    tr('Marketplace base currency', 'মার্কেটপ্লেসের মূল মুদ্রা'),
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy),
                                  ),
                                ),
                                const Text(
                                  '৳ BDT',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.navy),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _loadProfile,
                          icon: const Icon(Icons.refresh),
                          label: Text(tr('Refresh account', 'অ্যাকাউন্ট রিফ্রেশ করুন')),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.navySoft),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: const TextStyle(color: AppTheme.navy)),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.navy),
              ),
            ),
          ],
        ),
      );
}
