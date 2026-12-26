import 'dart:async';
import 'dart:convert';

import 'package:mysterium_vpn/common/extensions/stream_extensions.dart';
import 'package:mysterium_vpn/services/mqtt/mqtt_service.dart';
import 'package:talker/talker.dart';
import 'package:vpn_api/vpn_api.dart';

/// Takes one parsed update; [replay] marks the first message of a follow.
typedef ConnectionUpdateHandler = Future<void> Function(
  ConnectionMessageLocation update, {
  required bool replay,
});

/// Follows one connection's MQTT updates and kill notices, handing updates over one at a time.
class ConnectionUpdates {
  ConnectionUpdates({required MQTTService mqtt, required Talker logger})
    : _mqtt = mqtt,
      _logger = logger;

  final MQTTService _mqtt;
  final Talker _logger;

  StreamSubscription<String>? _updates;
  StreamSubscription<String>? _kills;

  /// Advanced by every follow and cancel, so a queued update can tell it is stale.
  int _generation = 0;

  /// Each update awaits its handler, so without a queue a slow one could land after a newer one.
  Future<void> _queue = Future<void>.value();

  /// Follows [connectionId] in place of any earlier connection.
  void follow(
    String connectionId, {
    required ConnectionUpdateHandler onUpdate,
    required void Function() onKilled,
  }) {
    cancel();
    final generation = _generation;
    // The first message of each follow, malformed or not, counts as the broker's replay.
    var replay = true;
    _queue = Future<void>.value();
    _updates = _mqtt.subscribe('mysterium-vpn/connection/$connectionId').listen((event) {
      final first = replay;
      replay = false;
      _queue = _queue
          .then((_) => _deliver(event, generation, onUpdate, replay: first))
          .catchError((Object e) => _logger.warning('Connection update failed: $e'));
    });
    _kills = _mqtt
        .subscribe('mysterium-vpn/connection/$connectionId/killed')
        .listenSafely((_) => onKilled(), logger: _logger, context: 'Connection kill notice');
  }

  /// Stops following; updates still queued are dropped.
  void cancel() {
    _generation++;
    _updates?.cancel();
    _kills?.cancel();
    _updates = null;
    _kills = null;
  }

  Future<void> _deliver(
    String event,
    int generation,
    ConnectionUpdateHandler onUpdate, {
    required bool replay,
  }) async {
    if (generation != _generation) {
      return;
    }
    final ConnectionMessageLocation update;
    try {
      update = ConnectionMessage.fromJson(json.decode(event) as Map<String, dynamic>).location;
    } catch (e) {
      _logger.warning('Malformed connection update, ignoring: $e');
      return;
    }
    await onUpdate(update, replay: replay);
  }
}
