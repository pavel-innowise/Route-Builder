import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/network/api_config.dart';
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

  /// Bodies arrive as text (`get<String>` makes Dio skip JSON decoding) so malformed JSON is caught
  /// here and reported as a [FormatException].
  static Object? decodeBody(Object? data) {
    if (data is String) {
      if (data.trim().isEmpty) {
        throw const FormatException('empty response body');
      }
      return jsonDecode(data);
    }
    return data;
  }
}
