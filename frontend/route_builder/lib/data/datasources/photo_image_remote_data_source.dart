import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Photo bytes through the shared Dio (contracts/instructions-api.md ›
/// Photo image bytes; research R8).
class PhotoImageRemoteDataSource {
  PhotoImageRemoteDataSource(this._dio);

  final Dio _dio;

  /// Throws [DioException] for transport/HTTP errors and [FormatException]
  /// for an empty body or a content type that is not `image/*`.
  Future<Uint8List> fetch(Uri url) async {
    final response = await _dio.getUri<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: <String, Object>{Headers.acceptHeader: 'image/*'},
      ),
    );
    final type = response.headers.value(Headers.contentTypeHeader) ?? '';
    if (!type.toLowerCase().trim().startsWith('image/')) {
      throw FormatException('photo: content type "$type" is not an image');
    }
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw const FormatException('photo: empty body');
    }
    return data is Uint8List ? data : Uint8List.fromList(data);
  }
}
