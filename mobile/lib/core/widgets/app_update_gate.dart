import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Blocks app usage only when a published release explicitly declares a
/// minimum supported version. Network failures fail open so users are not
/// locked out while offline.
class AppUpdateGate extends StatefulWidget {
  const AppUpdateGate({required this.child, required this.isBangla, super.key});

  final Widget child;
  final bool isBangla;

  @override
  State<AppUpdateGate> createState() => _AppUpdateGateState();
}

class _AppUpdateGateState extends State<AppUpdateGate> {
  static const _installerChannel =
      MethodChannel('shop.xevrona.app_update/install');
  String? _requiredVersion;
  String? _apkUrl;
  bool _loading = true;
  bool _openingInstaller = false;

  String tr(String en, String bn) => widget.isBangla ? bn : en;

  int _compareVersions(String a, String b) {
    List<int> parse(String value) => value
        .split('.')
        .map((part) =>
            int.tryParse(part.replaceAll(RegExp(r'[^0-9].*'), '')) ?? 0)
        .toList();
    final left = parse(a);
    final right = parse(b);
    for (var i = 0; i < 3; i++) {
      final l = i < left.length ? left[i] : 0;
      final r = i < right.length ? right[i] : 0;
      if (l != r) return l.compareTo(r);
    }
    return 0;
  }

  Future<void> _checkPolicy() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final response = await http.get(
        Uri.parse(
          'https://api.github.com/repos/Rashed24170937/XEVRONA/releases?per_page=20',
        ),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': 'XEVRONA-Mobile-App',
        },
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! List) return;

      for (final release in decoded.whereType<Map<String, dynamic>>()) {
        final tag = (release['tag_name'] ?? '').toString();
        if (!tag.startsWith('mobile-v') ||
            release['draft'] == true ||
            release['prerelease'] == true) {
          continue;
        }
        final body = (release['body'] ?? '').toString();
        final match = RegExp(
          r'\[minimum-supported-version:\s*(\d+\.\d+\.\d+)\]',
          caseSensitive: false,
        ).firstMatch(body);
        if (match == null) return;
        final minimum = match.group(1)!;
        if (_compareVersions(info.version, minimum) >= 0) return;

        final assets =
            release['assets'] is List ? release['assets'] as List : const [];
        for (final asset in assets.whereType<Map>()) {
          final name = (asset['name'] ?? '').toString().toLowerCase();
          final url = (asset['browser_download_url'] ?? '').toString();
          final uri = Uri.tryParse(url);
          if (name == 'xevrona-android.apk' &&
              uri?.scheme == 'https' &&
              uri?.host == 'github.com') {
            if (mounted) {
              setState(() {
                _requiredVersion = minimum;
                _apkUrl = url;
              });
            }
            return;
          }
        }
        return;
      }
    } on SocketException {
      // Fail open when offline.
    } on FormatException {
      // Ignore malformed remote metadata.
    } on Exception {
      // Never block app startup because the update service is unavailable.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _installUpdate() async {
    final url = _apkUrl;
    if (url == null) return;
    setState(() => _openingInstaller = true);
    try {
      await _installerChannel.invokeMethod<int>(
        'downloadAndInstall',
        <String, Object>{'url': url},
      );
    } on PlatformException {
      // The update screen remains available to retry from Settings.
    } finally {
      if (mounted) setState(() => _openingInstaller = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _checkPolicy();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _requiredVersion == null) return widget.child;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.system_update_alt, size: 64),
                  const SizedBox(height: 20),
                  Text(
                    tr('Update required', 'আপডেট আবশ্যক'),
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('This XEVRONA version is no longer supported. Update to version $_requiredVersion to continue using the app.',
                        'এই XEVRONA ভার্সনটি আর সমর্থিত নয়। অ্যাপ ব্যবহার চালিয়ে যেতে $_requiredVersion ভার্সনে আপডেট করুন.'),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _openingInstaller ? null : _installUpdate,
                      icon: const Icon(Icons.download),
                      label: Text(
                        _openingInstaller
                            ? tr('Opening…', 'খোলা হচ্ছে…')
                            : tr('Update Now', 'এখনই আপডেট করুন'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Android will ask you to confirm installation. If the update does not start, open App Update from Settings after installation permission is enabled.',
                        'Android ইনস্টল নিশ্চিত করতে বলবে। আপডেট শুরু না হলে ইনস্টল অনুমতি চালু করে Settings থেকে App Update খুলুন.'),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
