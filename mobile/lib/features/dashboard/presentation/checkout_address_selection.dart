/// Resolves the saved address that checkout should preselect.
/// The API is the source of truth for the default flag.
Map<String, dynamic>? selectDefaultCheckoutAddress(
  Iterable<Map<String, dynamic>> addresses,
) {
  for (final address in addresses) {
    if (address['isDefault'] == true) return address;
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
