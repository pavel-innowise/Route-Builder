import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/network/api_config.dart';
import '../../core/network/json_body.dart';
import '../models/notify_dto.dart';
import '../models/route_dto.dart';

/// `POST /v1/routes` and `POST /v1/routes/{id}/notify`
/// (contracts/instructions-api.md). Throws [DioException] for transport and
/// HTTP errors, [FormatException] for malformed bodies.
class RoutesRemoteDataSource {
  RoutesRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CreatedRouteDto> createRoute(CreateRouteRequestDto request) async {
    final response = await _dio.post<String>(
      ApiConfig.routesPath,
      data: jsonEncode(request.toJson()),
      options: Options(contentType: Headers.jsonContentType),
    );
    return CreatedRouteDto.fromJson(decodeJsonBody(response.data));
  }

  Future<NotifyResponseDto> notify({
    required String routeId,
    required String stopId,
    required String idempotencyKey,
  }) async {
    final response = await _dio.post<String>(
      ApiConfig.notifyPath(routeId),
      data: jsonEncode(<String, Object?>{'stop_id': stopId}),
      options: Options(
        contentType: Headers.jsonContentType,
        headers: <String, Object>{'Idempotency-Key': idempotencyKey},
      ),
    );
    Object? body;
    try {
      body = decodeJsonBody(response.data);
    } on FormatException {
      body = null; // unknown outcome, not a transport error
    }
    return NotifyResponseDto.fromJson(body);
  }
}
