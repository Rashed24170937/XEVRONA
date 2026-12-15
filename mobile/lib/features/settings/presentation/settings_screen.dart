import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import 'app_update_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.locale,
    required this.isDarkMode,
    required this.fontScale,
    required this.onLocaleChanged,
    required this.onDarkModeChanged,
    required this.onFontScaleChanged,
    super.key,
  });

  final Locale locale;
  final bool isDarkMode;
  final double fontScale;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<bool> onDarkModeChanged;
  final ValueChanged<double> onFontScaleChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _storage = FlutterSecureStorage();
  bool _sound = true;
  bool _vibration = true;
  bool _orderNotifications = true;
  bool _loading = true;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final sound = await _storage.read(key: 'settings_notification_sound');
    final vibration = await _storage.read(key: 'settings_notification_vibration');
    final orders = await _storage.read(key: 'settings_order_notifications');
    if (!mounted) return;
    setState(() {
      _sound = sound != 'false';
      _vibration = vibration != 'false';
      _orderNotifications = orders != 'false';
      _loading = false;
    });
  }

  Future<void> _savePreference(String key, bool value) =>
      _storage.write(key: key, value: value.toString());

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {
        'subject': 'XEVRONA App Feedback',
        'body': 'Please describe your feedback here:',
      },
    );
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
        _message(tr('No email app is available on this device.', 'এই ডিভাইসে ইমেইল অ্যাপ পাওয়া যায়নি।'));
      }
    } catch (_) {
      if (mounted) _message(tr('Could not open your email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'));
    }
  }

  void _openFaq() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _InformationScreen(
        title: tr('FAQ', 'সাধারণ জিজ্ঞাসা'),
        isBangla: _bn,
        children: [
          _FaqItem(tr('How do I place an order?', 'কীভাবে অর্ডার করব?'),
              tr('Choose a product, add it to your cart, select a delivery address and place a Cash on Delivery order.', 'পণ্য নির্বাচন করে কার্টে যোগ করুন, ডেলিভারি ঠিকানা বেছে নিয়ে ক্যাশ অন ডেলিভারি অর্ডার করুন।')),
          _FaqItem(tr('How can I manage my addresses?', 'ঠিকানা কীভাবে পরিচালনা করব?'),
              tr('Open You → Address Book to add, edit or choose your default delivery address.', 'You → Address Book থেকে ঠিকানা যোগ, সম্পাদনা বা ডিফল্ট ঠিকানা নির্বাচন করুন।')),
          _FaqItem(tr('How do I track an order?', 'অর্ডার কীভাবে দেখব?'),
              tr('Open My Orders to view your order history and available status details.', 'My Orders খুলে অর্ডারের তালিকা ও পাওয়া স্ট্যাটাস দেখুন।')),
          _FaqItem(tr('How do I update the app?', 'অ্যাপ কীভাবে আপডেট করব?'),
              tr('Open Settings → About → Check for updates.', 'Settings → About → Check for updates খুলুন।')),
          _FaqItem(tr('How do I contact support?', 'সাপোর্টে যোগাযোগ করব কীভাবে?'),
              tr('Use Feedback in Settings to open an email to XEVRONA support.', 'Settings-এর Feedback ব্যবহার করে XEVRONA সাপোর্টে ইমেইল পাঠান।')),
        ],
      ),
    ));
  }

  void _openAbout() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _InformationScreen(
        title: tr('About XEVRONA', 'XEVRONA সম্পর্কে'),
        isBangla: _bn,
        children: [
          const SizedBox(height: 8),
          const Center(child: Icon(Icons.shopping_bag_outlined, size: 54, color: AppTheme.navy)),
          const SizedBox(height: 12),
          const Center(child: Text('XEVRONA', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.navy))),
          const SizedBox(height: 8),
          Center(child: Text(tr('A marketplace for everyday discoveries.', 'আপনার প্রতিদিনের প্রয়োজনীয় কেনাকাটার মার্কেটপ্লেস।'), textAlign: TextAlign.center)),
          const SizedBox(height: 18),
          ListTile(
            leading: const Icon(Icons.system_update_alt),
            title: Text(tr('Check for updates', 'আপডেট চেক করুন')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            )),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(tr('License information', 'লাইসেন্স তথ্য')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'XEVRONA',
              applicationLegalese: '© XEVRONA',
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(tr('App version', 'অ্যাপ ভার্সন')),
            subtitle: const Text('XEVRONA Mobile'),
          ),
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
      children: [
        _section(tr('Preferences', 'পছন্দসমূহ')),
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.language_outlined, color: AppTheme.navy),
            title: Text(tr('Language', 'ভাষা')),
            subtitle: Text(_bn ? 'বাংলা' : 'English'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              widget.onLocaleChanged(_bn ? const Locale('en') : const Locale('bn'));
              Navigator.of(context).pop();
            },
          ),
          const Divider(height: 1),
          if (_loading)
            const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator())
          else ...[
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined, color: AppTheme.navy),
              title: Text(tr('Sound', 'সাউন্ড')),
              value: _sound,
              onChanged: (value) {
                setState(() => _sound = value);
                _savePreference('settings_notification_sound', value);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.vibration, color: AppTheme.navy),
              title: Text(tr('Vibrations', 'ভাইব্রেশন')),
              value: _vibration,
              onChanged: (value) {
                setState(() => _vibration = value);
                _savePreference('settings_notification_vibration', value);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.local_shipping_outlined, color: AppTheme.navy),
              title: Text(tr('Order notifications', 'অর্ডার নোটিফিকেশন')),
              value: _orderNotifications,
              onChanged: (value) {
                setState(() => _orderNotifications = value);
                _savePreference('settings_order_notifications', value);
              },
            ),
          ],
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.text_fields, color: AppTheme.navy),
            title: Text(tr('Font size', 'ফন্ট সাইজ')),
            subtitle: Text(_fontLabel(widget.fontScale)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _chooseFontSize,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined, color: AppTheme.navy),
            title: Text(tr('Dark mode', 'ডার্ক মোড')),
            value: widget.isDarkMode,
            onChanged: widget.onDarkModeChanged,
          ),
        ])),
        const SizedBox(height: 18),
        _section(tr('Help & support', 'সহায়তা ও সাপোর্ট')),
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.help_outline, color: AppTheme.navy),
            title: const Text('FAQ'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openFaq,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.feedback_outlined, color: AppTheme.navy),
            title: Text(tr('Feedback', 'মতামত জানান')),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openFeedback,
          ),
        ])),
        const SizedBox(height: 18),
        _section(tr('About', 'সম্পর্কে')),
        Card(child: ListTile(
          leading: const Icon(Icons.info_outline, color: AppTheme.navy),
          title: Text(tr('About XEVRONA', 'XEVRONA সম্পর্কে')),
          subtitle: Text(tr('Updates, licenses and app information', 'আপডেট, লাইসেন্স ও অ্যাপের তথ্য')),
          trailing: const Icon(Icons.chevron_right),
          onTap: _openAbout,
        )),
      ],
    ),
  );

  String _fontLabel(double scale) {
    if (scale < 0.96) return tr('Small', 'ছোট');
    if (scale > 1.04) return tr('Large', 'বড়');
    return tr('Default', 'স্বাভাবিক');
  }

  Widget _section(String label) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.navy)),
  );

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font size', 'ফন্ট সাইজ')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('Preview text', 'নমুনা লেখা'), style: TextStyle(fontSize: 16 * selected)),
            Slider(
              value: selected,
              min: 0.9,
              max: 1.2,
              divisions: 6,
              label: selected.toStringAsFixed(2),
              onChanged: (value) => setDialogState(() => selected = value),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(tr('Small', 'ছোট')),
              Text(tr('Large', 'বড়')),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr('Cancel', 'বাতিল'))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, selected), child: Text(tr('Apply', 'প্রয়োগ করুন'))),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }
}

class _FaqItem {
  const _FaqItem(this.question, this.answer);
  final String question;
  final String answer;
}

class _InformationScreen extends StatelessWidget {
  const _InformationScreen({
    required this.title,
    required this.isBangla,
    required this.children,
  });
  final String title;
  final bool isBangla;
  final List<Object> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: children.map((child) {
        if (child is _FaqItem) {
          return Card(
            child: ExpansionTile(
              title: Text(child.question, style: const TextStyle(fontWeight: FontWeight.w700)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [Align(alignment: Alignment.centerLeft, child: Text(child.answer))],
            ),
          );
        }
        return child is Widget ? child : const SizedBox.shrink();
      }).toList(),
    ),
  );
}
