import 'package:dio/dio.dart';

import '../../core/network/api_config.dart';
import '../../core/network/json_body.dart';
import '../models/photos_dto.dart';

/// `GET /v1/stops/{id}/photos` (contracts/instructions-api.md).
class PhotosRemoteDataSource {
  PhotosRemoteDataSource(this._dio);

  final Dio _dio;

  /// Throws [DioException] for transport/HTTP errors and [FormatException]
  /// for malformed bodies.
  Future<PhotosResponseDto> fetch(
    String stopId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<String>(
      ApiConfig.stopPhotosPath(stopId),
      cancelToken: cancelToken,
    );
    return PhotosResponseDto.fromJson(decodeJsonBody(response.data));
  }
}
