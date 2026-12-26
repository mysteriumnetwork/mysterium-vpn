import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/services/mqtt/connection_updates.dart';
import 'package:vpn_api/vpn_api.dart';

import '../support/mocks.dart';

void main() {
  late MockMQTTService mqtt;
  late MockTalker logger;
  late Map<String, StreamController<String>> topics;
  late ConnectionUpdates updates;

  /// The IPs handed over, in order; a replay is marked.
  late List<String> delivered;
  late int kills;

  setUp(() {
    mqtt = MockMQTTService();
    logger = MockTalker();
    topics = {};
    // Single-subscription controllers, so a cancelled subscription shows in hasListener.
    when(mqtt.subscribe(any)).thenAnswer((invocation) {
      final controller = StreamController<String>();
      addTearDown(controller.close);
      topics[invocation.positionalArguments.first as String] = controller;
      return controller.stream;
    });
    updates = ConnectionUpdates(mqtt: mqtt, logger: logger);
    delivered = [];
    kills = 0;
  });

  String message(String ip) => json.encode({
    'location': {'ip': ip, 'country': 'US', 'city': 'texas', 'node_type': 'hosting'},
  });

  Future<void> record(ConnectionMessageLocation update, {required bool replay}) async =>
      delivered.add(replay ? '${update.ip} replay' : update.ip);

  /// A handler that waits for [gate] when handed [ip].
  ConnectionUpdateHandler stallingOn(String ip, Completer<void> gate) =>
      (update, {required replay}) async {
        if (update.ip == ip) {
          await gate.future;
        }
        await record(update, replay: replay);
      };

  void follow(String id, {ConnectionUpdateHandler? onUpdate}) =>
      updates.follow(id, onUpdate: onUpdate ?? record, onKilled: () => kills++);

  StreamController<String> updatesOf(String id) => topics['mysterium-vpn/connection/$id']!;

  StreamController<String> killsOf(String id) => topics['mysterium-vpn/connection/$id/killed']!;

  Future<void> publish(String id, String event) async {
    updatesOf(id).add(event);
    await pumpEventQueue();
  }

  test("follows the connection's update and kill topics", () {
    follow('c1');

    expect(topics.keys, ['mysterium-vpn/connection/c1', 'mysterium-vpn/connection/c1/killed']);
  });

  test('the first message of a follow is the replay', () async {
    follow('c1');

    await publish('c1', message('1.1.1.1'));
    await publish('c1', message('2.2.2.2'));

    expect(delivered, ['1.1.1.1 replay', '2.2.2.2']);
  });

  test('a malformed first message consumes the replay and is not handed over', () async {
    follow('c1');

    await publish('c1', 'not json');
    await publish('c1', message('2.2.2.2'));

    expect(delivered, ['2.2.2.2']);
    verify(logger.warning(argThat(startsWith('Malformed connection update')))).called(1);
  });

  test('hands updates over in order, each after the previous one finished', () async {
    final gate = Completer<void>();
    follow('c1', onUpdate: stallingOn('1.1.1.1', gate));

    await publish('c1', message('1.1.1.1'));
    await publish('c1', message('2.2.2.2'));
    expect(delivered, isEmpty);

    gate.complete();
    await pumpEventQueue();

    expect(delivered, ['1.1.1.1 replay', '2.2.2.2']);
  });

  test('a handler that throws does not stop the next update', () async {
    follow(
      'c1',
      onUpdate: (update, {required replay}) async {
        if (update.ip == '1.1.1.1') {
          throw StateError('lookup failed');
        }
        await record(update, replay: replay);
      },
    );

    await publish('c1', message('1.1.1.1'));
    await publish('c1', message('2.2.2.2'));

    expect(delivered, ['2.2.2.2']);
    verify(logger.warning(argThat(startsWith('Connection update failed')))).called(1);
  });

  test('following another connection drops the earlier one and what it queued', () async {
    final gate = Completer<void>();
    follow('c1', onUpdate: stallingOn('1.1.1.1', gate));
    await publish('c1', message('1.1.1.1'));
    await publish('c1', message('2.2.2.2'));

    follow('c2');
    expect(updatesOf('c1').hasListener, isFalse);
    expect(killsOf('c1').hasListener, isFalse);

    // The handler already running finishes; the one queued behind it never starts.
    gate.complete();
    await pumpEventQueue();
    await publish('c2', message('3.3.3.3'));

    expect(delivered, ['1.1.1.1 replay', '3.3.3.3 replay']);
  });

  test("a new follow's updates do not wait for the earlier follow's running handler", () async {
    final gate = Completer<void>();
    follow('c1', onUpdate: stallingOn('1.1.1.1', gate));
    await publish('c1', message('1.1.1.1'));

    follow('c2');
    await publish('c2', message('3.3.3.3'));

    expect(delivered, ['3.3.3.3 replay']);
    gate.complete();
  });

  test('cancel stops following and drops a queued update', () async {
    final gate = Completer<void>();
    follow('c1', onUpdate: stallingOn('1.1.1.1', gate));
    await publish('c1', message('1.1.1.1'));
    await publish('c1', message('2.2.2.2'));

    updates.cancel();
    expect(updatesOf('c1').hasListener, isFalse);
    expect(killsOf('c1').hasListener, isFalse);

    gate.complete();
    await pumpEventQueue();

    expect(delivered, ['1.1.1.1 replay']);
  });

  test('a kill notice calls onKilled', () async {
    follow('c1');

    killsOf('c1').add('{"reason":"connection_limit"}');
    await pumpEventQueue();

    expect(kills, 1);
  });
}
