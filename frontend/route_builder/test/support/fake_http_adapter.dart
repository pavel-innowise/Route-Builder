import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A scripted response for [FakeHttpAdapter].
class FakeReply {
  FakeReply(
    this.status, [
    this.body,
    this.headers = const <String, List<String>>{},
  ]);
  FakeReply.json(
    this.status,
    Object? json, [
    this.headers = const <String, List<String>>{},
  ]) : body = jsonEncode(json);
  FakeReply.error(this.errorType)
    : status = 0,
      body = null,
      headers = const <String, List<String>>{};

  /// Raw bytes with the given content type (photo images).
  FakeReply.bytes(this.status, List<int> data, String contentType)
    : body = null,
      bytes = Uint8List.fromList(data),
      headers = <String, List<String>>{
        Headers.contentTypeHeader: <String>[contentType],
      };

  final int status;
  final String? body;
  Uint8List? bytes;
  final Map<String, List<String>> headers;
  DioExceptionType? errorType;
}

/// Dio adapter that records requests and replays scripted replies in order.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter([List<FakeReply>? replies])
    : replies = replies ?? <FakeReply>[];

  final List<FakeReply> replies;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (replies.isEmpty) {
      throw StateError('no scripted reply for ${options.uri}');
    }
    final reply = replies.removeAt(0);
    if (reply.errorType != null) {
      throw DioException(requestOptions: options, type: reply.errorType!);
    }
    final bytes = reply.bytes;
    if (bytes != null) {
      return ResponseBody.fromBytes(
        bytes,
        reply.status,
        headers: reply.headers,
      );
    }
    return ResponseBody.fromString(
      reply.body ?? '',
      reply.status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json; charset=utf-8'],
        ...reply.headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> stopJson(
  String id,
  String name, {
  Object? packagesMax = 5,
  String? address = '1 Test St, Northbridge',
  String? phone = '020 7946 0000',
}) => <String, Object?>{
  'id': id,
  'name': name,
  'address': address,
  'phone': phone,
  'zone': 'center',
  'packages_max': packagesMax,
};

Map<String, Object?> pageJson(
  List<Object?>? items, {
  int page = 1,
  int pageSize = 50,
  int? total,
  bool hasMore = true,
}) => <String, Object?>{
  'items': items,
  'page': page,
  'page_size': pageSize,
  'total': total ?? ((items?.length ?? 0) + 1),
  'total_pages': 0,
  'has_more': hasMore,
};
