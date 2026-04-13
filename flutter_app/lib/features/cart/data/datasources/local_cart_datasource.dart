abstract class LocalCartDatasource {
  Future<void> cacheCart(String rawJson);
  Future<String?> getCachedCart();
  Future<void> clearCachedCart();
}
