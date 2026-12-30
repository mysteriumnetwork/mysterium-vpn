import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/repositories/vpn/vpn_repository.dart';
import 'package:mysterium_vpn/services/api/api_service.dart';
import 'package:talker/talker.dart';

/// Bounds the disconnect notification, so a late one cannot outlive a quick
/// reconnect.
const _notifyWindow = Duration(seconds: 5);

/// The next connect waits on the notification, so it has to end regardless.
const _notifyBackstop = Duration(seconds: 6);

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

  /// The starts that reached the platform. The stores of two sessions share a repository, so what
  /// an older start or stop waits for can answer when the next session has its own tunnel.
  int _starts = 0;

  /// The start that still waits for something, completed to call it off.
  Completer<void>? _waitingStart;

  /// The latest start. A stop compares it after each wait, as a later tunnel is not its to stop.
  @protected
  int get latestStart => _starts;

  /// To be called in the same step as the platform.
  @protected
  int countStart() => ++_starts;

  /// Calls [start] with what [ready] gives, unless a stop or a newer start came in the meantime.
  @protected
  Future<void> startWhenReady<T>(
    Future<T> Function() ready,
    Future<void> Function(T result) start,
  ) async {
    callOffWaitingStart();
    final calledOff = _waitingStart = Completer<void>();
    final T result;
    try {
      result = await Future.any([
        ready(),
        calledOff.future.then((_) => throw OperationCancelledException()),
      ]);
      if (calledOff.isCompleted) {
        throw OperationCancelledException();
      }
    } finally {
      if (_waitingStart == calledOff) {
        _waitingStart = null;
      }
    }
    countStart();
    await start(result);
  }

  /// Whether there was one.
  @protected
  bool callOffWaitingStart() {
    final waiting = _waitingStart;
    _waitingStart = null;
    waiting?.complete();
    return waiting != null;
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
