abstract class LocalBouquetDatasource {
  Future<void> saveDraft(String jsonPayload);
  Future<String?> loadDraft();
  Future<void> clearDraft();
}
