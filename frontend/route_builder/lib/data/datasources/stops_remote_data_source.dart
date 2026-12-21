import 'package:dio/dio.dart';

import '../../core/network/api_config.dart';
import '../../core/network/json_body.dart';
import '../models/stops_page_dto.dart';

/// `GET /v1/stops` (contracts/stops-api.md).
class StopsRemoteDataSource {
  StopsRemoteDataSource(this._dio);

  final Dio _dio;

  /// Throws [DioException] for transport/HTTP errors and [FormatException] for
  /// malformed bodies. [query] is sent unchanged, only when not empty.
  Future<StopsPageDto> fetch({
    required int page,
    required int pageSize,
    String? query,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<String>(
      ApiConfig.stopsPath,
      queryParameters: <String, Object>{
        'page': page,
        'page_size': pageSize,
        if (query != null && query.isNotEmpty) 'q': query,
      },
      cancelToken: cancelToken,
    );
    return StopsPageDto.fromJson(decodeBody(response.data));
  }

  /// See [decodeJsonBody].
  static Object? decodeBody(Object? data) => decodeJsonBody(data);
}
