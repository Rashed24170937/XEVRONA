import 'package:flutter_test/flutter_test.dart';
import 'package:xevrona_mobile/features/dashboard/presentation/checkout_address_selection.dart';

void main() {
  group('checkout saved address selection', () {
    test(
      'normalizes API address arrays and safely handles invalid responses',
      () {
        final addresses = normalizeCheckoutAddresses([
          {'id': 'home', 'isDefault': true},
          'invalid entry',
          {'id': 7, 'isDefault': false},
        ]);

        expect(addresses, [
          {'id': 'home', 'isDefault': true},
          {'id': 7, 'isDefault': false},
        ]);
        expect(normalizeCheckoutAddresses(null), isEmpty);
        expect(normalizeCheckoutAddresses({'addresses': []}), isEmpty);
      },
    );
    test('selects the address marked as default, not the first address', () {
      final addresses = [
        {'id': 'home', 'label': 'Home', 'isDefault': false},
        {'id': 'work', 'label': 'Work', 'isDefault': true},
      ];

      expect(selectDefaultCheckoutAddress(addresses)?['id'], 'work');
    });

    test('returns null when no saved address is marked default', () {
      final addresses = [
        {'id': 'home', 'isDefault': false},
        {'id': 'work', 'isDefault': false},
      ];

      expect(selectDefaultCheckoutAddress(addresses), isNull);
    });

    test('finds the address selected from the checkout dropdown', () {
      final addresses = [
        {'id': 'home', 'label': 'Home'},
        {'id': 'work', 'label': 'Work'},
      ];

      expect(findCheckoutAddressById(addresses, 'work')?['label'], 'Work');
    });

    test('returns null for a missing or empty selected address id', () {
      final addresses = [
        {'id': 'home'},
      ];

      expect(findCheckoutAddressById(addresses, 'missing'), isNull);
      expect(findCheckoutAddressById(addresses, null), isNull);
      expect(findCheckoutAddressById(addresses, ''), isNull);
    });

    test('maps the selected default address into checkout fields', () {
      final fields = checkoutFieldsFromAddress({
        'recipient': 'Amina Rahman',
        'phone': '+8801700000000',
        'address': 'House 12, Road 4',
        'district': 'Dhaka',
        'isDefault': true,
      });

      expect(fields, {
        'name': 'Amina Rahman',
        'phone': '+8801700000000',
        'address': 'House 12, Road 4',
        'district': 'Dhaka',
      });
    });

    test('uses empty values for optional/missing address fields', () {
      expect(checkoutFieldsFromAddress({'isDefault': true}), {
        'name': '',
        'phone': '',
        'address': '',
        'district': '',
      });
    });
  });
}
