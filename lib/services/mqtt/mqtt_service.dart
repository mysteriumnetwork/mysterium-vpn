import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mqtt5_client/mqtt5_client.dart';
import 'package:mqtt5_client/mqtt5_server_client.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/services/mqtt/mqtt_experiment_flag.dart';
import 'package:talker/talker.dart';

class MQTTService {
  MQTTService(
    String url,
    String username,
    String password,
    String clientID,
    Talker logger,
    MqttExperimentFlag experimentFlag,
  ) : this.withClient(
        // One attempt: a second shares the client, so the first's late close would drop it.
        () => MqttServerClient(url, clientID, maxConnectionAttempts: 1),
        url,
        username,
        password,
        logger,
        experimentFlag,
      );

  @visibleForTesting
  MQTTService.withClient(
    this._newClient,
    String url,
    String username,
    String password,
    Talker logger,
    MqttExperimentFlag experimentFlag,
  ) : _port = Uri.parse(url).port,
      _username = username,
      _password = password,
      _logger = logger,
      _experimentFlag = experimentFlag {
    _mqtt = _configure(_newClient());

    // Client ID length can not exceed 23, see http://docs.oasis-open.org/mqtt/mqtt/v3.1.1/os/mqtt-v3.1.1-os.html
    if (_mqtt.clientIdentifier.length > 23) {
      throw MQTTException();
    }
    if (kDebugMode) {
      _mqtt.logging(on: false);
    }
  }

  final MqttServerClient Function() _newClient;
  final int _port;
  late MqttServerClient _mqtt;
  final String _username;
  final String _password;
  final Talker _logger;
  final MqttExperimentFlag _experimentFlag;

  // No autoReconnect: its loop never backs off; the owner reconnects on onDisconnected instead.
  MqttServerClient _configure(MqttServerClient client) {
    client
      ..port = _port
      ..useWebSocket = true
      ..keepAlivePeriod = 50
      // One breadcrumb per side of a flap: every one is a platform hop on the main thread.
      ..onConnected = () {
        _logger.debug('MQTT connected');
        _unanswered
          ..clear()
          ..addAll(_subscriptions.keys);
        _subscriptions.forEach(_subscribeReal);
        if (_subscriptions.isEmpty) {
          _resubscribed.add(null);
        }
        onConnectionChanged?.call(connected: true);
      }
      ..onSubscribed = _answered
      ..onSubscribeFail = _refused
      ..onUnsubscribed = _onUnsubscribed
      ..onDisconnected = () {
        _logger.debug('MQTT disconnected');
        onConnectionChanged?.call(connected: false);
      };
    return client;
  }

  final Map<String, StreamController<String>> _subscriptions = {};
  final Map<String, StreamSubscription<String>> _forwards = {};

  /// Topics of the last connect that the broker has yet to answer.
  final Set<String> _unanswered = {};
  final _resubscribed = StreamController<void>.broadcast();

  /// Fires once the broker has answered every topic after a connect; it retains nothing for later.
  Stream<void> get resubscribed => _resubscribed.stream;

  /// Notified on every transition, so the owner can tell a deliberate close
  /// from a dropped socket, and reconnect after one.
  void Function({required bool connected})? onConnectionChanged;

  Future<void> start() async {
    if (!_experimentFlag()) {
      return;
    }

    final client = _renewClient();
    try {
      await client.connect(_username, _password);
    } catch (_) {
      // A failed connect leaves the client's keepalive timer running; disconnect() stops it.
      _detach(client).disconnect();
      rethrow;
    }
  }

  /// A socket left open by an earlier connect, closing late, tears down only the client that opened it.
  MqttServerClient _renewClient() {
    _detach(_mqtt);
    return _mqtt = _configure(_newClient());
  }

  MqttServerClient _detach(MqttServerClient client) => client
    ..onConnected = null
    ..onDisconnected = null
    ..onSubscribed = null
    ..onSubscribeFail = null
    ..onUnsubscribed = null;

  void _answered(MqttSubscription subscription) => _settle(subscription.topic.rawTopic);

  void _refused(MqttSubscription subscription) {
    _logger.warning(
      'MQTT broker refused ${subscription.topic.rawTopic}: ${subscription.reasonCode?.name}',
    );
    _answered(subscription);
  }

  /// The client sends nothing for a topic it still holds, so one taken up again is subscribed here.
  void _onUnsubscribed(MqttSubscription subscription) {
    // It lets go of the topic right after this callback.
    scheduleMicrotask(() {
      final topic = subscription.topic.rawTopic;
      final subject = _subscriptions[topic];
      if (topic != null && subject != null) {
        _subscribeReal(topic, subject);
      }
    });
  }

  void _settle(String? topic) {
    if (_unanswered.remove(topic) && _unanswered.isEmpty) {
      _resubscribed.add(null);
    }
  }

  /// Closes the connection, from any state but already-disconnected.
  ///
  /// Narrowing this to `connected` made it a no-op mid-handshake, so a
  /// backgrounding left the socket to open anyway. `disconnect()` is null-safe
  /// throughout.
  void stop() {
    if (_mqtt.connectionStatus?.state == MqttConnectionState.disconnected) {
      return;
    }

    try {
      _mqtt.disconnect();
    } catch (e, stackTrace) {
      _logger.warning('MQTT disconnect failed', e, stackTrace);
      rethrow;
    }
  }

  bool isStarted() => _mqtt.connectionStatus!.state == MqttConnectionState.connected;

  /// Listens to messages on a specified MQTT topic.
  ///
  /// This function returns a stream of messages for the given topic.
  /// It subscribes to the topic and filters incoming messages to only
  /// include those that match the topic. When the stream is cancelled,
  /// it unsubscribes from the topic.
  ///
  /// The stream emits the payload of the messages as strings.
  ///
  /// [topic] - The MQTT topic to listen to.
  ///
  /// Returns a stream of message payloads as strings. The stream never emits
  /// errors — broker failures are reported and swallowed in [_subscribeReal],
  /// and the next onConnected re-attaches.
  Stream<String> subscribe(String topic) {
    if (!_experimentFlag()) {
      return const Stream<String>.empty();
    }

    final subject = _subscribeDeferred(topic);
    if (_mqtt.connectionStatus!.state == MqttConnectionState.connected) {
      _subscribeReal(topic, subject);
    }

    return subject.stream;
  }

  StreamController<String> _subscribeDeferred(String topic) {
    final subject = StreamController<String>();
    subject.onCancel = () {
      if (_subscriptions[topic] == subject) {
        _subscriptions.remove(topic);
      }
    };
    _subscriptions[topic] = subject;
    return subject;
  }

  /// Null when the broker refused the subscription or the client threw sending it.
  MqttSubscription? _brokerSubscription(String topic) {
    try {
      final sub = _mqtt.subscribe(topic, MqttQos.atLeastOnce);
      if (sub == null) {
        _logger.warning('MQTT subscribe refused for $topic');
      }
      return sub;
    } catch (e) {
      // An Error from a closing socket gets past the client's own catch.
      _logger.warning('MQTT subscribe failed for $topic: $e');
      return null;
    }
  }

  void _subscribeReal(String topic, StreamController<String> subject) {
    // null while disconnected; the next onConnected re-attaches
    final updates = _mqtt.updates;
    if (updates == null) {
      return;
    }

    // Retried by the next onConnected, since the topic stays registered in _subscriptions.
    final sub = _brokerSubscription(topic);
    if (sub == null) {
      _settle(topic);
      return;
    }

    // filter and map the messages
    final stream = updates
        // filter the messages by the topic
        .where((messages) => messages.any((message) => message.topic == topic))
        // map the messages to the payload
        .map(
          (messages) => messages
              .where((message) => message.topic == topic && message.payload is MqttPublishMessage)
              .map((message) => _deserializePayload(message.payload as MqttPublishMessage))
              .nonNulls
              .toList(),
        )
        // flatten the list of messages
        .expand((messages) => messages);

    // listen instead of addStream: onConnected re-fires on every reconnect and
    // addStream on a never-done stream cannot be called twice
    _forwards[topic]?.cancel();
    final forward = stream.listen(
      subject.add,
      onError: (Object e, StackTrace stack) =>
          _logger.warning('MQTT stream failed for $topic', e, stack),
    );
    _forwards[topic] = forward;

    // make sure to unsubscribe when the stream is cancelled
    subject.onCancel = () {
      forward.cancel();
      if (_forwards[topic] == forward) {
        _forwards.remove(topic);
      }
      if (_subscriptions[topic] == subject) {
        _subscriptions.remove(topic);
      }
      if (isStarted()) {
        // The client's unsubscribe has no catch, and nothing awaits this cancel.
        try {
          _mqtt.unsubscribeSubscription(sub);
        } catch (e) {
          _logger.warning('MQTT unsubscribe failed for $topic: $e');
        }
      }
    };
  }

  String? _deserializePayload(MqttPublishMessage message) {
    try {
      return MqttUtilities.bytesToStringAsString(message.payload.message!);
    } catch (e, stack) {
      _logger.warning('MQTT payload is not valid UTF-8', e, stack);
      return null;
    }
  }
}
