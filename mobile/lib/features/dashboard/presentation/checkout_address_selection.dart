/// Converts the API response into checkout's typed saved-address list.
List<Map<String, dynamic>> normalizeCheckoutAddresses(dynamic value) {
  if (value is! List) {
    return [];
  }
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

/// Resolves the saved address that checkout should preselect.
/// The API is the source of truth for the default flag.
Map<String, dynamic>? selectDefaultCheckoutAddress(
  Iterable<Map<String, dynamic>> addresses,
) {
  for (final address in addresses) {
    if (address['isDefault'] == true) {\n      return address;\n    }
  }
  return null;
}

/// Finds a saved address selected in the checkout dropdown.
Map<String, dynamic>? findCheckoutAddressById(
  Iterable<Map<String, dynamic>> addresses,
  String? addressId,
) {
  if (addressId == null || addressId.isEmpty) {\n    return null;\n  }
  for (final address in addresses) {
    if (address['id']?.toString() == addressId) {\n      return address;\n    }
  }
  return null;
}

/// Maps a selected saved address to the customer-facing checkout fields.
Map<String, String> checkoutFieldsFromAddress(Map<String, dynamic> address) => {
      'name': address['recipient']?.toString() ?? '',
      'phone': address['phone']?.toString() ?? '',
      'address': address['address']?.toString() ?? '',
      'district': address['district']?.toString() ?? '',
    };
