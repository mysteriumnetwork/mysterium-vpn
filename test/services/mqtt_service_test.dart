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

  void confirm(String topic) => onSubscribed?.call(MqttSubscription(MqttSubscriptionTopic(topic)));

  void confirmUnsubscribe(String topic) =>
      onUnsubscribed?.call(MqttSubscription(MqttSubscriptionTopic(topic)));

  void refuse(String topic) =>
      onSubscribeFail?.call(MqttSubscription(MqttSubscriptionTopic(topic)));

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

  MQTTService newService({MqttServerClient Function()? newClient}) => MQTTService.withClient(
    newClient ?? () => client,
    'wss://broker.test:443',
    'user',
    'pass',
    logger,
    () => remoteConfig.mqttExperiment,
  );

  // MqttConnectionStore retries with a backoff; the client's own loop has none.
  test('leaves reconnecting to its owner', () {
    newService();

    expect(client.autoReconnect, isFalse);
  });

  // A socket left open by an earlier connect reports its close to the client that opened it.
  test('connects each start on a fresh client, cut off from the earlier one', () async {
    final clients = <FakeMqttClient>[];
    final service = newService(
      newClient: () {
        final client = FakeMqttClient();
        clients.add(client);
        return client;
      },
    );

    await service.start();
    await service.start();

    expect(clients, hasLength(3));
    final [_, earlier, current] = clients;
    expect(earlier.onConnected, isNull);
    expect(earlier.onDisconnected, isNull);
    expect(earlier.onSubscribed, isNull);
    expect(earlier.onSubscribeFail, isNull);
    expect(earlier.onUnsubscribed, isNull);
    expect(current.onDisconnected, isNotNull);
  });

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

    // A later connect fires onConnected again on the same updates stream.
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

  // The client sends nothing for a topic it still holds, as it does until this answer.
  test('subscribes again to a topic taken up before its unsubscribe was answered', () async {
    final service = newService();
    await service.subscribe('healthcheck').listen((_) {}).cancel();
    final received = <String>[];
    service.subscribe('healthcheck').listen(received.add);
    client
      ..subscribeCalls = 0
      ..confirmUnsubscribe('healthcheck');
    expect(client.subscribeCalls, 0, reason: 'it lets go of the topic after the callback');
    await pumpEventQueue();
    expect(client.subscribeCalls, 1);

    client.emit('healthcheck', 'delivered');
    await pumpEventQueue();
    expect(received, ['delivered']);
  });

  test('leaves a topic nobody took up again alone', () async {
    final service = newService();
    await service.subscribe('healthcheck').listen((_) {}).cancel();
    client
      ..subscribeCalls = 0
      ..confirmUnsubscribe('healthcheck');
    await pumpEventQueue();

    expect(client.subscribeCalls, 0);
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

  group('resubscribed', () {
    late MQTTService service;
    late int fired;

    setUp(() {
      service = newService();
      fired = 0;
      service.resubscribed.listen((_) => fired++);
    });

    test('fires once the broker has answered every topic after a connect', () async {
      service.subscribe('a').listen((_) {});
      service.subscribe('b').listen((_) {});

      client
        ..onConnected!()
        ..confirm('a');
      await pumpEventQueue();
      expect(fired, 0);

      client.confirm('b');
      await pumpEventQueue();
      expect(fired, 1);
    });

    test('fires again after each connect', () async {
      service.subscribe('a').listen((_) {});
      // A second listener, as each return to the app brings a new one.
      await service.resubscribed.listen((_) {}).cancel();

      client
        ..onConnected!()
        ..confirm('a')
        ..onConnected!()
        ..confirm('a');
      await pumpEventQueue();

      expect(fired, 2);
    });

    test('does not wait for a topic dropped since an earlier connect', () async {
      service.subscribe('a').listen((_) {});
      final dropped = service.subscribe('b').listen((_) {});
      client.onConnected!();
      await dropped.cancel();

      client
        ..onConnected!()
        ..confirm('a');
      await pumpEventQueue();

      expect(fired, 1);
    });

    test('counts a refusal as an answer, and logs it', () async {
      service.subscribe('a').listen((_) {});
      service.subscribe('b').listen((_) {});

      client
        ..onConnected!()
        ..confirm('a')
        ..refuse('b');
      await pumpEventQueue();

      expect(fired, 1);
      verify(logger.warning(argThat(startsWith('MQTT broker refused b')))).called(1);
    });

    test('does not wait for a topic that could not be sent', () async {
      service.subscribe('a').listen((_) {});

      client
        ..refuseSubscribe = true
        ..onConnected!();
      await pumpEventQueue();

      expect(fired, 1);
    });

    test('stays quiet for a subscribe made while connected', () async {
      service.subscribe('a').listen((_) {});
      client.confirm('a');
      await pumpEventQueue();

      expect(fired, 0);
    });

    test('fires at once for a connect without topics', () async {
      client.onConnected!();
      await pumpEventQueue();

      expect(fired, 1);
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
