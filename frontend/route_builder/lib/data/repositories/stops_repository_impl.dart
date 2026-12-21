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
      return Err(FailureMapper.fromDioWithBody(e));
    } on FormatException catch (e) {
      return Err(FailureMapper.fromFormat(e));
    }
  }
}
