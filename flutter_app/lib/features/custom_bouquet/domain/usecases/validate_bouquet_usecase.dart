class ValidateBouquetUsecase {
  bool call({required int totalStems}) => totalStems >= 3 && totalStems <= 100;
}
