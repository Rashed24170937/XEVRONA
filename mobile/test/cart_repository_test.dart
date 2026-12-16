import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xevrona_mobile/features/cart/data/cart_repository.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockSecureStorage storage;
  late CartRepository repository;

  setUp(() {
    storage = MockSecureStorage();
    repository = CartRepository(storage: storage);
  });

  test('restores valid product and variant quantities', () async {
    when(() => storage.read(key: CartRepository.storageKey)).thenAnswer(
      (_) async =>
          '[{"productId":"p1","quantity":2},{"productId":"p2","variantId":"v2","quantity":3}]',
    );

    final lines = await repository.load();

    expect(lines, hasLength(2));
    expect(lines[0].key, 'p1::');
    expect(lines[0].quantity, 2);
    expect(lines[1].key, 'p2::v2');
    expect(lines[1].quantity, 3);
  });

  test('ignores invalid and out-of-range cart entries', () async {
    when(() => storage.read(key: CartRepository.storageKey)).thenAnswer(
      (_) async =>
          '[{"productId":"p1","quantity":101},{"productId":"","quantity":2},{"productId":"p3","quantity":1}]',
    );

    final lines = await repository.load();

    expect(lines.map((line) => line.productId), ['p3']);
  });

  test('clears malformed saved cart data safely', () async {
    when(() => storage.read(key: CartRepository.storageKey))
        .thenAnswer((_) async => '{invalid');
    when(() => storage.delete(key: CartRepository.storageKey))
        .thenAnswer((_) async {});

    expect(await repository.load(), isEmpty);
    verify(() => storage.delete(key: CartRepository.storageKey)).called(1);
  });

  test('writes the current cart snapshot', () async {
    when(
      () => storage.write(
        key: CartRepository.storageKey,
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await repository.save([
      const StoredCartLine(productId: 'p1', quantity: 2),
      const StoredCartLine(productId: 'p2', variantId: 'v2', quantity: 1),
    ]);

    verify(
      () => storage.write(
        key: CartRepository.storageKey,
        value:
            '[{"productId":"p1","quantity":2},{"productId":"p2","quantity":1,"variantId":"v2"}]',
      ),
    ).called(1);
  });
}
