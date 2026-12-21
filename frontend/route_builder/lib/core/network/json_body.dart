import 'dart:convert';

/// Bodies arrive as text (`get<String>`/`post<String>` make Dio skip JSON
/// decoding) so malformed JSON is caught here as a [FormatException].
Object? decodeJsonBody(Object? data) {
  if (data is String) {
    if (data.trim().isEmpty) {
      throw const FormatException('empty response body');
    }
    return jsonDecode(data);
  }
  return data;
}
