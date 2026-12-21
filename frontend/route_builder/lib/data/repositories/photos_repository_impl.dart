import 'package:dio/dio.dart';

import '../../core/error/failure_mapper.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/delivery_photo.dart';
import '../../domain/entities/stops_failure.dart';
import '../../domain/repositories/photos_repository.dart';
import '../../domain/repositories/stops_repository.dart';
import '../datasources/photos_remote_data_source.dart';
import '../mappers/photo_mapper.dart';

class PhotosRepositoryImpl implements PhotosRepository {
  PhotosRepositoryImpl(this._remote);

  final PhotosRemoteDataSource _remote;

  @override
  Future<Result<List<DeliveryPhoto>, StopsFailure>> lastDeliveryPhotos(
    String stopId, {
    CancelSignal? cancel,
  }) async {
    final token = CancelToken();
    cancel?.onCancel(() {
      if (!token.isCancelled) token.cancel();
    });
    try {
      final dto = await _remote.fetch(stopId, cancelToken: token);
      return Ok(PhotoMapper.toDomain(stopId, dto));
    } on DioException catch (e) {
      return Err(FailureMapper.fromDioWithBody(e));
    } on FormatException catch (e) {
      return Err(FailureMapper.fromFormat(e));
    }
  }
}
