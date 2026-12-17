import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class WishlistRepository {
  WishlistRepository({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const storageKey = 'xevrona_wishlist_v1';
  static const maxItems = 100;
  final FlutterSecureStorage _storage;

  Future<List<Map<String, dynamic>>> load() async {
    final raw = await _storage.read(key: storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final seen = <String>{};
      final products = <Map<String, dynamic>>[];
      for (final value in decoded.whereType<Map>()) {
        final product = Map<String, dynamic>.from(value);
        final id = product['id']?.toString().trim() ?? '';
        final name = product['name']?.toString().trim() ?? '';
        if (id.isEmpty || name.isEmpty || !seen.add(id)) continue;
        products.add(product);
        if (products.length >= maxItems) break;
      }
      return products;
    } on FormatException {
      await clear();
      return const [];
    }
  }

  Future<void> save(Iterable<Map<String, dynamic>> products) async {
    final seen = <String>{};
    final snapshot = <Map<String, dynamic>>[];
    for (final product in products) {
      final id = product['id']?.toString().trim() ?? '';
      final name = product['name']?.toString().trim() ?? '';
      if (id.isEmpty || name.isEmpty || !seen.add(id)) continue;
      snapshot.add(Map<String, dynamic>.from(product));
      if (snapshot.length >= maxItems) break;
    }
    await _storage.write(key: storageKey, value: jsonEncode(snapshot));
  }

  Future<void> clear() => _storage.delete(key: storageKey);
}
