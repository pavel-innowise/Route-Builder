import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/error/failure_mapper.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/stops_failure.dart';
import '../../domain/repositories/photo_image_repository.dart';
import '../datasources/photo_image_remote_data_source.dart';

class PhotoImageRepositoryImpl implements PhotoImageRepository {
  PhotoImageRepositoryImpl(this._remote);

  final PhotoImageRemoteDataSource _remote;

  @override
  Future<Result<Uint8List, StopsFailure>> loadBytes(Uri imageUrl) async {
    try {
      return Ok(await _remote.fetch(imageUrl));
    } on DioException catch (e) {
      return Err(FailureMapper.fromDio(e));
    } on FormatException catch (e) {
      return Err(FailureMapper.fromFormat(e));
    }
  }
}
