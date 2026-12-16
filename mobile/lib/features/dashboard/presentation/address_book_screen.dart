import 'package:material_ui/material_ui.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';

class AddressBookScreen extends StatefulWidget {
  const AddressBookScreen({
    required this.apiClient,
    required this.locale,
    super.key,
  });

  final ApiClient apiClient;
  final Locale locale;

  @override
  State<AddressBookScreen> createState() => _AddressBookScreenState();
}

class _AddressBookScreenState extends State<AddressBookScreen> {
  List<Map<String, dynamic>> _addresses = [];
  bool _loading = true;
  bool _saving = false;
  bool _gettingLocation = false;
  String? _error;

  bool get _bn => widget.locale.languageCode == 'bn';
  String tr(String en, String bn) => _bn ? bn : en;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.apiClient.get('/api/customer/addresses');
      final raw = result['addresses'];
      if (!mounted) {
        return;
      }
      setState(() {
        _addresses = raw is List
            ? raw
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : [];
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = tr('Could not load addresses.', 'ঠিকানাগুলো লোড করা যায়নি।');
        _loading = false;
      });
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _useCurrentLocation({
    required TextEditingController address,
    required TextEditingController district,
    required TextEditingController country,
    required void Function(double latitude, double longitude) onCoordinates,
    required void Function(void Function()) updateDialog,
  }) async {
    if (_gettingLocation) {
      return;
    }
    updateDialog(() => _gettingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception(
          tr(
            'Turn on Location Services and try again.',
            'লোকেশন সার্ভিস চালু করে আবার চেষ্টা করুন।',
          ),
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception(
          tr(
            'Location permission was denied. Allow location access in your phone settings.',
            'লোকেশন অনুমতি দেওয়া হয়নি। ফোনের Settings থেকে অনুমতি দিন।',
          ),
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          tr(
            'Location permission is blocked. Enable it in your phone settings.',
            'লোকেশন অনুমতি ব্লক করা আছে। ফোনের Settings থেকে চালু করুন।',
          ),
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
      onCoordinates(position.latitude, position.longitude);
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isEmpty) {
        throw Exception(
          tr(
            'Could not find a street address for this location.',
            'এই লোকেশনের ঠিকানা পাওয়া যায়নি।',
          ),
        );
      }
      final place = placemarks.first;
      final addressParts = <String?>[
        place.street,
        place.subLocality,
        place.locality
      ]
          .where((part) => part != null && part.trim().isNotEmpty)
          .map((part) => part!.trim())
          .toSet()
          .toList();
      final districtValue =
          (place.subAdministrativeArea?.trim().isNotEmpty == true
                  ? place.subAdministrativeArea
                  : place.administrativeArea) ??
              '';
      if (addressParts.isEmpty && districtValue.trim().isEmpty) {
        throw Exception(
          tr(
            'The location was found, but its address details are unavailable.',
            'লোকেশন পাওয়া গেছে, কিন্তু ঠিকানার তথ্য পাওয়া যায়নি।',
          ),
        );
      }
      updateDialog(() {
        if (addressParts.isNotEmpty) {
          address.text = addressParts.join(', ');
        }
        if (districtValue.trim().isNotEmpty) {
          district.text = districtValue.trim();
        }
        if ((place.country ?? '').trim().isNotEmpty) {
          country.text = place.country!.trim();
        }
      });
      if (mounted) {
        _message(
          tr(
            'Current location added. Review and complete the address before saving.',
            'বর্তমান লোকেশন যোগ হয়েছে। সংরক্ষণের আগে ঠিকানা দেখে প্রয়োজনীয় তথ্য পূরণ করুন।',
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Exception: ', '');
        _message(message);
      }
    } finally {
      updateDialog(() => _gettingLocation = false);
    }
  }

  Future<void> _editAddress([Map<String, dynamic>? existing]) async {
    if (_addresses.length >= 20 && existing == null) {
      _message(
        tr(
          'You can save up to 20 addresses.',
          'সর্বোচ্চ ২০টি ঠিকানা সংরক্ষণ করা যাবে।',
        ),
      );
      return;
    }
    final label = TextEditingController(
      text: existing?['label']?.toString() ?? 'Home',
    );
    final recipient = TextEditingController(
      text: existing?['recipient']?.toString() ?? '',
    );
    final phone = TextEditingController(
      text: existing?['phone']?.toString() ?? '',
    );
    final address = TextEditingController(
      text: existing?['address']?.toString() ?? '',
    );
    final district = TextEditingController(
      text: existing?['district']?.toString() ?? '',
    );
    final postal = TextEditingController(
      text: existing?['postalCode']?.toString() ?? '',
    );
    final country = TextEditingController(
      text: existing?['country']?.toString() ?? 'Bangladesh',
    );
    double? latitude = (existing?['latitude'] as num?)?.toDouble();
    double? longitude = (existing?['longitude'] as num?)?.toDouble();
    final formKey = GlobalKey<FormState>();
    bool makeDefault = existing?['isDefault'] == true || _addresses.isEmpty;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => PopScope(
          canPop: !_gettingLocation,
          child: AlertDialog(
            title: Text(
              existing == null
                  ? tr('Add address', 'ঠিকানা যোগ করুন')
                  : tr('Edit address', 'ঠিকানা সম্পাদনা'),
            ),
            content: SizedBox(
              width: 440,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _gettingLocation
                              ? null
                              : () => _useCurrentLocation(
                                    address: address,
                                    district: district,
                                    country: country,
                                    onCoordinates: (lat, lon) =>
                                        setDialogState(() {
                                      latitude = lat;
                                      longitude = lon;
                                    }),
                                    updateDialog: (callback) {
                                      if (context.mounted) {
                                        setDialogState(callback);
                                      }
                                    },
                                  ),
                          icon: _gettingLocation
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.my_location),
                          label: Text(
                            _gettingLocation
                                ? tr(
                                    'Finding your location…',
                                    'লোকেশন খোঁজা হচ্ছে…',
                                  )
                                : tr(
                                    'Use current location',
                                    'বর্তমান লোকেশন ব্যবহার করুন',
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _field(
                        label,
                        tr(
                          'Address label (Home / Work)',
                          'ঠিকানার নাম (বাসা / অফিস)',
                        ),
                      ),
                      _field(recipient, tr('Recipient name', 'প্রাপকের নাম')),
                      _field(
                        phone,
                        tr('Phone number', 'ফোন নম্বর'),
                        keyboard: TextInputType.phone,
                      ),
                      _field(
                        address,
                        tr('Full address', 'সম্পূর্ণ ঠিকানা'),
                        maxLines: 2,
                      ),
                      _field(district, tr('District', 'জেলা')),
                      _field(
                        postal,
                        tr('Postal code (optional)', 'পোস্টাল কোড (ঐচ্ছিক)'),
                        required: false,
                      ),
                      _field(country, tr('Country', 'দেশ')),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: makeDefault,
                        onChanged: (value) =>
                            setDialogState(() => makeDefault = value ?? false),
                        title: Text(
                          tr(
                            'Set as default address',
                            'ডিফল্ট ঠিকানা হিসেবে রাখুন',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: _gettingLocation
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: Text(tr('Cancel', 'বাতিল')),
              ),
              FilledButton(
                onPressed: _gettingLocation
                    ? null
                    : () {
                        if (formKey.currentState!.validate()) {
                          Navigator.pop(dialogContext, true);
                        }
                      },
                child: Text(tr('Save', 'সংরক্ষণ')),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) {
      setState(() => _saving = true);
      final data = <String, dynamic>{
        'label': label.text.trim(),
        'recipient': recipient.text.trim(),
        'phone': phone.text.trim(),
        'address': address.text.trim(),
        'district': district.text.trim(),
        'postalCode': postal.text.trim().isEmpty ? null : postal.text.trim(),
        'country': country.text.trim(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'isDefault': makeDefault,
      };
      try {
        if (existing == null) {
          await widget.apiClient.post('/api/customer/addresses', body: data);
        } else {
          await widget.apiClient.patch(
            '/api/customer/addresses',
            body: {'id': existing['id'], 'address': data},
          );
        }
        await _load();
        if (mounted) {
          _message(tr('Address saved.', 'ঠিকানা সংরক্ষণ হয়েছে।'));
        }
      } on ApiException catch (e) {
        if (mounted) {
          _message(e.message);
        }
      } catch (_) {
        if (mounted) {
          _message(
            tr('Could not save this address.', 'ঠিকানা সংরক্ষণ করা যায়নি।'),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _saving = false);
        }
      }
    }

    label.dispose();
    recipient.dispose();
    phone.dispose();
    address.dispose();
    district.dispose();
    postal.dispose();
    country.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = true,
    int maxLines = 1,
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                ? tr('Required', 'আবশ্যক')
                : null
            : null,
      ),
    );
  }

  Future<void> _setDefault(Map<String, dynamic> item) async {
    setState(() => _saving = true);
    try {
      await widget.apiClient.patch(
        '/api/customer/addresses',
        body: {'id': item['id'], 'action': 'default'},
      );
      await _load();
      if (mounted) {
        _message(
          tr('Default address updated.', 'ডিফল্ট ঠিকানা পরিবর্তন হয়েছে।'),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        _message(e.message);
      }
    } catch (_) {
      if (mounted) {
        _message(
          tr(
            'Could not update the default address.',
            'ডিফল্ট ঠিকানা পরিবর্তন করা যায়নি।',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Delete address?', 'ঠিকানা মুছে ফেলবেন?')),
        content: Text(
          tr(
            'This address will be removed from your address book.',
            'ঠিকানাটি আপনার Address Book থেকে মুছে যাবে।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.sale),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Delete', 'মুছুন')),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.apiClient.patch(
        '/api/customer/addresses',
        body: {'id': item['id'], 'action': 'delete'},
      );
      await _load();
      if (mounted) {
        _message(tr('Address deleted.', 'ঠিকানা মুছে ফেলা হয়েছে।'));
      }
    } on ApiException catch (e) {
      if (mounted) {
        _message(e.message);
      }
    } catch (_) {
      if (mounted) {
        _message(
          tr('Could not delete this address.', 'ঠিকানা মুছতে সমস্যা হয়েছে।'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _addressCard(Map<String, dynamic> item) {
    final isDefault = item['isDefault'] == true;
    final parts =
        [item['address'], item['district'], item['postalCode'], item['country']]
            .where(
              (value) => value != null && value.toString().trim().isNotEmpty,
            )
            .join(', ');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item['label']?.toString() ?? tr('Address', 'ঠিকানা'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                if (isDefault)
                  Chip(
                    avatar: const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: AppTheme.success,
                    ),
                    label: Text(tr('Default', 'ডিফল্ট')),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              item['recipient']?.toString() ?? '',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            Text(item['phone']?.toString() ?? ''),
            const SizedBox(height: 5),
            Text(parts),
            const Divider(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                TextButton.icon(
                  onPressed: _saving ? null : () => _editAddress(item),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(tr('Edit', 'এডিট')),
                ),
                if (!isDefault)
                  TextButton.icon(
                    onPressed: _saving ? null : () => _setDefault(item),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(tr('Make default', 'ডিফল্ট করুন')),
                  ),
                TextButton.icon(
                  onPressed: _saving ? null : () => _delete(item),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppTheme.sale,
                  ),
                  label: Text(
                    tr('Delete', 'মুছুন'),
                    style: const TextStyle(color: AppTheme.sale),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Address Book', 'ঠিকানা বই'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : () => _editAddress(),
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(tr('Add address', 'ঠিকানা যোগ করুন')),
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
              : _addresses.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 54,
                              color: AppTheme.navySoft,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              tr(
                                'No saved addresses yet.',
                                'এখনো কোনো ঠিকানা যোগ করা হয়নি।',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tr(
                                'Add an address for faster checkout.',
                                'দ্রুত Checkout-এর জন্য ঠিকানা যোগ করুন।',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
                        children: [
                          Text(
                            tr(
                              'Your saved delivery addresses',
                              'আপনার সংরক্ষিত ডেলিভারি ঠিকানা',
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._addresses.map(_addressCard),
                        ],
                      ),
                    ),
    );
  }
}
