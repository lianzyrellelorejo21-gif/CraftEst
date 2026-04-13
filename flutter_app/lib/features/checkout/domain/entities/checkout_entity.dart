class CheckoutEntity {
  final String deliveryAddressId;
  final String paymentMethod;

  const CheckoutEntity({
    required this.deliveryAddressId,
    this.paymentMethod = 'cod',
  });
}
