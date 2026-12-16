import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';

class StaffSignInScreen extends StatefulWidget {
  const StaffSignInScreen({
    required this.repository,
    required this.locale,
    super.key,
  });

  final AuthRepository repository;
  final Locale locale;

  @override
  State<StaffSignInScreen> createState() => _StaffSignInScreenState();
}

class _StaffSignInScreenState extends State<StaffSignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  String _portal = 'admin';
  bool _codeSent = false;
  bool _signedIn = false;
  bool _loading = false;
  String? _error;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(
        () => _error = tr(
          'Enter your email and password.',
          'ইমেইল ও পাসওয়ার্ড লিখুন।',
        ),
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repository.requestStaffLogin(
        email: _email.text,
        password: _password.text,
        portal: _portal,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _codeSent = true;
        _code.clear();
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Could not request a verification code.',
            'যাচাই কোড পাঠানো যায়নি।',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _verifyCode() async {
    if (_code.text.trim().length != 6) {
      setState(
        () => _error = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড লিখুন।'),
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repository.verifyStaffCode(
        email: _email.text,
        code: _code.text,
        portal: _portal,
      );
      if (mounted) {
        setState(() => _signedIn = true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Verification failed. Try again.',
            'যাচাই ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('XEVRONA')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_user,
                  color: AppTheme.success,
                  size: 58,
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Staff sign-in successful', 'স্টাফ লগইন সফল হয়েছে'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(_portal),
                  child: Text(tr('Open dashboard', 'ড্যাশবোর্ড খুলুন')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr('Staff sign in', 'স্টাফ লগইন'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(
              Icons.admin_panel_settings_outlined,
              size: 52,
              color: AppTheme.navy,
            ),
            const SizedBox(height: 16),
            Text(
              tr('XEVRONA Staff Portal', 'XEVRONA স্টাফ পোর্টাল'),
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'admin',
                  label: Text(tr('Admin', 'অ্যাডমিন')),
                ),
                ButtonSegment(
                  value: 'super',
                  label: Text(tr('Super Admin', 'সুপার অ্যাডমিন')),
                ),
              ],
              selected: {_portal},
              onSelectionChanged: _codeSent || _loading
                  ? null
                  : (selection) => setState(() => _portal = selection.first),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _email,
              enabled: !_codeSent && !_loading,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: tr('Work email', 'কর্মস্থলের ইমেইল'),
              ),
            ),
            if (!_codeSent) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                enabled: !_loading,
                decoration: InputDecoration(
                  labelText: tr('Password', 'পাসওয়ার্ড'),
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              Text(
                tr(
                  'Enter the one-time code sent to your authorised staff email.',
                  'অনুমোদিত স্টাফ ইমেইলে পাঠানো OTP কোড লিখুন।',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: InputDecoration(
                  labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppTheme.sale)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed:
                  _loading ? null : (_codeSent ? _verifyCode : _requestCode),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _codeSent
                          ? tr('Verify code', 'কোড যাচাই')
                          : tr('Send sign-in code', 'লগইন কোড পাঠান'),
                    ),
            ),
            if (_codeSent)
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _codeSent = false;
                          _code.clear();
                          _password.clear();
                          _error = null;
                        }),
                child: Text(tr('Start again', 'আবার শুরু করুন')),
              ),
          ],
        ),
      ),
    );
  }
}
