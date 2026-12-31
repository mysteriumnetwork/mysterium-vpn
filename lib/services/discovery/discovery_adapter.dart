import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/interceptors/retry_request.dart';
import 'package:mysterium_vpn/services/discovery/block_signal.dart';
import 'package:mysterium_vpn/services/discovery/domain_discovery.dart';
import 'package:talker/talker.dart';

class DiscoveryAdapter implements HttpClientAdapter {
  DiscoveryAdapter(this._inner, this._discovery, {Talker? logger}) : _logger = logger;

  final HttpClientAdapter _inner;
  final DomainDiscovery _discovery;
  final Talker? _logger;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final original = options.uri;
    // Off, or not ours: the request goes out exactly as it would without discovery.
    if (!_discovery.enabled || !_discovery.supports(original)) {
      return _inner.fetch(options, requestStream, cancelFuture);
    }
    bool isCancelled() => options.cancelToken?.isCancelled ?? false;
    final tried = <String>{};
    var refreshed = false;
    var consumed = false;
    // Set once anything in this request looked like blocking, not a flaky link.
    var blocked = false;
    // The primary's transport failure, held until a health check agrees.
    String? suspect;
    var candidates = await _discovery.cachedCandidates(original);
    while (true) {
      if (isCancelled()) {
        throw DioException.requestCancelled(requestOptions: options, reason: 'Cancelled');
      }
      final candidate = candidates.removeAt(0);
      tried.add(candidate.host);
      final isFallback = candidate.host != original.host;
      if (isFallback) {
        _logger?.info(
          '[discovery] API ${options.method} fallback attempt: '
          '${original.origin} -> ${candidate.origin} '
          '(${tried.length == 1 ? 'cached selection' : 'retry'})',
        );
      }
      // Only a rewritten host needs fresh options and its Host header dropped.
      final attempt = isFallback
          ? options.copyWith(
              path: candidate.toString(),
              baseUrl: '',
              queryParameters: {},
              headers: Map<String, dynamic>.of(options.headers)
                ..removeWhere((key, _) => key.toLowerCase() == 'host'),
            )
          : options;
      Stream<Uint8List> trackedBody() async* {
        consumed = true;
        yield* requestStream!;
      }

      final body = requestStream == null ? null : trackedBody();
      ResponseBody? response;
      DioException? failure;
      var isBlock = false;
      try {
        response = await _inner.fetch(attempt, body, cancelFuture);
        if (isCancelled()) {
          await response.stream.listen(null).cancel();
          throw DioException.requestCancelled(requestOptions: options, reason: 'Cancelled');
        }
        final chunks = await _bufferResponse(response, attempt);
        final headers = Headers.fromMap(response.headers);
        final errorBody = response.statusCode >= 400 ? _decodeJson(chunks) : null;
        isBlock = blockedByResponse(response.statusCode, headers, errorBody);
        if (!isBlock && !unavailableResponse(response.statusCode, headers, errorBody)) {
          if (isFallback) {
            _logger?.info(
              '[discovery] API ${options.method} fallback response: '
              '${original.origin} -> ${candidate.origin} (HTTP ${response.statusCode})',
            );
          }
          if (isFallback && suspect != null) {
            // Never awaited: the response must not wait on a health check.
            unawaited(_discovery.confirmBlock(original, candidate, reason: suspect));
          } else if (!isFallback || blocked) {
            // A fallback is only worth remembering when a block put us there.
            await _discovery.record(original, candidate, success: true);
          }
          return response;
        }
      } on DioException catch (error) {
        if (error.type == DioExceptionType.cancel || isCancelled() || !retryableTransport(error)) {
          throw _restore(error, options);
        }
        failure = error;
        response = null;
      } on IOException catch (error, stack) {
        if (isCancelled()) {
          rethrow;
        }
        failure = DioException(requestOptions: options, error: error, stackTrace: stack);
        response = null;
      }
      if (failure != null) {
        isBlock = blockedByTransport(failure);
      }
      final reason = response != null
          ? 'HTTP ${response.statusCode}'
          : failure!.type == DioExceptionType.unknown
          ? failure.error.runtimeType.toString()
          : failure.type.name;
      _logger?.warning(
        '[discovery] API ${options.method} endpoint failed: ${candidate.origin} ($reason)',
      );
      if (isBlock) {
        blocked = true;
        final label = response != null
            ? responseLabel(response.statusCode)
            : transportLabel(failure!);
        // A censor's response is proof; one transport error on the primary is not.
        if (failure != null && !isFallback) {
          suspect = label;
        } else {
          await _discovery.record(original, candidate, success: false, reason: label);
        }
      }
      // A transport block fails before anything is sent, so it is safe to replay.
      final beforeSend = failure != null && isBlock;
      // A retry stays on one domain: the first attempt already walked the others.
      final firstAttempt = options.attempt == 0;
      // Preserve no-retry and consumed-body semantics for requests with side effects.
      final canReplay =
          firstAttempt &&
          !isCancelled() &&
          !options.disableRetry &&
          !consumed &&
          (options.isIdempotent || beforeSend);
      if (canReplay) {
        if (!refreshed) {
          candidates = await _discovery.candidatesAfterFailure(original);
          refreshed = true;
        }
        candidates.removeWhere((uri) => tried.contains(uri.host));
      }
      if (!canReplay || candidates.isEmpty) {
        if (firstAttempt) {
          _logger?.warning(
            '[discovery] API ${options.method} failover stopped for ${original.origin}: '
            '${!canReplay ? 'request cannot be replayed safely' : 'no untried fallback domains'}',
          );
        }
        if (canReplay && blocked) {
          await _discovery.reportExhausted(original, tried.length);
        }
        if (response != null) {
          return response;
        }
        throw _restore(failure!, options);
      }
      await response?.stream.listen(null).cancel();
    }
  }

  // What it read, which is nothing when the caller wants the stream itself.
  Future<List<Uint8List>> _bufferResponse(ResponseBody response, RequestOptions options) async {
    if (options.responseType == ResponseType.stream) {
      return const [];
    }
    final timeout = options.receiveTimeout;
    final stream = timeout != null && timeout > Duration.zero
        ? response.stream.timeout(timeout)
        : response.stream;
    try {
      final chunks = await stream.toList();
      response.stream = Stream.fromIterable(chunks);
      return chunks;
    } on TimeoutException {
      throw DioException.receiveTimeout(requestOptions: options, timeout: timeout!);
    }
  }

  Object? _decodeJson(List<Uint8List> chunks) {
    try {
      return jsonDecode(utf8.decode(chunks.expand((chunk) => chunk).toList()));
    } on FormatException {
      return null;
    }
  }

  // Callers retry and report from the error's options: theirs, not a fallback's.
  DioException _restore(DioException error, RequestOptions options) =>
      identical(error.requestOptions, options) ? error : error.copyWith(requestOptions: options);

  @override
  void close({bool force = false}) => _inner.close(force: force);
}
