import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/vpn/vpn_repository.dart';
import 'package:mysterium_vpn/services/api/api_service.dart';
import 'package:talker/talker.dart';

/// Bounds the disconnect notification, so a late one cannot outlive a quick
/// reconnect.
const _notifyWindow = Duration(seconds: 5);

/// The next connect waits on the notification, so it has to end regardless.
const _notifyBackstop = Duration(seconds: 6);

/// How long a tunnel that stopped before it came up waits for the plugin to say why.
const _answerWindow = Duration(seconds: 1);

class _TunnelDidNotStart implements Exception {
  const _TunnelDidNotStart(this.engine);

  final String engine;

  @override
  String toString() => 'the $engine tunnel stopped before it came up';
}

abstract class BaseVpnRepository implements VpnRepository {
  BaseVpnRepository({required this.logger, required this.apiService});

  final Talker logger;
  final ApiService apiService;

  Future<bool>? _tunnelCheck;

  /// Collapses concurrent [isTunnelConfigured] calls onto one. On Apple the
  /// check is a NetworkExtension preferences round-trip, and parallel ones go
  /// stale — which the plugin reports back as "tunnel not configured".
  @protected
  Future<bool> singleFlightTunnelCheck(Future<bool> Function() check) =>
      _tunnelCheck ??= check().whenComplete(() => _tunnelCheck = null);

  /// Whether a teardown request should still reach the platform.
  ///
  /// `connecting` counts: the native profile keeps starting on its own, so a
  /// switch or a revoked subscription that only stopped a `connected` tunnel
  /// left the old one coming up after the teardown was asked for.
  @protected
  bool stoppable(VpnConnectionStatus status) =>
      status == VpnConnectionStatus.connected || status == VpnConnectionStatus.connecting;

  /// The wait [startTunnel] is in, which [cancelStart] ends.
  Completer<void>? _outcome;

  /// For a plugin that answers on start requested; the outcome is on the status stream. A start
  /// that takes too long is given up with [stop], and left to itself without it.
  @protected
  Future<void> startTunnel(
    Future<void> Function() start, {
    required String engine,
    Future<void> Function()? stop,
  }) async {
    final outcome = _outcome = Completer<void>();
    // A failure can land before anything awaits it.
    outcome.future.ignore();
    void fail(Object error) {
      if (!outcome.isCompleted) {
        outcome.completeError(error);
      }
    }

    var starting = false;
    late final Future<void> answer;
    final statuses = statusStream().listen(
      (status) {
        if (outcome.isCompleted) {
          return;
        }
        if (status == VpnConnectionStatus.connected) {
          outcome.complete();
        } else if (status == VpnConnectionStatus.connecting) {
          starting = true;
        } else if (status == VpnConnectionStatus.disconnected && starting) {
          // On Windows this can be ahead of the answer, which knows why.
          answer
              .timeout(_answerWindow, onTimeout: () {})
              .whenComplete(() => fail(_TunnelDidNotStart(engine)))
              .ignore();
        }
      },
      // Why a start failed, ahead of its disconnected; iOS before 16 sends no reason.
      onError: fail,
    );
    // Not awaited: a teardown has to be able to end the wait before it answers.
    answer = start().then((_) {}, onError: fail);
    try {
      await outcome.future.timeout(
        const Duration(seconds: vpnConnectionTimeoutSeconds),
        onTimeout: () {
          if (stop == null) {
            return;
          }
          // Left starting, it could come up after the error was shown.
          unawaited(stop().catchError((Object _) {}));
          throw TimeoutException(
            '$engine connection timed out after $vpnConnectionTimeoutSeconds seconds',
          );
        },
      );
    } finally {
      unawaited(statuses.cancel());
      _outcome = null;
    }
  }

  /// For a teardown. Not left to the stream: Android reports `connected` before it stops, and a
  /// `disconnected` would count as a failure.
  @protected
  void cancelStart() {
    final outcome = _outcome;
    if (outcome != null && !outcome.isCompleted) {
      outcome.completeError(OperationCancelledException());
    }
  }

  /// What a connect that ended with [e] throws.
  @protected
  VpnConnectException connectFailure(Object e) => switch (e) {
    // The words of the VLESS core, and those of the WireGuard service on Windows.
    PlatformException(:final message?)
        when message.contains('split tunneling: ') || message.endsWith(' own error 100') =>
      SplitTunnelRefusedException(e.toString()),
    _ => VpnConnectException(e.toString()),
  };

  /// A count only: which apps someone uses is theirs to know.
  @protected
  void logSplit(AppSplit split) {
    if (split.apps.isNotEmpty) {
      logger.info('The tunnel has a split: ${split.mode.name}, ${split.apps.length} entries');
    }
  }

  /// Notify the API that the user has disconnected from the VPN tunnel.
  ///
  /// Nothing waits on this, so it is bounded here: unbounded, it sat in the
  /// retry and domain-failover machinery for minutes after the user moved on.
  @override
  Future<void> notifyApiVpnDisconnected() async {
    try {
      // The request ends itself at the window; this is for one that does not.
      await apiService.disconnect(within: _notifyWindow).timeout(_notifyBackstop);
    } catch (e, stackTrace) {
      // Expected on a network still settling after the tunnel went down.
      logger.warning('Failed to notify the API of the disconnect', e, stackTrace);
    }
  }

  /// Check if UDP is blocked by making a request to the API.
  @override
  Future<void> udpBlockedCheck() async {
    await apiService.udpBlockedCheck();
    logger.info('UDP block check completed in less than 2sec and it is not blocked');
  }
}
