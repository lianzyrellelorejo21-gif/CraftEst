import '../repositories/checkout_repository.dart';

class ProcessCodPaymentUsecase {
  final CheckoutRepository repository;

  const ProcessCodPaymentUsecase(this.repository);

  Future<Map<String, dynamic>> call(Map<String, dynamic> payload) {
    return repository.processCodPayment(payload);
  }
}
