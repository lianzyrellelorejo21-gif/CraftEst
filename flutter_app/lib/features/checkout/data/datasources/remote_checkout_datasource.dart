abstract class RemoteCheckoutDatasource {
  Future<Map<String, dynamic>> validateCheckout(Map<String, dynamic> payload);
  Future<Map<String, dynamic>> confirmCheckout(Map<String, dynamic> payload);
}
