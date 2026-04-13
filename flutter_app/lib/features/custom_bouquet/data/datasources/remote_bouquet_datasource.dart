import 'package:dio/dio.dart';

class RemoteBouquetDatasource {
  final Dio dio;

  const RemoteBouquetDatasource(this.dio);

  Future<List<Map<String, dynamic>>> getAvailableFlowers() async {
    final res = await dio.get<Map<String, dynamic>>('/flowers');
    final data = res.data?['data'] as List? ?? const [];
    return data.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> calculatePrice(
    Map<String, dynamic> payload,
  ) async {
    final res = await dio.post<Map<String, dynamic>>(
      '/custom-bouquets/price-calc',
      data: payload,
    );
    return res.data ?? <String, dynamic>{};
  }
}
