import 'dart:typed_data';

import '../../core/utils/result.dart';
import '../entities/stops_failure.dart';

/// Photo image bytes, downloaded through the shared HTTP client (research R8,
/// Constitution VI).
abstract interface class PhotoImageRepository {
  Future<Result<Uint8List, StopsFailure>> loadBytes(Uri imageUrl);
}
