import 'package:dio/dio.dart';

import '../../core/error/failure_mapper.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/stops_failure.dart';
import '../../domain/entities/stops_page.dart';
import '../../domain/repositories/stops_repository.dart';
import '../datasources/stops_remote_data_source.dart';
import '../mappers/stop_mapper.dart';

/// Implements the domain contract over the real (quirky) service.
class StopsRepositoryImpl implements StopsRepository {
  StopsRepositoryImpl(this._remote);

  final StopsRemoteDataSource _remote;

  @override
  Future<Result<StopsPage, StopsFailure>> fetchStops({
    required int page,
    required int pageSize,
    String? query,
    CancelSignal? cancel,
  }) async {
    final token = CancelToken();
    cancel?.onCancel(() {
      if (!token.isCancelled) token.cancel();
    });
    try {
      final dto = await _remote.fetch(
        page: page,
        pageSize: pageSize,
        query: query,
        cancelToken: token,
      );
      return Ok(StopMapper.pageToDomain(dto, page: page, pageSize: pageSize));
    } on DioException catch (e) {
      final body = e.response?.data;
      if (e.type == DioExceptionType.badResponse && body is String) {
        // Error bodies arrive as text; decode defensively for request_id/fields.
        Object? decoded;
        try {
          decoded = StopsRemoteDataSource.decodeBody(body);
        } on FormatException {
          decoded = null;
        }
        return Err(
          FailureMapper.fromStatus(
            e.response?.statusCode,
            decoded,
            retryAfter: e.response?.headers.value('retry-after'),
          ),
        );
      }
      return Err(FailureMapper.fromDio(e));
    } on FormatException catch (e) {
      return Err(FailureMapper.fromFormat(e));
    }
  }
}
