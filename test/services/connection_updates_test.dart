import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show CancelToken;
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/services/mqtt/connection_updates.dart';
import 'package:vpn_api/vpn_api.dart';

import '../support/mocks.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late MockMQTTService mqtt;
  late MockApiService api;
  late MockTalker logger;
  late Map<String, StreamController<String>> topics;
  late ConnectionUpdates updates;

  /// The broker's answer to the topics after a connect, and whether MQTT is up.
  late StreamController<void> resubscribed;
  late bool mqttUp;
  late DateTime now;

  /// The checks made, in order, each waiting for its answer.
  late List<({CancelToken token, Completer<ConnectionInfoResponse> answer})> checks;

  /// The IPs handed over, in order.
  late List<String> delivered;
  late int kills;
  late int ends;

  ConnectionUpdates newUpdates() {
    final updates = ConnectionUpdates(mqtt: mqtt, api: api, logger: logger, clock: () => now);
    addTearDown(updates.dispose);
    return updates;
  }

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
    resubscribed = StreamController<void>.broadcast();
    addTearDown(resubscribed.close);
    when(mqtt.resubscribed).thenAnswer((_) => resubscribed.stream);
    mqttUp = true;
    when(mqtt.isStarted()).thenAnswer((_) => mqttUp);
    now = DateTime(2026, 12, 28);
    checks = [];
    api = MockApiService();
    when(api.connectionInfo(cancelToken: anyNamed('cancelToken'))).thenAnswer((invocation) {
      checks.add((
        token: invocation.namedArguments[#cancelToken] as CancelToken,
        answer: Completer<ConnectionInfoResponse>(),
      ));
      return checks.last.answer.future;
    });
    updates = newUpdates();
    delivered = [];
    kills = 0;
    ends = 0;
  });

  String message(String ip) => json.encode({
    'location': {'ip': ip, 'country': 'US', 'city': 'texas', 'node_type': 'hosting'},
  });

  Future<void> record(ConnectionMessageLocation update) async => delivered.add(update.ip);

  /// A handler that waits for [gate] when handed [ip].
  ConnectionUpdateHandler stallingOn(String ip, Completer<void> gate) => (update) async {
    if (update.ip == ip) {
      await gate.future;
    }
    await record(update);
  };

  void follow(String? id, {ConnectionUpdateHandler? onUpdate}) => updates.follow(
    id,
    onUpdate: onUpdate ?? record,
    onKilled: () => kills++,
    onEnded: () => ends++,
  );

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

  test('a malformed message is not handed over', () async {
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

    expect(delivered, ['1.1.1.1', '2.2.2.2']);
  });

  test('a handler that throws does not stop the next update', () async {
    follow(
      'c1',
      onUpdate: (update) async {
        if (update.ip == '1.1.1.1') {
          throw StateError('lookup failed');
        }
        await record(update);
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

    expect(delivered, ['1.1.1.1', '3.3.3.3']);
  });

  test("a new follow's updates do not wait for the earlier follow's running handler", () async {
    final gate = Completer<void>();
    follow('c1', onUpdate: stallingOn('1.1.1.1', gate));
    await publish('c1', message('1.1.1.1'));

    follow('c2');
    await publish('c2', message('3.3.3.3'));

    expect(delivered, ['3.3.3.3']);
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

    expect(delivered, ['1.1.1.1']);
  });

  test('a kill notice calls onKilled', () async {
    follow('c1');

    killsOf('c1').add('{"reason":"connection_limit"}');
    await pumpEventQueue();

    expect(kills, 1);
  });

  test('follows and waits for nothing once disposed', () {
    follow('c1');
    mqttUp = false;
    [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(binding.handleAppLifecycleStateChanged);
    expect(resubscribed.hasListener, isTrue);
    updates.dispose();

    follow('c2');

    expect(topics.keys, isNot(contains('mysterium-vpn/connection/c2')));
    expect(resubscribed.hasListener, isFalse);
    expect(binding.removeObserver(updates), isFalse);
  });

  group('the check', () {
    final ended = ConnectionInfoResponse(active: false);

    ConnectionInfoResponse at(String ip) => ConnectionInfoResponse(
      active: true,
      location: ConnectionInfoResponseLocation(
        ip: ip,
        country: 'DE',
        city: 'berlin',
        nodeType: 'residential',
      ),
    );

    Future<void> answer(ConnectionInfoResponse info, {int check = 0}) async {
      checks[check].answer.complete(info);
      await pumpEventQueue();
    }

    void leave() => [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(binding.handleAppLifecycleStateChanged);

    void comeBack() => [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(binding.handleAppLifecycleStateChanged);

    group('on a return to the app', () {
      test('hands over the exit the backend reports', () async {
        follow('c1');

        leave();
        now = now.add(const Duration(seconds: 10));
        comeBack();
        await answer(at('9.9.9.9'));

        expect(delivered, ['9.9.9.9']);
      });

      test('is left out after a glance away with MQTT up', () {
        follow('c1');

        leave();
        now = now.add(const Duration(seconds: 9));
        comeBack();

        expect(checks, isEmpty);
      });

      test('waits for the broker to answer the topics when MQTT was down', () {
        FakeAsync().run((async) {
          follow('c1');
          leave();
          mqttUp = false;
          comeBack();
          async.elapse(const Duration(seconds: 4));
          expect(checks, isEmpty);

          resubscribed.add(null);
          async.flushMicrotasks();
          expect(checks, hasLength(1));

          // A later reconnect, with the app still open.
          resubscribed.add(null);
          async.elapse(const Duration(minutes: 1));
          expect(checks, hasLength(1));
        });
      });

      test('goes ahead without MQTT, and again once that is back', () {
        FakeAsync().run((async) {
          follow('c1');
          leave();
          mqttUp = false;
          comeBack();
          async.elapse(const Duration(seconds: 4));
          expect(checks, isEmpty);

          async.elapse(const Duration(seconds: 1));
          expect(checks, hasLength(1));

          resubscribed.add(null);
          async.flushMicrotasks();
          expect(checks, hasLength(2));
        });
      });

      // After a computer's sleep MQTT looks up until its dead socket shows.
      test('is repeated when MQTT that looked up comes back', () async {
        follow('c1');
        leave();
        now = now.add(const Duration(hours: 1));
        comeBack();
        expect(checks, hasLength(1));

        resubscribed.add(null);
        await pumpEventQueue();

        expect(checks, hasLength(2));
      });

      test('is still made when the app is left for a moment while it waits', () async {
        follow('c1');
        leave();
        mqttUp = false;
        now = now.add(const Duration(hours: 1));
        comeBack();

        binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        mqttUp = true;
        resubscribed.add(null);
        await pumpEventQueue();
        now = now.add(const Duration(seconds: 2));
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

        expect(checks, hasLength(1));
      });

      test('is still made after a glance away while the broker has yet to answer', () {
        FakeAsync().run((async) {
          follow('c1');
          leave();
          mqttUp = false;
          now = now.add(const Duration(hours: 1));
          comeBack();
          async.elapse(const Duration(seconds: 2));

          mqttUp = true;
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          now = now.add(const Duration(seconds: 1));
          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          expect(checks, isEmpty);

          async.elapse(const Duration(seconds: 3));
          expect(checks, hasLength(1));
        });
      });

      test('covers an absence that began before there was anything to follow', () {
        updates.dispose();
        leave();
        updates = newUpdates();
        follow(null);

        now = now.add(const Duration(hours: 1));
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

        expect(checks, hasLength(1));
      });

      test('is made once for two returns in a row', () {
        FakeAsync().run((async) {
          follow('c1');
          mqttUp = false;
          leave();
          comeBack();
          leave();
          comeBack();

          resubscribed.add(null);
          async.elapse(const Duration(minutes: 1));
          expect(checks, hasLength(1));

          resubscribed.add(null);
          async.flushMicrotasks();
          expect(checks, hasLength(1));
        });
      });

      test('covers a connection without topics', () {
        follow(null);
        expect(topics, isEmpty);

        leave();
        now = now.add(const Duration(seconds: 10));
        comeBack();

        expect(checks, hasLength(1));
      });

      test('asks nothing with no connection to ask about', () {
        void returnLater() {
          leave();
          now = now.add(const Duration(seconds: 10));
          comeBack();
        }

        returnLater();
        follow('c1');
        updates.cancel();
        returnLater();

        expect(checks, isEmpty);
      });
    });

    test('is left out when MQTT reconnects with the app open', () async {
      follow('c1');

      resubscribed.add(null);
      await pumpEventQueue();

      expect(checks, isEmpty);
    });

    test('changes nothing when the exit is not confirmed', () async {
      follow('c1');

      updates.check().ignore();
      await answer(ConnectionInfoResponse(active: true));

      expect(delivered, isEmpty);
      expect(ends, 0);
    });

    test('changes nothing when it fails', () async {
      follow('c1');

      updates.check().ignore();
      checks.single.answer.completeError(Exception('unreadable'));
      await pumpEventQueue();

      expect(delivered, isEmpty);
      expect(ends, 0);
      verify(logger.handle(any, any, 'Connection check failed')).called(1);
    });

    test('calls onEnded when the session is over', () async {
      follow('c1');

      updates.check().ignore();
      await answer(ended);

      expect(ends, 1);
    });

    test('calls onEnded whatever came over MQTT meanwhile', () async {
      follow('c1');
      updates.check().ignore();

      await publish('c1', message('2.2.2.2'));
      await answer(ended);

      expect(ends, 1);
    });

    test('gives way to a location that came over MQTT meanwhile', () async {
      follow('c1');
      await publish('c1', message('1.1.1.1'));
      updates.check().ignore();

      await publish('c1', message('3.3.3.3'));
      await answer(at('2.2.2.2'));

      expect(delivered, ['1.1.1.1', '3.3.3.3']);
    });

    test('does not give way to an earlier location or a malformed message', () async {
      follow('c1');
      await publish('c1', message('1.1.1.1'));
      updates.check().ignore();

      await publish('c1', 'not json');
      await answer(at('2.2.2.2'));

      expect(delivered, ['1.1.1.1', '2.2.2.2']);
    });

    test('waits its turn behind an MQTT update still being handled', () async {
      final gate = Completer<void>();
      follow('c1', onUpdate: stallingOn('1.1.1.1', gate));
      await publish('c1', message('1.1.1.1'));

      updates.check().ignore();
      await answer(at('2.2.2.2'));
      expect(delivered, isEmpty);
      gate.complete();
      await pumpEventQueue();

      expect(delivered, ['1.1.1.1', '2.2.2.2']);
    });

    test('is cancelled by a newer one', () async {
      follow('c1');
      updates.check().ignore();
      updates.check().ignore();
      expect(checks.map((check) => check.token.isCancelled), [true, false]);

      await answer(at('2.2.2.2'), check: 1);
      await answer(ended);

      expect(delivered, ['2.2.2.2']);
      expect(ends, 0);
    });

    test('is cancelled once another connection is followed', () async {
      follow('c1');
      updates.check().ignore();

      follow('c2');
      expect(checks.single.token.isCancelled, isTrue);
      await answer(ended);

      expect(ends, 0);
    });

    test('reports no failure when cancelled', () async {
      follow('c1');
      updates.check().ignore();

      updates.cancel();
      checks.single.answer.completeError(checks.single.token.cancelError!);
      await pumpEventQueue();

      verifyNever(logger.handle(any, any, any));
    });
  });
}
