import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';

class AppUpdateScreen extends StatefulWidget {
  const AppUpdateScreen({required this.isBangla, super.key});
  final bool isBangla;
  @override
  State<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _UpdateCheckException implements Exception {
  const _UpdateCheckException(this.message);
  final String message;
}

class _AppUpdateScreenState extends State<AppUpdateScreen> {
  static const MethodChannel _installerChannel = MethodChannel(
    'shop.xevrona.app_update/install',
  );
  String _currentVersion = '—';
  String? _latestVersion, _releaseNotes, _downloadUrl, _error;
  bool _checking = true, _opening = false;
  String tr(String en, String bn) => widget.isBangla ? bn : en;

  @override
  void initState() {
    super.initState();
    _checkForUpdates();
  }

  int _compareVersions(String a, String b) {
    List<int> parts(String value) => value
        .split('.')
        .map(
          (part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9].*'), '')) ?? 0,
        )
        .toList();
    final left = parts(a), right = parts(b);
    for (var i = 0; i < 3; i++) {
      final l = i < left.length ? left[i] : 0;
      final r = i < right.length ? right[i] : 0;
      if (l != r) return l.compareTo(r);
    }
    return 0;
  }

  Future<void> _checkForUpdates() async {
    setState(() {
      _checking = true;
      _error = null;
      _latestVersion = null;
      _downloadUrl = null;
      _releaseNotes = null;
    });

    String? current;
    try {
      // Read and show the installed app version before contacting GitHub.
      final info = await PackageInfo.fromPlatform();
      current = info.version;
      if (!mounted) return;
      setState(() => _currentVersion = current!);

      final response = await http.get(
        Uri.parse(
          'https://api.github.com/repos/Rashed24170937/XEVRONA/releases?per_page=20',
        ),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': 'XEVRONA-Mobile-App',
        },
      ).timeout(const Duration(seconds: 25));

      if (response.statusCode == 403 || response.statusCode == 429) {
        final rateLimited = response.headers['x-ratelimit-remaining'] == '0' ||
            response.statusCode == 429;
        throw _UpdateCheckException(
          rateLimited
              ? tr(
                  'GitHub temporarily limited update checks. Please try again later.',
                  'GitHub সাময়িকভাবে আপডেট চেক সীমিত করেছে। কিছুক্ষণ পর আবার চেষ্টা করুন।',
                )
              : tr(
                  'GitHub denied the update request (HTTP 403). Please try again later.',
                  'GitHub আপডেট অনুরোধ অনুমোদন করেনি (HTTP 403)। পরে আবার চেষ্টা করুন।',
                ),
        );
      }
      if (response.statusCode == 404) {
        throw _UpdateCheckException(
          tr(
            'The GitHub releases endpoint was not found (HTTP 404).',
            'GitHub Release ঠিকানা পাওয়া যায়নি (HTTP 404)।',
          ),
        );
      }
      if (response.statusCode != 200) {
        throw _UpdateCheckException(
          tr(
            'GitHub update service returned HTTP ${response.statusCode}.',
            'GitHub আপডেট সার্ভার HTTP ${response.statusCode} ত্রুটি দিয়েছে।',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const FormatException('Unexpected GitHub releases response');
      }

      Map<String, dynamic>? release;
      for (final item in decoded.whereType<Map<String, dynamic>>()) {
        final tag = (item['tag_name'] ?? '').toString();
        if (tag.startsWith('mobile-v') &&
            item['draft'] != true &&
            item['prerelease'] != true) {
          release = item;
          break;
        }
      }

      if (release == null) {
        throw _UpdateCheckException(
          tr(
            'No public XEVRONA mobile release is available yet.',
            'এখনো কোনো পাবলিক XEVRONA মোবাইল Release পাওয়া যায়নি।',
          ),
        );
      }

      final tag = (release['tag_name'] ?? '').toString();
      final latest = tag.replaceFirst('mobile-v', '');
      if (latest.isEmpty || latest == tag) {
        throw const FormatException('Invalid mobile release tag');
      }

      final assets =
          release['assets'] is List ? release['assets'] as List : const [];
      String? apk;
      for (final item in assets.whereType<Map>()) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        final url = (item['browser_download_url'] ?? '').toString();
        final parsed = Uri.tryParse(url);
        if (name == 'xevrona-android.apk' &&
            parsed?.scheme == 'https' &&
            parsed?.host == 'github.com') {
          apk = url;
          break;
        }
      }

      if (!mounted) return;
      setState(() {
        _latestVersion = latest;
        _releaseNotes = (release?['body'] ?? '')
            .toString()
            .replaceAll(
              RegExp(
                r'\[minimum-supported-version:\s*\d+\.\d+\.\d+\]',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        _downloadUrl = apk;
        _checking = false;
      });
    } on _UpdateCheckException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _checking = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _error = tr(
          'GitHub did not respond in time. Check your connection and try again.',
          'GitHub সময়মতো উত্তর দেয়নি। সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
        );
        _checking = false;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _error = tr(
          'Could not connect to GitHub. Check your internet connection or network restrictions.',
          'GitHub-এ সংযোগ করা যায়নি। ইন্টারনেট বা নেটওয়ার্ক সীমাবদ্ধতা পরীক্ষা করুন।',
        );
        _checking = false;
      });
    } on http.ClientException {
      if (!mounted) return;
      setState(() {
        _error = tr(
          'The network connection to GitHub failed. Please try again.',
          'GitHub-এর সঙ্গে নেটওয়ার্ক সংযোগ ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
        );
        _checking = false;
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _error = tr(
          'GitHub returned an unreadable update response.',
          'GitHub থেকে পাওয়া আপডেট তথ্য পড়া যায়নি।',
        );
        _checking = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = tr(
          'Update check failed: ${error.runtimeType}. Please try again.',
          'আপডেট চেক ব্যর্থ হয়েছে (${error.runtimeType})। আবার চেষ্টা করুন।',
        );
        _checking = false;
      });
    } finally {
      // Keep the installed version visible even when GitHub is unavailable.
      if (mounted) {
        setState(() {
          if (current != null) _currentVersion = current;
          _checking = false;
        });
      }
    }
  }

  bool get _hasUpdate =>
      _latestVersion != null &&
      _compareVersions(_latestVersion!, _currentVersion) > 0;

  Future<void> _openUpdate() async {
    final url = _downloadUrl;
    if (url == null) return;
    setState(() => _opening = true);
    try {
      await _installerChannel.invokeMethod<int>(
        'downloadAndInstall',
        <String, Object>{'url': url},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Download started. Android will ask you to confirm installation when it finishes.',
                'ডাউনলোড শুরু হয়েছে। শেষ হলে Android ইনস্টল করার অনুমতি চাইবে।',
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
                'Could not open the download link.',
                'ডাউনলোড লিংক খোলা যায়নি।',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _opening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('App updates', 'অ্যাপ আপডেট'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.system_update_alt,
                    color: AppTheme.champagne,
                    size: 44,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'XEVRONA',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('Keep your app up to date', 'অ্যাপটি সবসময় আপডেট রাখুন'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(tr('Installed version', 'ইনস্টল করা ভার্সন')),
                    trailing: Text(
                      _currentVersion,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(tr('Latest version', 'সর্বশেষ ভার্সন')),
                    trailing: Text(
                      _latestVersion ?? '—',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_checking)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              _statusCard(Icons.info_outline, _error!)
            else if (_hasUpdate)
              _statusCard(
                Icons.new_releases_outlined,
                tr('A new version is available.', 'নতুন ভার্সন পাওয়া গেছে।'),
                success: true,
              )
            else
              _statusCard(
                Icons.check_circle_outline,
                tr(
                  'You are using the latest available version.',
                  'আপনি সর্বশেষ প্রকাশিত ভার্সন ব্যবহার করছেন।',
                ),
                success: true,
              ),
            if ((_releaseNotes ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('What is new', 'নতুন কী আছে'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(_releaseNotes!),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_hasUpdate &&
                _downloadUrl != null &&
                defaultTargetPlatform == TargetPlatform.android)
              FilledButton.icon(
                onPressed: _opening ? null : _openUpdate,
                icon: const Icon(Icons.download),
                label: Text(
                  _opening
                      ? tr('Opening download…', 'ডাউনলোড খুলছে…')
                      : tr('Update Now', 'এখনই আপডেট করুন'),
                ),
              ),
            if (_hasUpdate &&
                _downloadUrl != null &&
                defaultTargetPlatform == TargetPlatform.iOS)
              _statusCard(
                Icons.info_outline,
                tr(
                  'The Android installer is not available for iOS. iOS updates will be provided through the App Store when published.',
                  'Android ইনস্টলার iOS-এ ব্যবহার করা যাবে না। iOS সংস্করণ প্রকাশিত হলে App Store থেকে আপডেট পাবেন।',
                ),
              ),
            if (_hasUpdate && _downloadUrl == null)
              _statusCard(
                Icons.warning_amber_outlined,
                tr(
                  'The release does not include an Android installer yet.',
                  'এই রিলিজে এখনো Android ইনস্টলার যুক্ত হয়নি।',
                ),
              ),
            OutlinedButton.icon(
              onPressed: _checking ? null : _checkForUpdates,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Check again', 'আবার চেক করুন')),
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'Updates are downloaded from XEVRONA GitHub Releases. Android may ask you to allow installation from your browser. The app cannot install updates silently.',
                'আপডেট XEVRONA GitHub Releases থেকে ডাউনলোড হবে। Android ব্রাউজার থেকে ইনস্টল করার অনুমতি চাইতে পারে। অ্যাপ নিজে থেকে নীরবে আপডেট ইনস্টল করতে পারে না।',
              ),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

  Widget _statusCard(IconData icon, String message, {bool success = false}) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: success ? AppTheme.success : AppTheme.navySoft),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
}
