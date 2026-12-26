import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mqtt5_client/mqtt5_client.dart';
import 'package:mqtt5_client/mqtt5_server_client.dart';
import 'package:mysterium_vpn/services/services.dart';

import '../support/mocks.dart';

class FakeMqttClient extends MqttServerClient {
  FakeMqttClient() : super('wss://broker.test:443', 'test-client');

  var _updates = StreamController<List<MqttReceivedMessage<MqttMessage>>>.broadcast();
  MqttConnectionState state = MqttConnectionState.connected;
  int subscribeCalls = 0;
  int unsubscribeCalls = 0;

  @override
  Stream<List<MqttReceivedMessage<MqttMessage>>>? get updates =>
      state == MqttConnectionState.connected ? _updates.stream : null;

  @override
  MqttConnectionStatus? get connectionStatus => MqttConnectionStatus()..state = state;

  bool refuseSubscribe = false;

  /// A closing socket's sink throws an Error, which the real client does not catch.
  bool sendThrows = false;
  bool failConnect = false;
  int disconnectCalls = 0;

  @override
  Future<MqttConnectionStatus?> connect([String? username, String? password]) async {
    if (failConnect) {
      throw Exception('broker down');
    }
    return connectionStatus;
  }

  // The real client fires onDisconnected from every disconnect().
  @override
  void disconnect() {
    disconnectCalls++;
    onDisconnected?.call();
  }

  @override
  MqttSubscription? subscribe(String topic, MqttQos qosLevel) {
    subscribeCalls++;
    if (sendThrows) {
      throw StateError('StreamSink is closed');
    }
    return refuseSubscribe ? null : MqttSubscription(MqttSubscriptionTopic(topic));
  }

  @override
  void unsubscribeSubscription(MqttSubscription subscription) {
    unsubscribeCalls++;
    if (sendThrows) {
      throw StateError('StreamSink is closed');
    }
  }

  void emit(String topic, String message) {
    final builder = MqttPayloadBuilder()..addString(message);
    final publish = MqttPublishMessage()..payload.message = builder.payload;
    _updates.add([MqttReceivedMessage<MqttMessage>(topic, publish)]);
  }

  // a manual stop/start cycle recreates the subscriptions manager, so updates is a new stream
  void recreateUpdatesStream() {
    _updates.close();
    _updates = StreamController<List<MqttReceivedMessage<MqttMessage>>>.broadcast();
  }
}

void main() {
  late FakeMqttClient client;
  late MockRemoteConfigStore remoteConfig;
  late MockTalker logger;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    client = FakeMqttClient();
    remoteConfig = MockRemoteConfigStore();
    logger = MockTalker();
    when(remoteConfig.mqttExperiment).thenReturn(true);
  });

  MQTTService newService() => MQTTService.withClient(
    client,
    'wss://broker.test:443',
    'user',
    'pass',
    logger,
    () => remoteConfig.mqttExperiment,
  );

  test('delivers messages for a subscribed topic', () async {
    final service = newService();
    final received = <String>[];
    service.subscribe('healthcheck').listen(received.add);

    client
      ..emit('healthcheck', 'hello')
      ..emit('other-topic', 'ignored');
    await Future<void>.delayed(Duration.zero);

    expect(received, ['hello']);
  });

  test('a refused subscribe does not throw out of the service', () {
    final service = newService();
    client.refuseSubscribe = true;

    expect(() => service.subscribe('healthcheck').listen((_) {}), returnsNormally);
  });

  test('a refused subscribe re-attaches on the next onConnected', () async {
    final service = newService();
    client.refuseSubscribe = true;
    final received = <String>[];
    service.subscribe('healthcheck').listen(received.add);

    client
      ..emit('healthcheck', 'dropped')
      ..refuseSubscribe = false
      ..onConnected!()
      ..emit('healthcheck', 'delivered');
    await Future<void>.delayed(Duration.zero);

    expect(received, ['delivered']);
  });

  test('reconnect re-fires onConnected without crashing and keeps delivering', () async {
    final service = newService();
    final received = <String>[];
    service.subscribe('healthcheck').listen(received.add);

    // auto-reconnect: broker CONNACK fires onConnected again on the same updates stream
    client.onConnected!();
    await Future<void>.delayed(Duration.zero);

    client.emit('healthcheck', 'after-reconnect');
    await Future<void>.delayed(Duration.zero);

    expect(received, ['after-reconnect']);
  });

  test('stop/start cycle re-attaches forwarding to the new updates stream', () async {
    final service = newService();
    final received = <String>[];
    service.subscribe('healthcheck').listen(received.add);

    client
      ..state = MqttConnectionState.disconnected
      ..recreateUpdatesStream()
      ..state = MqttConnectionState.connected
      ..onConnected!();
    await Future<void>.delayed(Duration.zero);

    client.emit('healthcheck', 'after-restart');
    await Future<void>.delayed(Duration.zero);

    expect(received, ['after-restart']);
  });

  test('a subscribe the client throws on re-attaches on the next onConnected', () async {
    final service = newService();
    client.sendThrows = true;
    final received = <String>[];

    expect(() => service.subscribe('healthcheck').listen(received.add), returnsNormally);
    verify(logger.warning(argThat(startsWith('MQTT subscribe failed for healthcheck')))).called(1);

    client
      ..sendThrows = false
      ..onConnected!()
      ..emit('healthcheck', 'delivered');
    await Future<void>.delayed(Duration.zero);

    expect(received, ['delivered']);
  });

  test('cancelling the stream unsubscribes from the broker', () async {
    final service = newService();
    final sub = service.subscribe('healthcheck').listen((_) {});

    await sub.cancel();

    expect(client.unsubscribeCalls, 1);
  });

  test('an unsubscribe the client throws on is logged, not left in the cancel future', () async {
    final service = newService();
    final sub = service.subscribe('healthcheck').listen((_) {});
    client.sendThrows = true;

    await expectLater(sub.cancel(), completes);
    verify(logger.warning(argThat(startsWith('MQTT unsubscribe failed for healthcheck'))))
        .called(1);
  });

  test('cancelled topics are not re-subscribed on reconnect', () async {
    final service = newService();
    final sub = service.subscribe('healthcheck').listen((_) {});
    await sub.cancel();

    client.subscribeCalls = 0;
    client.onConnected!();

    expect(client.subscribeCalls, 0);
  });

  test('is open while connected or recovering, not once torn down', () {
    final service = newService();
    final open = <MqttConnectionState>{};
    for (final state in MqttConnectionState.values) {
      client.state = state;
      if (service.isOpen) {
        open.add(state);
      }
    }

    expect(open, {
      MqttConnectionState.connected,
      MqttConnectionState.connecting,
      MqttConnectionState.disconnecting,
    });
  });

  // A failed connect leaves the client's keepalive timer running until disconnect().
  test('a failed connect is torn down quietly', () async {
    client.failConnect = true;
    final service = newService();
    var changes = 0;
    service.onConnectionChanged = ({required connected}) => changes++;

    await expectLater(service.start(), throwsException);

    expect(client.disconnectCalls, 1);
    expect(changes, 0);
  });

  test('returns an empty stream when the mqtt experiment is disabled', () async {
    when(remoteConfig.mqttExperiment).thenReturn(false);
    final service = newService();

    await expectLater(service.subscribe('healthcheck'), emitsDone);
    expect(client.subscribeCalls, 0);
  });
}
