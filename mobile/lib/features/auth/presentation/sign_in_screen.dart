import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/mobile_oauth_service.dart';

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
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _passwordMode = true;
  bool _registerMode = false;
  bool _forgotMode = false;
  final _confirmPasswordController = TextEditingController();
  bool _secondFactor = false;
  bool _loading = false;
  bool _signedIn = false;
  String? _error;
  late final MobileOAuthService _oauthService;
  StreamSubscription<Uri>? _oauthSubscription;
  bool _handlingOAuthCallback = false;

  @override
  void initState() {
    super.initState();
    _oauthService = MobileOAuthService(widget.repository);
    _oauthSubscription = _oauthService.uriLinkStream.listen(_handleOAuthUri);
    unawaited(_restoreOAuthCallback());
  }

  Future<void> _restoreOAuthCallback() async {
    try {
      final uri = await _oauthService.getInitialLink();
      if (uri != null) {
        await _handleOAuthUri(uri);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not resume sign-in. Please try again.');
      }
    }
  }

  Future<void> _handleOAuthUri(Uri uri) async {
    if (_handlingOAuthCallback) return;
    _handlingOAuthCallback = true;
    try {
      final result = await _oauthService.complete(uri);
      if (result == null || !mounted) return;
      if (result['secondFactorRequired'] == true) {
        setState(() {
          _emailController.text =
              result['email']?.toString() ?? _emailController.text;
          _secondFactor = true;
          _codeSent = true;
          _codeController.clear();
          _error = null;
        });
      } else {
        // A completed Google/Facebook handoff should return straight to the
        // in-app dashboard instead of leaving the user on a browser-style
        // success screen.
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not complete provider sign-in.');
      }
    } finally {
      _handlingOAuthCallback = false;
    }
  }

  Future<void> _startOAuth(String provider) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _oauthService.start(provider);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not open provider sign-in.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _codeController.dispose();
    _oauthSubscription?.cancel();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final isSecondFactor = _secondFactor;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_registerMode) {
        final password = _passwordController.text;
        if (_nameController.text.trim().isEmpty ||
            _emailController.text.trim().isEmpty ||
            password.length < 6 ||
            password.length > 15 ||
            password != _confirmPasswordController.text) {
          throw const ApiException(
              'Enter your name and valid email. Passwords must match and be 6–15 characters.');
        }
        await widget.repository.requestRegistrationCode(
          name: _nameController.text,
          email: _emailController.text,
          password: password,
        );
      } else if (isSecondFactor) {
        // The OTP verification API has already sent the second-factor code.
        // Requesting a normal sign-in OTP here would invalidate that code.
      } else if (_passwordMode) {
        await widget.repository.requestPasswordLogin(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await widget.repository.requestEmailCode(
          email: _emailController.text,
          name: _nameController.text,
        );
      }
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

  Future<void> _openForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter your email address first.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repository.requestPasswordResetCode(email: email);
      if (!mounted) return;
      setState(() {
        _forgotMode = true;
        _codeSent = true;
        _secondFactor = false;
        _passwordMode = false;
        _registerMode = false;
        _codeController.clear();
        _passwordController.clear();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not send a reset code. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyCode() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_forgotMode) {
        await widget.repository.completePasswordReset(
          email: _emailController.text,
          code: _codeController.text,
          password: _passwordController.text,
        );
        if (!mounted) return;
        setState(() {
          _forgotMode = false;
          _codeSent = false;
          _passwordMode = true;
          _passwordController.clear();
          _codeController.clear();
          _error = 'Password changed. Sign in with your new password.';
        });
        return;
      }
      final result = _registerMode
          ? await widget.repository.completeRegistration(
              name: _nameController.text,
              email: _emailController.text,
              password: _passwordController.text,
              code: _codeController.text,
            )
          : await widget.repository.verifyEmailCode(
              email: _emailController.text,
              code: _codeController.text,
              name: _nameController.text,
            );
      if (!mounted) return;
      if (result['secondFactorRequired'] == true) {
        // The server sent the second code as part of this response.
        setState(() {
          _secondFactor = true;
          final verifiedEmail = result['email']?.toString();
          if (verifiedEmail != null && verifiedEmail.isNotEmpty) {
            _emailController.text = verifiedEmail;
          }
          _codeSent = true;
          _codeController.clear();
        });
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
                Text(
                  tr('You are signed in', 'আপনি সফলভাবে লগইন করেছেন'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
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
              _secondFactor
                  ? tr('Extra verification', 'অতিরিক্ত যাচাইকরণ')
                  : _forgotMode
                      ? tr('Reset your password', 'পাসওয়ার্ড রিসেট করুন')
                      : _registerMode
                          ? tr('Create your XEVRONA account',
                              'XEVRONA অ্যাকাউন্ট তৈরি করুন')
                          : tr('Sign in to XEVRONA', 'XEVRONA-তে লগইন করুন'),
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (!_codeSent && !_secondFactor) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loading ? null : () => _startOAuth('google'),
                      icon: const Icon(Icons.g_mobiledata),
                      label: Text(tr('Google', 'Google')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _loading ? null : () => _startOAuth('facebook'),
                      icon: const Icon(Icons.facebook),
                      label: Text(tr('Facebook', 'Facebook')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  tr('or continue with email', 'অথবা ইমেইল দিয়ে চালিয়ে যান'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              _secondFactor
                  ? tr(
                      'Enter the second code sent to your email.',
                      'আপনার ইমেইলে পাঠানো দ্বিতীয় কোডটি লিখুন।',
                    )
                  : tr(
                      'We will send a one-time code to your email.',
                      'আপনার ইমেইলে একটি OTP কোড পাঠানো হবে।',
                    ),
            ),
            const SizedBox(height: 24),
            if (!_codeSent) ...[
              if (!_passwordMode || _registerMode)
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: tr('Full name', 'পূর্ণ নাম'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              if (!_passwordMode) const SizedBox(height: 14),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(
                  labelText: tr('Email address', 'ইমেইল ঠিকানা'),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_passwordMode || _registerMode) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: tr(
                        'Password (6–15 characters)', 'পাসওয়ার্ড (৬–১৫ অক্ষর)'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_registerMode) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      labelText: tr('Retype password', 'পাসওয়ার্ড আবার লিখুন'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    _registerMode
                        ? 'Verify your email to finish creating your account.'
                        : 'A one-time email code will be required after your password.',
                    'পাসওয়ার্ডের পর ইমেইলে পাঠানো OTP যাচাই করতে হবে।',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ] else ...[
              Text(
                _emailController.text,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (_forgotMode) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: tr('New password (6–15 characters)',
                        'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: InputDecoration(
                  labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                  border: const OutlineInputBorder(),
                  counterText: '',
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed:
                  _loading ? null : (!_codeSent ? _requestCode : _verifyCode),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _codeSent
                          ? tr(
                              _forgotMode ? 'Reset password' : 'Verify code',
                              _forgotMode
                                  ? 'পাসওয়ার্ড পরিবর্তন করুন'
                                  : 'কোড যাচাই করুন')
                          : tr(
                              _registerMode
                                  ? 'Create account and send code'
                                  : 'Send code',
                              _registerMode
                                  ? 'অ্যাকাউন্ট তৈরি ও কোড পাঠান'
                                  : 'কোড পাঠান'),
                    ),
            ),
            if (!_codeSent && _registerMode) ...[
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _registerMode = false;
                          _passwordMode = true;
                          _passwordController.clear();
                          _confirmPasswordController.clear();
                          _nameController.clear();
                          _error = null;
                        }),
                child: Text(tr('Back to sign in', 'লগইনে ফিরে যান')),
              ),
            ],
            if (!_codeSent && !_registerMode && _passwordMode) ...[
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _registerMode = true;
                          _passwordMode = true;
                          _passwordController.clear();
                          _confirmPasswordController.clear();
                          _nameController.clear();
                          _error = null;
                        }),
                child: Text(tr('Create account', 'নতুন অ্যাকাউন্ট তৈরি করুন')),
              ),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _passwordMode = false;
                          _nameController.clear();
                          _error = null;
                        }),
                child:
                    Text(tr('Sign in with email code', 'ইমেইল কোড দিয়ে লগইন')),
              ),
            ],
            if (!_codeSent && !_registerMode && !_passwordMode) ...[
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _passwordMode = true;
                          _nameController.clear();
                          _error = null;
                        }),
                child: Text(tr('Sign in with password', 'পাসওয়ার্ড দিয়ে লগইন')),
              ),
            ],
            if (!_codeSent && !_registerMode && _passwordMode) ...[
              TextButton(
                onPressed: _loading ? null : _openForgotPassword,
                child: Text(tr('Forgot password?', 'পাসওয়ার্ড ভুলে গেছেন?')),
              ),
            ],
            if (_codeSent && !_secondFactor) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _codeSent = false;
                          _secondFactor = false;
                          _forgotMode = false;
                          _registerMode = false;
                          _passwordMode = true;
                          _codeController.clear();
                          _error = null;
                        }),
                child: Text(tr('Back to sign in', 'লগইনে ফিরে যান')),
              ),
              TextButton(
                onPressed: _loading
                    ? null
                    : (_forgotMode ? _openForgotPassword : _requestCode),
                child: Text(tr('Send a new code', 'নতুন কোড পাঠান')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
