import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xevrona_mobile/features/wishlist/data/wishlist_repository.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockSecureStorage storage;
  late WishlistRepository repository;

  setUp(() {
    storage = MockSecureStorage();
    repository = WishlistRepository(storage: storage);
  });

  test('loads unique valid wishlist products', () async {
    final savedProducts = [
      {'id': 'p1', 'name': 'Bag', 'price': 120},
      {'id': 'p1', 'name': 'Duplicate'},
      {'id': 'p2', 'name': 'Shoes'},
    ];
    when(
      () => storage.read(key: WishlistRepository.storageKey),
    ).thenAnswer((_) async => jsonEncode(savedProducts));

    final products = await repository.load();

    expect(products.map((product) => product['id']), ['p1', 'p2']);
  });

  test('ignores invalid entries and caps the wishlist', () async {
    final entries = List.generate(
      105,
      (index) => {'id': 'p$index', 'name': 'Product $index'},
    );
    entries.insert(0, {'id': '', 'name': 'Invalid'});
    when(
      () => storage.read(key: WishlistRepository.storageKey),
    ).thenAnswer((_) async => jsonEncode(entries));

    final products = await repository.load();

    expect(products, hasLength(WishlistRepository.maxItems));
    expect(products.first['id'], 'p0');
  });

  test('clears malformed saved data safely', () async {
    when(
      () => storage.read(key: WishlistRepository.storageKey),
    ).thenAnswer((_) async => '{invalid');
    when(
      () => storage.delete(key: WishlistRepository.storageKey),
    ).thenAnswer((_) async {});

    expect(await repository.load(), isEmpty);
    verify(
      () => storage.delete(key: WishlistRepository.storageKey),
    ).called(1);
  });

  test('persists a unique product snapshot', () async {
    when(
      () => storage.write(
        key: WishlistRepository.storageKey,
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    final expectedProducts = [
      {'id': 'p1', 'name': 'Bag'},
      {'id': 'p2', 'name': 'Shoes'},
    ];
    await repository.save([
      {'id': 'p1', 'name': 'Bag'},
      {'id': 'p1', 'name': 'Duplicate'},
      {'id': 'p2', 'name': 'Shoes'},
    ]);

    verify(
      () => storage.write(
        key: WishlistRepository.storageKey,
        value: jsonEncode(expectedProducts),
      ),
    ).called(1);
  });
}
