import '../repositories/checkout_repository.dart';

class ConfirmOrderUsecase {
  final CheckoutRepository repository;

  const ConfirmOrderUsecase(this.repository);

  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) {
    return repository.confirmOrder(payload);
  }
}
