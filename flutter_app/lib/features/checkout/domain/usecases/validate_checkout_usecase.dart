import '../repositories/checkout_repository.dart';

class ValidateCheckoutUsecase {
  final CheckoutRepository repository;

  const ValidateCheckoutUsecase(this.repository);

  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) {
    return repository.validateCheckout(payload);
  }
}
