import 'dart:typed_data';

import '../../core/utils/result.dart';
import '../entities/stops_failure.dart';
import '../repositories/photo_image_repository.dart';

class LoadPhotoImage {
  const LoadPhotoImage(this._repository);

  final PhotoImageRepository _repository;

  Future<Result<Uint8List, StopsFailure>> call(Uri imageUrl) =>
      _repository.loadBytes(imageUrl);
}
