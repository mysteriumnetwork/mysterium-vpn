import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/widgets.dart';
import 'package:mysterium_vpn/common/extensions/stream_extensions.dart';
import 'package:mysterium_vpn/common/observers/background_duration_observer.dart';
import 'package:mysterium_vpn/services/api/api_service.dart';
import 'package:mysterium_vpn/services/mqtt/mqtt_service.dart';
import 'package:talker/talker.dart';
import 'package:vpn_api/vpn_api.dart';

typedef ConnectionUpdateHandler = Future<void> Function(ConnectionMessageLocation update);

/// Follows one connection over MQTT, and asks the backend about it when the app comes back.
class ConnectionUpdates with WidgetsBindingObserver, BackgroundDurationObserver {
  ConnectionUpdates({
    required MQTTService mqtt,
    required ApiService api,
    required Talker logger,
    DateTime Function()? clock,
  }) : _mqtt = mqtt,
       _api = api,
       _logger = logger,
       _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
    seedBackgroundState(WidgetsBinding.instance.lifecycleState);
  }

  /// How long a return waits for MQTT, which may be blocked or switched off.
  static const _mqttGrace = Duration(seconds: 5);

  /// Below this the app never really left, and MQTT that stayed up missed nothing.
  static const _minBackground = Duration(seconds: 10);

  final MQTTService _mqtt;
  final ApiService _api;
  final Talker _logger;
  final DateTime Function() _clock;

  _Followed? _followed;

  /// The check in flight; a newer one takes its place.
  CancelToken? _check;

  /// Waits for MQTT to come back after a return, as what was sent before that is lost.
  StreamSubscription<void>? _mqttBack;
  Timer? _checkWithoutMqtt;

  /// A connect can outlive the store, and must not follow after it.
  bool _disposed = false;

  /// Follows [connectionId], null when unknown, in place of any earlier connection.
  void follow(
    String? connectionId, {
    required ConnectionUpdateHandler onUpdate,
    required void Function() onKilled,
    required void Function() onEnded,
  }) {
    cancel();
    if (_disposed) {
      return;
    }
    final followed = _followed = _Followed(onUpdate, onEnded);
    if (connectionId == null) {
      return;
    }
    final topic = 'mysterium-vpn/connection/$connectionId';
    followed.topics.addAll([
      _mqtt.subscribe(topic).listen((event) => _onMessage(followed, event)),
      _mqtt
          .subscribe('$topic/killed')
          .listenSafely((_) => onKilled(), logger: _logger, context: 'Connection kill notice'),
    ]);
  }

  /// Stops following; updates still queued are dropped.
  void cancel() {
    _check?.cancel();
    _followed?.topics.forEach((topic) => topic.cancel());
    _followed = null;
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _stopWaiting();
    cancel();
  }

  /// Asks the backend how the connection stands. A failure says nothing about it.
  Future<void> check() async {
    final followed = _followed;
    if (followed == null) {
      return;
    }
    _check?.cancel();
    final request = _check = CancelToken();
    followed.heard = false;
    final ConnectionInfoResponse info;
    try {
      info = await _api.connectionInfo(cancelToken: request);
    } catch (e, stackTrace) {
      if (!request.isCancelled) {
        _logger.handle(e, stackTrace, 'Connection check failed');
      }
      return;
    }
    if (request.isCancelled) {
      return;
    }
    if (!info.active) {
      followed.onEnded();
      return;
    }
    // One that came over MQTT meanwhile is newer.
    if (info.location case final location? when !followed.heard) {
      _deliver(followed, location.toMessage());
    }
  }

  @override
  DateTime Function() get clock => _clock;

  @override
  void onReturnedToForeground(Duration backgroundedFor) {
    _mqttBack?.cancel();
    // Even if MQTT looks up: a socket that died in the computer's sleep takes a while to show.
    _mqttBack = _mqtt.resubscribed.listen((_) {
      _stopWaiting();
      check();
    });
    final mqttUp = _mqtt.isStarted();
    if (mqttUp && backgroundedFor < _minBackground) {
      // A glance leaves the wait of an earlier return running.
      return;
    }
    _checkWithoutMqtt?.cancel();
    if (mqttUp) {
      check();
    } else {
      _checkWithoutMqtt = Timer(_mqttGrace, check);
    }
  }

  void _stopWaiting() {
    _mqttBack?.cancel();
    _checkWithoutMqtt?.cancel();
  }

  void _onMessage(_Followed followed, String event) {
    final ConnectionMessageLocation update;
    try {
      update = ConnectionMessage.fromJson(json.decode(event) as Map<String, dynamic>).location;
    } catch (e) {
      _logger.warning('Malformed connection update, ignoring: $e');
      return;
    }
    followed.heard = true;
    _deliver(followed, update);
  }

  void _deliver(_Followed followed, ConnectionMessageLocation update) {
    followed.queue = followed.queue
        .then((_) async {
          if (identical(followed, _followed)) {
            await followed.onUpdate(update);
          }
        })
        .catchError((Object e) => _logger.warning('Connection update failed: $e'));
  }
}

/// One follow, so that work left from an earlier one can tell.
class _Followed {
  _Followed(this.onUpdate, this.onEnded);

  final ConnectionUpdateHandler onUpdate;
  final void Function() onEnded;

  final List<StreamSubscription<String>> topics = [];

  /// Each update awaits its handler, so without a queue a slow one could land after a newer one.
  Future<void> queue = Future<void>.value();

  /// Whether a location came over MQTT since the last check began.
  bool heard = false;
}

extension on ConnectionInfoResponseLocation {
  ConnectionMessageLocation toMessage() => ConnectionMessageLocation(
    ip: ip,
    country: country,
    city: city,
    nodeType: nodeType,
    sessionId: sessionId,
  );
}
