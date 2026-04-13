class DeliveryAddressModel {
  DeliveryAddressModel({
    required this.id,
    required this.streetAddress,
    required this.city,
    this.label,
    this.state,
    this.postalCode,
    this.country,
    this.isDefault = false,
  });

  factory DeliveryAddressModel.fromJson(Map<String, dynamic> json) {
    return DeliveryAddressModel(
      id: json['id'] as String,
      streetAddress: json['street_address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      label: json['label'] as String?,
      state: json['state'] as String?,
      postalCode: json['postal_code'] as String?,
      country: json['country'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
    );
  }

  final String id;
  final String streetAddress;
  final String city;
  final String? label;
  final String? state;
  final String? postalCode;
  final String? country;
  final bool isDefault;

  String get oneLine => '$streetAddress, $city';
}
