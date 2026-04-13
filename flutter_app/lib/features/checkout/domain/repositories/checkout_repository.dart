abstract class CheckoutRepository {
  Future<Map<String, dynamic>> validateCheckout(Map<String, dynamic> payload);
  Future<Map<String, dynamic>> processCodPayment(Map<String, dynamic> payload);
  Future<Map<String, dynamic>> confirmOrder(Map<String, dynamic> payload);
}
