import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_repository.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.repository});

  final AuthRepository repository;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _secondFactor = false;
  bool _loading = false;
  bool _signedIn = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final isSecondFactor = _secondFactor;
    setState(() { _loading = true; _error = null; });
    try {
      await widget.repository.requestEmailCode(
        email: _emailController.text,
        name: _nameController.text,
      );
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _secondFactor = isSecondFactor;
        _codeController.clear();
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyCode() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.repository.verifyEmailCode(
        email: _emailController.text,
        code: _codeController.text,
        name: _nameController.text,
      );
      if (!mounted) return;
      if (result['secondFactorRequired'] == true) {
        setState(() { _secondFactor = true; _codeController.clear(); });
      } else {
        setState(() => _signedIn = true);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    String tr(String en, String bn) => isBn ? bn : en;

    if (_signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('XEVRONA')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 64),
                const SizedBox(height: 16),
                Text(tr('You are signed in', 'আপনি সফলভাবে লগইন করেছেন'),
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(_emailController.text),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(tr('Continue', 'এগিয়ে যান')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('XEVRONA')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.lock_outline, color: AppTheme.navy, size: 42),
            const SizedBox(height: 18),
            Text(
              _secondFactor ? tr('Extra verification', 'অতিরিক্ত যাচাইকরণ') : tr('Sign in to XEVRONA', 'XEVRONA-তে লগইন করুন'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.navy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(_secondFactor
                ? tr('Enter the second code sent to your email.', 'আপনার ইমেইলে পাঠানো দ্বিতীয় কোডটি লিখুন।')
                : tr('We will send a one-time code to your email.', 'আপনার ইমেইলে একটি OTP কোড পাঠানো হবে।')),
            const SizedBox(height: 24),
            if (!_codeSent) ...[
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: tr('Name (optional)', 'নাম (ঐচ্ছিক)'), border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(labelText: tr('Email address', 'ইমেইল ঠিকানা'), border: const OutlineInputBorder()),
              ),
            ] else ...[
              Text(_emailController.text, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: InputDecoration(labelText: tr('6-digit code', '৬ সংখ্যার কোড'), border: const OutlineInputBorder(), counterText: ''),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _loading ? null : (!_codeSent ? _requestCode : _verifyCode),
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_codeSent ? tr('Verify code', 'কোড যাচাই করুন') : tr('Send code', 'কোড পাঠান')),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loading ? null : () => setState(() {
                  _codeSent = false; _secondFactor = false; _codeController.clear(); _error = null;
                }),
                child: Text(tr('Use another email', 'অন্য ইমেইল ব্যবহার করুন')),
              ),
              TextButton(
                onPressed: _loading ? null : _requestCode,
                child: Text(tr('Send a new code', 'নতুন কোড পাঠান')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
