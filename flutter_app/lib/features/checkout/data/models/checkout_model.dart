class CheckoutModel {
  final String deliveryAddressId;
  final String paymentMethod;

  const CheckoutModel({
    required this.deliveryAddressId,
    this.paymentMethod = 'cod',
  });
}
