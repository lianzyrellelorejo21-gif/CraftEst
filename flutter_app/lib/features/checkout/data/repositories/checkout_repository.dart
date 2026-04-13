import '../datasources/remote_checkout_datasource.dart';

class CheckoutRepository {
  final RemoteCheckoutDatasource datasource;

  const CheckoutRepository(this.datasource);

  Future<Map<String, dynamic>> validateCheckout(Map<String, dynamic> payload) {
    return datasource.validateCheckout(payload);
  }

  Future<Map<String, dynamic>> confirmCheckout(Map<String, dynamic> payload) {
    return datasource.confirmCheckout(payload);
  }
}
