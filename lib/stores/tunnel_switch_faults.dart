import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mobx/mobx.dart';

/// Ways the QA toolbox can make the next switch on a live tunnel go wrong.
enum TunnelSwitchFault {
  /// The fetch through the tunnel gets no answer.
  noAnswer,

  /// It gets a censor's answer in the backend's place.
  censored,

  /// The tunnel drops as the backend's answer arrives.
  dropTunnel,

  /// Something fails once the backend has answered.
  failAfterAnswer,

  /// The connect is given up on while the platform is still starting the tunnel.
  connectHangs,
}

const _startPollInterval = Duration(milliseconds: 50);
const _startPolls = 40;

/// The fault armed for the next switch: used once, and never stored.
class TunnelSwitchFaults {
  final _armed = Observable<TunnelSwitchFault?>(null);

  TunnelSwitchFault? get armed => _armed.value;

  void arm(TunnelSwitchFault? fault) => runInAction(() => _armed.value = fault);

  bool _take(TunnelSwitchFault fault) {
    if (armed != fault) {
      return false;
    }
    arm(null);
    return true;
  }

  static RequestOptions _request() => RequestOptions(path: 'qa-toolbox-fault');

  /// Called before the fetch through the tunnel.
  void beforeFetch() {
    if (_take(TunnelSwitchFault.noAnswer)) {
      throw DioException.connectionTimeout(timeout: Duration.zero, requestOptions: _request());
    }
    if (_take(TunnelSwitchFault.censored)) {
      final request = _request();
      throw DioException.badResponse(
        statusCode: 451,
        requestOptions: request,
        response: Response<dynamic>(requestOptions: request, statusCode: 451),
      );
    }
  }

  /// Called once the backend has answered.
  Future<void> afterAnswer({required Future<void> Function() dropTunnel}) async {
    if (_take(TunnelSwitchFault.dropTunnel)) {
      await dropTunnel();
    }
    if (_take(TunnelSwitchFault.failAfterAnswer)) {
      throw Exception('QA toolbox fault: failed after the backend answered');
    }
  }

  /// Wraps the platform connect.
  Future<void> connect(
    Future<void> Function() run, {
    required Future<bool> Function() isDown,
  }) async {
    if (!_take(TunnelSwitchFault.connectHangs)) {
      return run();
    }
    var pending = true;
    final start = run().whenComplete(() => pending = false)..ignore();
    // Given up on only once the platform shows the start, where a real timeout finds it.
    var grace = _startPolls;
    while (await isDown()) {
      // Some platforms answer on start requested, so it gets a moment to show after that.
      if (!pending && grace-- == 0) {
        // Nothing is starting, so the connect's own outcome stands.
        return start;
      }
      await Future<void>.delayed(_startPollInterval);
    }
    throw TimeoutException('QA toolbox fault: connect given up on while starting');
  }
}
