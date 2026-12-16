import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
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
    required this.apiClient,
    required this.onTwoFactorChanged,
    this.onEmailChanged,
    this.phone = '',
    this.email = '',
    this.xevronaId = '',
    this.twoFactorEnabled = false,
    super.key,
  });

  final Locale locale;
  final bool isDarkMode;
  final double fontScale;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<bool> onDarkModeChanged;
  final ValueChanged<double> onFontScaleChanged;
  final ApiClient apiClient;
  final ValueChanged<bool> onTwoFactorChanged;
  final ValueChanged<String>? onEmailChanged;
  final String phone;
  final String email;
  final String xevronaId;
  final bool twoFactorEnabled;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _storage = FlutterSecureStorage();
  bool _sound = true;
  bool _vibration = true;
  bool _orderNotifications = true;
  bool _loading = true;
  bool _twoFactorEnabled = false;
  late String _email;
  late String _phone;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;

  @override
  void initState() {
    super.initState();
    _twoFactorEnabled = widget.twoFactorEnabled;
    _email = widget.email;
    _phone = widget.phone;
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final sound = await _storage.read(key: 'settings_notification_sound');
    final vibration = await _storage.read(
      key: 'settings_notification_vibration',
    );
    final orders = await _storage.read(key: 'settings_order_notifications');
    if (!mounted) return;
    setState(() {
      _sound = sound != 'false';
      _vibration = vibration != 'false';
      _orderNotifications = orders != 'false';
      _loading = false;
    });
  }

  Future<void> _save(String key, bool value) =>
      _storage.write(key: key, value: value.toString());

  void _push(String title, List<Widget> children) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView(padding: const EdgeInsets.all(16), children: children),
        ),
      ),
    );
  }

  Widget _tile(
    String title,
    IconData icon,
    VoidCallback action, {
    String? subtitle,
  }) =>
      ListTile(
        leading: Icon(icon, color: AppTheme.navy),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: action,
      );

  Widget _group(List<Widget> children) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );

  Widget _divider() => const Divider(height: 1, indent: 16, endIndent: 16);

  Future<void> _openLinkedPhone() async {
    final phoneController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetPhone = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change linked phone', 'সংযুক্ত ফোন পরিবর্তন')),
          content: TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: tr('New phone number', 'নতুন ফোন নম্বর'),
              hintText: '+8801XXXXXXXXX',
              helperText: tr(
                'Use international format, including country code.',
                'দেশের কোডসহ আন্তর্জাতিক ফরম্যাটে লিখুন।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = phoneController.text.trim();
                if (RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\d{4,10}).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\d{4,10}).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
).hasMatch(value)) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send SMS code', 'SMS কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetPhone == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/phone-change/request',
        body: {'phone': targetPhone},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new phone', 'নতুন ফোন যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(
                    'Enter the SMS verification code sent to:',
                    'এই নম্বরে পাঠানো SMS যাচাইকরণ কোড লিখুন:',
                  )),
                  const SizedBox(height: 6),
                  Text(targetPhone, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('Verification code', 'যাচাইকরণ কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          if (!RegExp(r'^\\d{4,10}$').hasMatch(code)) {
                            setDialogState(() => error = tr(
                              'Enter the verification code.',
                              'যাচাইকরণ কোড লিখুন।',
                            ));
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/phone-change/verify',
                              body: {'phone': targetPhone, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(tr('Verify and update', 'যাচাই করে পরিবর্তন করুন')),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _phone = targetPhone);
        messenger.showSnackBar(SnackBar(
          content: Text(tr('Phone number updated.', 'ফোন নম্বর পরিবর্তন হয়েছে।')),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
            'Could not start phone verification. Please try again.',
            'ফোন যাচাই শুরু করা যায়নি। আবার চেষ্টা করুন।',
          )),
        ));
      }
    } finally {
      phoneController.dispose();
      codeController.dispose();
    }
  }

  Future<void> _openChangeEmail() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    try {
      final targetEmail = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Change Email', 'ইমেইল পরিবর্তন')),
          content: TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: tr('New email address', 'নতুন ইমেইল ঠিকানা'),
              helperText: tr(
                'A verification code will be sent to this address.',
                'এই ঠিকানায় যাচাইকরণ কোড পাঠানো হবে।',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final value = emailController.text.trim().toLowerCase();
                if (value.isNotEmpty && value.contains('@')) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(tr('Send code', 'কোড পাঠান')),
            ),
          ],
        ),
      );
      if (targetEmail == null || !mounted) return;

      await widget.apiClient.post(
        '/api/customer/email-change/request',
        body: {'email': targetEmail},
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Verify new email', 'নতুন ইমেইল যাচাই')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Enter the 6-digit code sent to:',
                      'এই ঠিকানায় পাঠানো ৬ সংখ্যার কোড দিন:',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    targetEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    decoration: InputDecoration(
                      labelText: tr('6-digit code', '৬ সংখ্যার কোড'),
                      counterText: '',
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, style: const TextStyle(color: AppTheme.sale)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogContext, false),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final isSixDigits = code.length == 6 &&
                              code.codeUnits.every(
                                (unit) => unit >= 48 && unit <= 57,
                              );
                          if (!isSixDigits) {
                            setDialogState(
                              () => error = tr(
                                'Enter the 6-digit code.',
                                '৬ সংখ্যার কোড লিখুন।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/email-change/verify',
                              body: {'email': targetEmail, 'code': code},
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = e.message;
                                saving = false;
                              });
                            }
                          } catch (_) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                error = tr(
                                  'Could not verify the code. Try again.',
                                  'কোড যাচাই করা যায়নি। আবার চেষ্টা করুন।',
                                );
                                saving = false;
                              });
                            }
                          }
                        },
                  child: Text(
                    tr('Verify and update', 'যাচাই করে পরিবর্তন করুন'),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (verified == true && mounted) {
        setState(() => _email = targetEmail);
        widget.onEmailChanged?.call(targetEmail);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr('Email address updated.', 'ইমেইল ঠিকানা পরিবর্তন হয়েছে।'),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not change the email address.',
                'ইমেইল ঠিকানা পরিবর্তন করা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      emailController.dispose();
      codeController.dispose();
    }
  }

  void _openAccountSecurity() {
    _push(tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'), [
      _tile(
        tr('XEVRONA ID', 'XEVRONA আইডি'),
        Icons.badge_outlined,
        _openXevronaId,
        subtitle: tr(
          'Your unique customer identity',
          'আপনার ইউনিক কাস্টমার পরিচয়',
        ),
      ),
      _divider(),
      _tile(
        tr('Change Email', 'ইমেইল পরিবর্তন'),
        Icons.alternate_email,
        _openChangeEmail,
        subtitle: _email.isEmpty
            ? tr('Verify a new email address', 'নতুন ইমেইল যাচাই করুন')
            : _email,
      ),
      _divider(),
      _tile(
        tr('Change Password', 'পাসওয়ার্ড পরিবর্তন'),
        Icons.lock_outline,
        _openChangePassword,
        subtitle: tr(
          'Update your sign-in password',
          'লগইন পাসওয়ার্ড আপডেট করুন',
        ),
      ),
      _divider(),
      _tile(
        tr('Two-factor authentication', 'টু-ফ্যাক্টর নিরাপত্তা'),
        Icons.verified_user_outlined,
        () => _openTwoFactor(),
        subtitle: _twoFactorEnabled
            ? tr('Enabled', 'চালু আছে')
            : tr('Disabled', 'বন্ধ আছে'),
      ),
      _divider(),
      _tile(
        tr('Account Logs', 'অ্যাকাউন্ট লগ'),
        Icons.history,
        _openAccountLogs,
        subtitle: tr(
          'Phone details and account activity',
          'ফোনের তথ্য ও অ্যাকাউন্ট কার্যকলাপ',
        ),
      ),
      _divider(),
      _tile(
        tr('Delete Account', 'অ্যাকাউন্ট মুছুন'),
        Icons.delete_outline,
        _openDeleteAccount,
        subtitle: tr(
          'Account deletion information',
          'অ্যাকাউন্ট মুছে ফেলার তথ্য',
        ),
      ),
    ]);
  }

  Future<void> _openChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final navigator = Navigator.of(dialogContext);
          final messenger = ScaffoldMessenger.of(context);
          var saving = false;
          String? error;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: Text(tr('Change Password', 'পাসওয়ার্ড পরিবর্তন')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: current,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr('Current password', 'বর্তমান পাসওয়ার্ড'),
                        helperText: tr(
                          'Leave blank if you are setting a password for the first time.',
                          'প্রথমবার পাসওয়ার্ড সেট করলে ফাঁকা রাখুন।',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: next,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'New password (6–15 characters)',
                          'নতুন পাসওয়ার্ড (৬–১৫ অক্ষর)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Confirm new password',
                          'নতুন পাসওয়ার্ড নিশ্চিত করুন',
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: AppTheme.sale),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: Text(tr('Cancel', 'বাতিল')),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (next.text.length < 6 || next.text.length > 15) {
                            setDialogState(
                              () => error = tr(
                                'New password must be 6–15 characters.',
                                'নতুন পাসওয়ার্ড ৬–১৫ অক্ষরের হতে হবে।',
                              ),
                            );
                            return;
                          }
                          if (next.text != confirm.text) {
                            setDialogState(
                              () => error = tr(
                                'Passwords do not match.',
                                'পাসওয়ার্ড মিলছে না।',
                              ),
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            error = null;
                          });
                          try {
                            await widget.apiClient.post(
                              '/api/customer/password',
                              body: {
                                'current': current.text,
                                'next': next.text,
                              },
                            );
                            if (!navigator.mounted || !mounted) return;
                            navigator.pop();
                            if (messenger.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr(
                                      'Password updated successfully.',
                                      'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } on ApiException catch (e) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = e.message;
                            });
                          } catch (_) {
                            if (!navigator.mounted) return;
                            setDialogState(() {
                              saving = false;
                              error = tr(
                                'Could not update the password. Try again.',
                                'পাসওয়ার্ড পরিবর্তন করা যায়নি। আবার চেষ্টা করুন।',
                              );
                            });
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('Save', 'সংরক্ষণ')),
                ),
              ],
            ),
          );
        },
      );
    } finally {
      current.dispose();
      next.dispose();
      confirm.dispose();
    }
  }

  Future<void> _verifyTwoFactorCode({
    required String enteredCode,
    required bool enabled,
    required ValueNotifier<bool> saving,
    required ValueNotifier<bool> verified,
    required ValueNotifier<String?> error,
  }) async {
    if (enteredCode.length != 6 || int.tryParse(enteredCode) == null) {
      error.value = tr('Enter the 6-digit code.', '৬ সংখ্যার কোড দিন।');
      return;
    }
    saving.value = true;
    error.value = null;
    try {
      final result = await widget.apiClient.post(
        '/api/customer/2fa/verify',
        body: {'code': enteredCode, 'enabled': enabled},
      );
      if (!mounted) {
        return;
      }
      setState(() => _twoFactorEnabled = result['enabled'] == true);
      widget.onTwoFactorChanged(_twoFactorEnabled);
      verified.value = true;
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (_) {
      error.value = tr(
        'Verification failed. Request a new code.',
        'যাচাই ব্যর্থ হয়েছে। নতুন কোড নিন।',
      );
    } finally {
      saving.value = false;
    }
  }

  Future<void> _openTwoFactor() async {
    final enabled = !_twoFactorEnabled;
    try {
      final request = await widget.apiClient.post(
        '/api/customer/2fa/request',
        body: {'enabled': enabled},
      );
      if (request['enabled'] == enabled) {
        if (!mounted) {
          return;
        }
        setState(() => _twoFactorEnabled = enabled);
        widget.onTwoFactorChanged(enabled);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? tr(
                      'Two-factor authentication is enabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা চালু হয়েছে।',
                    )
                  : tr(
                      'Two-factor authentication is disabled.',
                      'টু-ফ্যাক্টর নিরাপত্তা বন্ধ হয়েছে।',
                    ),
            ),
          ),
        );
        return;
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not send the verification code.',
                'যাচাই কোড পাঠানো যায়নি।',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }
    final code = TextEditingController();
    final navigator = Navigator.of(context);
    final saving = ValueNotifier<bool>(false);
    final verified = ValueNotifier<bool>(false);
    final error = ValueNotifier<String?>(null);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              tr('Verify security change', 'নিরাপত্তা পরিবর্তন যাচাই'),
            ),
            content: ValueListenableBuilder<bool>(
              valueListenable: verified,
              builder: (context, isVerified, _) => isVerified
                  ? Text(
                      tr(
                        'Your security setting has been updated.',
                        'আপনার নিরাপত্তা সেটিংস আপডেট হয়েছে।',
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(
                            'Enter the 6-digit code sent to your account email.',
                            'আপনার অ্যাকাউন্টের ইমেইলে পাঠানো ৬ সংখ্যার কোড দিন।',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: code,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: tr('Verification code', 'যাচাই কোড'),
                          ),
                        ),
                        ValueListenableBuilder<String?>(
                          valueListenable: error,
                          builder: (context, message, _) => message == null
                              ? const SizedBox.shrink()
                              : Text(
                                  message,
                                  style: const TextStyle(color: AppTheme.sale),
                                ),
                        ),
                      ],
                    ),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: saving,
                builder: (context, isSaving, _) => ValueListenableBuilder<bool>(
                  valueListenable: verified,
                  builder: (context, isVerified, _) => TextButton(
                    onPressed: isSaving ? null : () => navigator.pop(),
                    child: Text(
                      isVerified
                          ? tr('Done', 'সম্পন্ন')
                          : tr('Cancel', 'বাতিল'),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: verified,
                builder: (context, isVerified, _) {
                  if (isVerified) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: saving,
                    builder: (context, isSaving, _) => FilledButton(
                      onPressed: isSaving
                          ? null
                          : () => _verifyTwoFactorCode(
                                enteredCode: code.text.trim(),
                                enabled: enabled,
                                saving: saving,
                                verified: verified,
                                error: error,
                              ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('Verify', 'যাচাই করুন')),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      code.dispose();
      saving.dispose();
      verified.dispose();
      error.dispose();
    }
  }

  void _openXevronaId() {
    _push(tr('XEVRONA ID', 'XEVRONA আইডি'), [
      const Icon(Icons.badge_outlined, size: 48, color: AppTheme.navy),
      const SizedBox(height: 12),
      Text(
        widget.xevronaId.isEmpty
            ? tr('Not assigned yet', 'এখনো বরাদ্দ হয়নি')
            : widget.xevronaId,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Your customer ID is assigned securely by XEVRONA when your account is created. New IDs start from 271200.',
          'আপনার অ্যাকাউন্ট তৈরি হলে XEVRONA সার্ভার নিরাপদভাবে কাস্টমার আইডি বরাদ্দ করে। নতুন আইডি 271200 থেকে শুরু।',
        ),
      ),
    ]);
  }

  void _openAccountLogs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(tr('Account Logs', 'অ্যাকাউন্ট লগ'))),
          body: FutureBuilder<Map<String, dynamic>>(
            future: widget.apiClient.get('/api/customer/account-logs'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(
                        'Could not load account activity. Please try again.',
                        'অ্যাকাউন্ট কার্যকলাপ লোড করা যায়নি। আবার চেষ্টা করুন।',
                      ),
                    ),
                  ),
                );
              }
              final data = snapshot.data ?? <String, dynamic>{};
              final phone = (data['phone'] ?? '').toString();
              final raw = data['logs'];
              final logs = raw is List
                  ? raw
                      .whereType<Map>()
                      .map((item) => Map<String, dynamic>.from(item))
                      .toList()
                  : <Map<String, dynamic>>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(tr('Linked phone', 'সংযুক্ত ফোন')),
                    subtitle: Text(
                      phone.isEmpty ? tr('Not linked', 'যুক্ত নেই') : phone,
                    ),
                  ),
                  const Divider(),
                  if (logs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'No account activity has been recorded yet.',
                          'এখনো কোনো অ্যাকাউন্ট কার্যকলাপ রেকর্ড হয়নি।',
                        ),
                      ),
                    )
                  else
                    ...logs.map((log) {
                      final event = (log['event'] ?? '').toString();
                      final detail = (log['detail'] ?? event).toString();
                      final loggedPhone = (log['phone'] ?? '').toString();
                      final created = DateTime.tryParse(
                        (log['createdAt'] ?? '').toString(),
                      )?.toLocal();
                      final when = created == null
                          ? ''
                          : '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        leading: Icon(
                          event == 'SIGN_IN'
                              ? Icons.login
                              : Icons.manage_accounts_outlined,
                        ),
                        title: Text(detail),
                        subtitle: Text(
                          [
                            if (when.isNotEmpty) when,
                            if (loggedPhone.isNotEmpty)
                              '${tr('Phone', 'ফোন')}: $loggedPhone',
                          ].join(' • '),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'For your security, passwords and OTP codes are never stored in account logs.',
                      'আপনার নিরাপত্তার জন্য পাসওয়ার্ড ও OTP অ্যাকাউন্ট লগে সংরক্ষণ করা হয় না।',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDeleteAccount() {
    _push(tr('Delete Account', 'অ্যাকাউন্ট মুছুন'), [
      const Icon(
        Icons.warning_amber_rounded,
        size: 46,
        color: Colors.deepOrange,
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'Account deletion is not enabled yet. It must include identity re-verification and a review of order records and legal retention requirements. No account data has been deleted.',
          'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। এটি চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার/আইনগত রেকর্ড সংরক্ষণের বিষয় নিশ্চিত করতে হবে। কোনো অ্যাকাউন্ট ডেটা মুছে ফেলা হয়নি।',
        ),
      ),
    ]);
  }

  Future<void> _openNotifications() async {
    // Ensure saved preferences have loaded before the page builds its switches.
    if (_loading) await _loadPreferences();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Notification', 'নোটিফিকেশন'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (!_loading) ...[
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Sound', 'সাউন্ড')),
                    value: _sound,
                    onChanged: (v) {
                      setPageState(() => _sound = v);
                      _save('settings_notification_sound', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.vibration,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Vibrations', 'ভাইব্রেশন')),
                    value: _vibration,
                    onChanged: (v) {
                      setPageState(() => _vibration = v);
                      _save('settings_notification_vibration', v);
                    },
                  ),
                  _divider(),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.navy,
                    ),
                    title: Text(tr('Order Notification', 'অর্ডার নোটিফিকেশন')),
                    value: _orderNotifications,
                    onChanged: (v) {
                      setPageState(() => _orderNotifications = v);
                      _save('settings_order_notifications', v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  tr(
                    'These preferences are saved on this device. Actual push notification delivery still requires notification-service integration.',
                    'এই পছন্দগুলো এই ডিভাইসে সংরক্ষিত হয়। প্রকৃত পুশ নোটিফিকেশন পাঠাতে নোটিফিকেশন সার্ভিস যুক্ত করতে হবে।',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseFontSize() async {
    var selected = widget.fontScale;
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Font Size', 'ফন্ট সাইজ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Preview text', 'নমুনা লেখা'),
                style: TextStyle(fontSize: 16 * selected),
              ),
              Slider(
                value: selected,
                min: 0.9,
                max: 1.2,
                divisions: 6,
                label: selected.toStringAsFixed(2),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: Text(tr('Apply', 'প্রয়োগ করুন')),
            ),
          ],
        ),
      ),
    );
    if (result != null) widget.onFontScaleChanged(result);
  }

  void _openFontSize() {
    _push(tr('Font Size', 'ফন্ট সাইজ'), [
      ListTile(
        title: Text(tr('Current size', 'বর্তমান সাইজ')),
        subtitle: Text(widget.fontScale.toStringAsFixed(2)),
      ),
      FilledButton.icon(
        onPressed: _chooseFontSize,
        icon: const Icon(Icons.text_fields),
        label: Text(tr('Adjust font size', 'ফন্ট সাইজ পরিবর্তন করুন')),
      ),
    ]);
  }

  void _openDarkMode() {
    var enabled = widget.isDarkMode;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatefulBuilder(
          builder: (pageContext, setPageState) => Scaffold(
            appBar: AppBar(title: Text(tr('Dark Mode', 'ডার্ক মোড'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text(tr('Enable Dark Mode', 'ডার্ক মোড চালু করুন')),
                  value: enabled,
                  onChanged: (value) {
                    setPageState(() => enabled = value);
                    widget.onDarkModeChanged(value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFaq() {
    final items = <({String en, String bn, String answerEn, String answerBn})>[
      (
        en: 'How do I place an order?',
        bn: 'কীভাবে অর্ডার করব?',
        answerEn:
            'Choose a product, select any available variant, add it to your cart, choose a delivery address and place your order.',
        answerBn:
            'পণ্য নির্বাচন করুন, প্রয়োজন হলে ভ্যারিয়েন্ট বাছাই করুন, কার্টে যোগ করুন, ডেলিভারি ঠিকানা নির্বাচন করে অর্ডার দিন।',
      ),
      (
        en: 'How can I pay for my order?',
        bn: 'অর্ডারের মূল্য কীভাবে দেব?',
        answerEn:
            'Cash on Delivery is available when offered at checkout. Other online payment methods will appear only when enabled for your account and region.',
        answerBn:
            'Checkout-এ Cash on Delivery দেখালে সেটি ব্যবহার করতে পারবেন। অনলাইন পেমেন্ট চালু হলে আপনার অ্যাকাউন্ট ও অঞ্চলের জন্য উপলভ্য পদ্ধতি দেখানো হবে।',
      ),
      (
        en: 'How do I manage delivery addresses?',
        bn: 'ডেলিভারি ঠিকানা কীভাবে পরিচালনা করব?',
        answerEn:
            'Open your profile and choose Address Book. You can add, edit or remove saved addresses and select a default address for checkout.',
        answerBn:
            'প্রোফাইল থেকে Address Book খুলুন। সেখানে ঠিকানা যোগ, সম্পাদনা বা মুছে ফেলতে পারবেন এবং Checkout-এর জন্য Default address নির্বাচন করতে পারবেন।',
      ),
      (
        en: 'Where can I track my orders?',
        bn: 'অর্ডারের অবস্থা কোথায় দেখব?',
        answerEn:
            'Open your profile and go to Orders to review the orders associated with your account.',
        answerBn:
            'প্রোফাইল থেকে Orders খুললে আপনার অ্যাকাউন্টের অর্ডারগুলো দেখতে পারবেন।',
      ),
      (
        en: 'What is my XEVRONA ID?',
        bn: 'আমার XEVRONA ID কী?',
        answerEn:
            'Your XEVRONA ID is a unique customer identity assigned by the platform when your account is created.',
        answerBn:
            'XEVRONA ID হলো আপনার ইউনিক কাস্টমার পরিচয়, যা অ্যাকাউন্ট তৈরি হলে প্ল্যাটফর্ম থেকে বরাদ্দ করা হয়।',
      ),
      (
        en: 'Where can I review account activity?',
        bn: 'অ্যাকাউন্টের কার্যকলাপ কোথায় দেখব?',
        answerEn:
            'Open Settings → Account & Security → Account Logs to review available sign-in and account activity records.',
        answerBn:
            'Settings → Account & Security → Account Logs থেকে লগইন ও অ্যাকাউন্ট কার্যকলাপের রেকর্ড দেখতে পারবেন।',
      ),
      (
        en: 'How do I change the app language or appearance?',
        bn: 'অ্যাপের ভাষা বা চেহারা কীভাবে বদলাব?',
        answerEn:
            'Open Settings to change English/Bengali, Dark Mode and Font Size. Your display preferences are saved on this device.',
        answerBn:
            'Settings থেকে English/Bengali, Dark Mode এবং Font Size পরিবর্তন করুন। আপনার ডিসপ্লে পছন্দ এই ডিভাইসে সংরক্ষিত থাকে।',
      ),
      (
        en: 'How do I check for app updates?',
        bn: 'অ্যাপের আপডেট কীভাবে দেখব?',
        answerEn:
            'Open Settings → About → Check for Updates. Available public Android releases can be downloaded from XEVRONA GitHub Releases.',
        answerBn:
            'Settings → About → Check for Updates খুলুন। প্রকাশিত Android আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড করা যাবে।',
      ),
      (
        en: 'Can I delete my account from the app?',
        bn: 'অ্যাপ থেকে কি অ্যাকাউন্ট মুছতে পারব?',
        answerEn:
            'Account deletion is not enabled yet. It will require identity re-verification and a review of order-record retention requirements.',
        answerBn:
            'অ্যাকাউন্ট মুছে ফেলার সুবিধা এখনো চালু হয়নি। চালু করতে পরিচয় পুনরায় যাচাই এবং অর্ডার রেকর্ড সংরক্ষণের নিয়ম পর্যালোচনা প্রয়োজন।',
      ),
      (
        en: 'How can I contact XEVRONA?',
        bn: 'XEVRONA-এর সাথে যোগাযোগ করব কীভাবে?',
        answerEn:
            'Use Settings → Feedback to open your email app and send feedback to the support address.',
        answerBn:
            'Settings → Feedback থেকে ইমেইল অ্যাপ খুলে Support ঠিকানায় মতামত পাঠাতে পারবেন।',
      ),
    ];

    _push(tr('FAQ', 'সাধারণ জিজ্ঞাসা'), [
      for (final item in items)
        ExpansionTile(
          title: Text(tr(item.en, item.bn)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(tr(item.answerEn, item.answerBn)),
              ),
            ),
          ],
        ),
    ]);
  }

  Future<void> _openFeedback() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@xevrona.shop',
      queryParameters: {'subject': 'XEVRONA App Feedback'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('No email app is available.', 'ইমেইল অ্যাপ পাওয়া যায়নি।'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not open email app.', 'ইমেইল অ্যাপ খোলা যায়নি।'),
            ),
          ),
        );
      }
    }
  }

  void _openAbout() {
    _push(tr('About', 'সম্পর্কে'), [
      const SizedBox(height: 8),
      const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 52,
          color: AppTheme.navy,
        ),
      ),
      const Center(
        child: Text(
          'XEVRONA',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 12),
      _tile(
        tr('Check for Updates', 'আপডেট দেখুন'),
        Icons.system_update_alt,
        () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppUpdateScreen(isBangla: _bn),
            ),
          );
        },
      ),
      _divider(),
      _tile(
        tr('License Information', 'লাইসেন্স তথ্য'),
        Icons.description_outlined,
        () {
          showLicensePage(
            context: context,
            applicationName: 'XEVRONA',
            applicationLegalese: '© XEVRONA',
          );
        },
      ),
      _divider(),
      _tile(tr('Terms of Service', 'সেবার শর্তাবলি'), Icons.gavel_outlined, () {
        _openPolicy('https://xevrona.shop/pages/terms');
      }),
      _divider(),
      _tile(
        tr('Privacy Policy', 'গোপনীয়তা নীতি'),
        Icons.privacy_tip_outlined,
        () {
          _openPolicy('https://xevrona.shop/pages/privacy');
        },
      ),
    ]);
  }

  Future<void> _openPolicy(String url) async {
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Could not open the policy page.',
                'নীতিমালা পৃষ্ঠা খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Settings', 'সেটিংস'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
          children: [
            _group([
              _tile(
                tr('Linked Phone', 'সংযুক্ত ফোন'),
                Icons.phone_android,
                _openLinkedPhone,
                subtitle: _phone.isEmpty
                    ? tr('View linked number', 'সংযুক্ত নম্বর দেখুন')
                    : _phone,
              ),
              _divider(),
              _tile(
                tr('Account & Security', 'অ্যাকাউন্ট ও নিরাপত্তা'),
                Icons.security,
                _openAccountSecurity,
              ),
              _divider(),
              _tile(
                tr('Notification', 'নোটিফিকেশন'),
                Icons.notifications_outlined,
                _openNotifications,
              ),
              _divider(),
              _tile(tr('Font Size', 'ফন্ট সাইজ'), Icons.text_fields,
                  _openFontSize),
              _divider(),
              _tile(
                tr('Dark Mode', 'ডার্ক মোড'),
                Icons.dark_mode_outlined,
                _openDarkMode,
                subtitle:
                    widget.isDarkMode ? tr('On', 'চালু') : tr('Off', 'বন্ধ'),
              ),
              _divider(),
              _tile('FAQ', Icons.help_outline, _openFaq),
              _divider(),
              _tile(
                tr('Feedback', 'মতামত জানান'),
                Icons.feedback_outlined,
                _openFeedback,
              ),
              _divider(),
              _tile(tr('About', 'সম্পর্কে'), Icons.info_outline, _openAbout),
            ]),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.language_outlined, color: AppTheme.navy),
              title: Text(tr('Language', 'ভাষা')),
              subtitle: Text(_bn ? 'বাংলা' : 'English'),
              trailing: const Icon(Icons.swap_horiz),
              onTap: () {
                widget.onLocaleChanged(
                  _bn ? const Locale('en') : const Locale('bn'),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
}
