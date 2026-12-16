import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredCartLine {
  const StoredCartLine({
    required this.productId,
    required this.quantity,
    this.variantId,
  });

  final String productId;
  final int quantity;
  final String? variantId;

  String get key => '$productId::${variantId ?? ''}';

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'quantity': quantity,
        if (variantId != null) 'variantId': variantId,
      };
}

class CartRepository {
  CartRepository({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const storageKey = 'xevrona_cart_v1';
  final FlutterSecureStorage _storage;

  Future<List<StoredCartLine>> load() async {
    final raw = await _storage.read(key: storageKey);
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final lines = <StoredCartLine>[];
      for (final value in decoded.whereType<Map>()) {
        final productId = value['productId']?.toString().trim() ?? '';
        final quantity = value['quantity'];
        final variantId = value['variantId']?.toString();
        if (productId.isEmpty || quantity is! num) continue;
        final normalizedQuantity = quantity.toInt();
        if (normalizedQuantity < 1 || normalizedQuantity > 100) continue;
        lines.add(
          StoredCartLine(
            productId: productId,
            quantity: normalizedQuantity,
            variantId:
                variantId == null || variantId.isEmpty ? null : variantId,
          ),
        );
      }
      return lines;
    } on FormatException {
      await clear();
      return const [];
    }
  }

  Future<void> save(Iterable<StoredCartLine> lines) {
    final payload = jsonEncode(lines.map((line) => line.toJson()).toList());
    return _storage.write(key: storageKey, value: payload);
  }

  Future<void> clear() => _storage.delete(key: storageKey);
}
