import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/sign_in_screen.dart';
import '../../dashboard/presentation/customer_dashboard_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.locale,
    required this.onLocaleChanged,
    required this.authRepository,
    required this.apiClient,
    super.key,
  });

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final AuthRepository authRepository;
  final ApiClient apiClient;

  bool get _isBangla => locale.languageCode == 'bn';

  void _openGuestShop(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDashboardScreen(
          apiClient: apiClient,
          authRepository: authRepository,
          locale: locale,
          onLocaleChanged: onLocaleChanged,
          isDarkMode: false,
          fontScale: 1.0,
          onDarkModeChanged: (_) {},
          onFontScaleChanged: (_) {},
          guestMode: true,
        ),
      ),
    );
  }

  Future<void> _openSignIn(BuildContext context) async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SignInScreen(repository: authRepository),
      ),
    );
    if (signedIn != true || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDashboardScreen(
          apiClient: apiClient,
          authRepository: authRepository,
          locale: locale,
          onLocaleChanged: onLocaleChanged,
          isDarkMode: false,
          fontScale: 1.0,
          onDarkModeChanged: (_) {},
          onFontScaleChanged: (_) {},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title =
        _isBangla ? 'বিশ্বজুড়ে কেনাকাটা, সহজে' : 'Shop the world, with ease';
    final subtitle = _isBangla
        ? 'XEVRONA-এর নতুন মোবাইল অভিজ্ঞতা তৈরি হচ্ছে।'
        : 'The new XEVRONA mobile experience is taking shape.';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'XEVRONA',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.4),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('EN')),
                ButtonSegment(value: 'bn', label: Text('বাং')),
              ],
              selected: {locale.languageCode},
              onSelectionChanged: (selection) =>
                  onLocaleChanged(Locale(selection.first)),
              showSelectedIcon: false,
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                textStyle: WidgetStatePropertyAll(
                  TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.public, color: AppTheme.gold, size: 34),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          height: 1.5,
                        ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      _isBangla
                          ? 'মোবাইল অ্যাপ • ফাউন্ডেশন'
                          : 'MOBILE APP • FOUNDATION',
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppTheme.navy,
                      size: 26,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isBangla
                                ? 'মূল মুদ্রা: বাংলাদেশি টাকা'
                                : 'Base currency: Bangladeshi Taka',
                            style: const TextStyle(
                              color: AppTheme.navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            '৳ BDT',
                            style: TextStyle(
                              color: AppTheme.navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _openSignIn(context),
              icon: const Icon(Icons.login),
              label: Text(
                _isBangla
                    ? 'লগইন / অ্যাকাউন্ট তৈরি'
                    : 'Sign in / Create account',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _openGuestShop(context),
              icon: const Icon(Icons.storefront_outlined),
              label: Text(
                _isBangla ? 'লগইন ছাড়া কেনাকাটা করুন' : 'Continue as guest',
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _isBangla ? 'পরবর্তী ধাপ' : 'What comes next',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            _RoadmapTile(
              icon: Icons.lock_outline,
              title: _isBangla
                  ? 'নিরাপদ অ্যাকাউন্ট ও OTP লগইন'
                  : 'Secure account and OTP sign-in',
            ),
            _RoadmapTile(
              icon: Icons.shopping_bag_outlined,
              title: _isBangla
                  ? 'পণ্য, কার্ট ও চেকআউট'
                  : 'Products, cart and checkout',
            ),
            _RoadmapTile(
              icon: Icons.receipt_long_outlined,
              title: _isBangla
                  ? 'অর্ডার ও ড্যাশবোর্ড'
                  : 'Orders and role-based dashboards',
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadmapTile extends StatelessWidget {
  const _RoadmapTile({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        leading: Icon(icon, color: AppTheme.navySoft),
        title: Text(title, style: const TextStyle(color: AppTheme.navy)),
      );
}
