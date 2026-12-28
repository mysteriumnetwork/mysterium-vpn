import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers every request with [respond], counting them.
class StubHttpAdapter implements HttpClientAdapter {
  StubHttpAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options) respond;
  int requests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests++;
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(String body, int status) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);
