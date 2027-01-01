import 'dart:async';
import 'dart:io';

import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/interceptors/retry_request.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:vpn_api/vpn_api.dart' show Infrastructure;

typedef ApiReply = ({Duration latency, DateTime? serverTime, String? version});

/// Timed network checks for the diagnostics page. Each throws when it gets no answer.
abstract class DiagnosticsProbe {
  /// A TLS handshake that needs neither DNS nor our own servers.
  Future<Duration> internet();

  /// A lookup of the host that API requests go to now.
  Future<Duration> dns();

  /// A STUN round trip. A [NoUdpReplyException] means that no reply came, any other
  /// error that the check never got that far.
  Future<Duration> udp();

  Future<ApiReply> api();
}

class NetworkDiagnosticsProbe implements DiagnosticsProbe {
  NetworkDiagnosticsProbe(
    this._api, {
    required this.apiHost,
    this.internetHosts = const ['1.1.1.1', '8.8.8.8', '9.9.9.9'],
    this.internetPort = 443,
    this.stunHost = 'echo.mysterium.network',
    this.stunPort = 3478,
    this.timeout = const Duration(seconds: 5),
    this.apiTimeout = const Duration(seconds: 20),
    this.stunAttempts = 3,
    this.stunWait = const Duration(milliseconds: 1500),
    this.resolve = InternetAddress.lookup,
  });

  final Infrastructure _api;

  /// Asked on each run, as a blocked domain is swapped for another one.
  final Future<String> Function() apiHost;
  final List<String> internetHosts;
  final int internetPort;
  final String stunHost;
  final int stunPort;
  final Duration timeout;

  /// For a single attempt: the check neither retries nor moves on to another domain.
  final Duration apiTimeout;
  final int stunAttempts;
  final Duration stunWait;

  /// Injectable so tests do not depend on live DNS.
  final Future<List<InternetAddress>> Function(String host) resolve;

  /// The first host to answer decides; one of them alone may be blocked.
  @override
  Future<Duration> internet() {
    final first = Completer<Duration>();
    var pending = internetHosts.length;
    for (final host in internetHosts) {
      _handshake(host).then(
        (elapsed) {
          if (!first.isCompleted) {
            first.complete(elapsed);
          }
        },
        onError: (Object error, StackTrace stack) {
          if (--pending == 0 && !first.isCompleted) {
            first.completeError(error, stack);
          }
        },
      );
    }
    return first.future;
  }

  /// A connect alone proves nothing: VLESS accepts it on the device, even with a dead tunnel.
  Future<Duration> _handshake(String host) async {
    final socket = await RawSocket.connect(host, internetPort, timeout: timeout);
    try {
      final watch = Stopwatch()..start();
      // Any certificate will do, as nothing is sent and a wrong clock must not matter.
      await RawSecureSocket.secure(
        socket,
        context: SecurityContext(),
        onBadCertificate: (_) => true,
      ).timeout(timeout);
      return watch.elapsed;
    } finally {
      socket.close().ignore();
    }
  }

  @override
  Future<Duration> dns() async {
    final host = await apiHost();
    final watch = Stopwatch()..start();
    await resolve(host).timeout(timeout);
    return watch.elapsed;
  }

  @override
  Future<Duration> udp() async {
    final addresses = await resolve(stunHost).timeout(timeout);
    // IPv6 only where there is no IPv4, as on mobile networks that translate it.
    final server = addresses.firstWhere(
      (it) => it.type == InternetAddressType.IPv4,
      orElse: () => addresses.first,
    );
    final socket = await RawDatagramSocket.bind(
      server.type == InternetAddressType.IPv4 ? InternetAddress.anyIPv4 : InternetAddress.anyIPv6,
      0,
    );
    final reply = Completer<Duration?>();
    // By transaction, so a late reply is not timed from a later request.
    final sent = <String, Stopwatch>{};
    var sentBytes = 0;
    socket.listen(
      (event) {
        final data = event == RawSocketEvent.read ? socket.receive()?.data : null;
        if (data == null || data.length < 20 || reply.isCompleted) {
          return;
        }
        final roundTrip = sent[data.sublist(8, 20).join('.')]?.elapsed;
        if (roundTrip != null) {
          reply.complete(roundTrip);
        }
      },
      // A refusal is no reply either, so the wait below decides.
      onError: (Object _) {},
    );
    try {
      for (var attempt = 0; attempt < stunAttempts; attempt++) {
        final request = StunBindingRequest.create();
        sent[request.transactionId.join('.')] = Stopwatch()..start();
        sentBytes += socket.send(request.toBytes, server, stunPort);
        final roundTrip = await reply.future.timeout(stunWait, onTimeout: () => null);
        if (roundTrip != null) {
          return roundTrip;
        }
      }
      throw sentBytes > 0
          ? const NoUdpReplyException()
          : const SocketException('Could not send over UDP');
    } finally {
      socket.close();
    }
  }

  @override
  Future<ApiReply> api() async {
    final watch = Stopwatch()..start();
    final response = await _api.healthcheck(extra: kNoRetryExtra).timeout(apiTimeout);
    return (
      latency: watch.elapsed,
      serverTime: _serverTime(response.headers.value(HttpHeaders.dateHeader)),
      version: response.data?.version,
    );
  }

  DateTime? _serverTime(String? header) {
    try {
      return header == null ? null : HttpDate.parse(header);
    } on Exception {
      return null;
    }
  }
}
