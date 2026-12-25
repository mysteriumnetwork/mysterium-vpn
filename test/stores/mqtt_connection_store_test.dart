import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

void main() {
  late MockMQTTService mqtt;
  late MockAnalyticsStore analytics;
  late MockTalker logger;
  late MqttConnectionStore store;

  /// What `mqtt.isStarted()` reports: set by a successful start, cleared by stop.
  late bool open;

  MqttConnectionStore newStore({bool closesInBackground = true}) => MqttConnectionStore(
    mqtt: mqtt,
    analytics: analytics,
    logger: logger,
    closesInBackground: closesInBackground,
  );

  void startSucceeds() => when(mqtt.start()).thenAnswer((_) async {
    open = true;
  });

  // start() is async, so it fails through its future, never synchronously.
  void failStart() =>
      when(mqtt.start()).thenAnswer((_) => Future<void>.error(Exception('broker down')));

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    mqtt = MockMQTTService();
    analytics = MockAnalyticsStore();
    logger = MockTalker();
    open = false;
    startSucceeds();
    when(mqtt.isStarted()).thenAnswer((_) => open);
    when(mqtt.stop()).thenAnswer((_) {
      open = false;
    });
    store = newStore();
  });

  tearDown(() => store.dispose());

  /// Every test but the backgrounded ones starts foregrounded; the binding's
  /// own lifecycle state is not drivable from a plain `test()`.
  Future<void> initForeground() => store.init(lifecycleState: AppLifecycleState.resumed);

  /// Inactive and back: the notification shade, app switcher or a desktop focus change.
  void bounce() => store
    ..didChangeAppLifecycleState(AppLifecycleState.inactive)
    ..didChangeAppLifecycleState(AppLifecycleState.resumed);

  Map<String, dynamic> captureDropParams() =>
      verify(
            analytics.logEvent(
              AnalyticsEvent.mqttReconnects,
              parameters: captureAnyNamed('parameters'),
            ),
          ).captured.single
          as Map<String, dynamic>;

  /// Each attempt lands exactly [delays] seconds after the one before.
  void expectRetriesAfter(FakeAsync async, List<int> delays) {
    for (final seconds in delays) {
      async.elapse(Duration(seconds: seconds - 1));
      verifyNever(mqtt.start());
      async.elapse(const Duration(seconds: 1));
      verify(mqtt.start()).called(1);
    }
  }

  void verifyNoDropReport() => verifyNever(
    analytics.logEvent(AnalyticsEvent.mqttReconnects, parameters: anyNamed('parameters')),
  );

  test('init connects and registers for lifecycle changes', () async {
    await initForeground();

    verify(mqtt.start()).called(1);
  });

  test('leaving the foreground closes the connection', () async {
    await initForeground();
    clearInteractions(mqtt);

    store.didChangeAppLifecycleState(AppLifecycleState.paused);

    verify(mqtt.stop()).called(1);
  });

  test('returning to the foreground reconnects once', () async {
    await initForeground();
    store.didChangeAppLifecycleState(AppLifecycleState.paused);
    clearInteractions(mqtt);

    store.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);

    verify(mqtt.start()).called(1);
  });

  // Going away is inactive -> hidden -> paused; only hidden may close it.
  test('going away closes the connection once, at hidden', () async {
    await initForeground();
    clearInteractions(mqtt);

    store.didChangeAppLifecycleState(AppLifecycleState.inactive);
    verifyNever(mqtt.stop());

    store
      ..didChangeAppLifecycleState(AppLifecycleState.hidden)
      ..didChangeAppLifecycleState(AppLifecycleState.paused);

    verify(mqtt.stop()).called(1);
  });

  test('an inactive spell keeps the connection and does not reopen it', () async {
    await initForeground();
    clearInteractions(mqtt);

    bounce();
    await Future<void>.delayed(Duration.zero);

    verifyNever(mqtt.stop());
    verifyNever(mqtt.start());
  });

  test('a cold-start resumed does not reconnect', () async {
    await initForeground();
    clearInteractions(mqtt);

    store.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);

    verifyNever(mqtt.start());
  });

  test('a failed connect is reported, not thrown', () async {
    failStart();

    await expectLater(initForeground(), completes);

    verify(logger.warning(any, any, any)).called(1);
  });

  test('dispose closes the connection', () async {
    await initForeground();
    clearInteractions(mqtt);

    await store.dispose();

    verify(mqtt.stop()).called(1);
  });

  // start() returns without connecting while the MQTT experiment flag is off.
  test('a start that did not connect is tried again on the next return', () async {
    when(mqtt.start()).thenAnswer((_) async {});
    await initForeground();
    clearInteractions(mqtt);

    bounce();
    await Future<void>.delayed(Duration.zero);

    verify(mqtt.start()).called(1);
  });

  group('a failed connect', () {
    test(
      'is retried after 5 s, then 10 s',
      () => fakeAsync((async) {
        failStart();
        unawaited(initForeground());
        async.flushMicrotasks();
        verify(mqtt.start()).called(1);

        async.elapse(const Duration(seconds: 5));
        verify(mqtt.start()).called(1);

        async.elapse(const Duration(seconds: 9));
        verifyNever(mqtt.start());
        async.elapse(const Duration(seconds: 1));
        verify(mqtt.start()).called(1);
      }),
    );

    test(
      'backs off to once a minute',
      () => fakeAsync((async) {
        failStart();
        unawaited(initForeground());
        // Attempts at 0, 5, 15, 35 and 75 s.
        async.elapse(const Duration(seconds: 75));
        clearInteractions(mqtt);

        async.elapse(const Duration(seconds: 59));
        verifyNever(mqtt.start());
        async.elapse(const Duration(seconds: 1));
        verify(mqtt.start()).called(1);
        async.elapse(const Duration(seconds: 60));
        verify(mqtt.start()).called(1);
      }),
    );

    test(
      'is warned about once per outage',
      () => fakeAsync((async) {
        failStart();
        unawaited(initForeground());
        async.elapse(const Duration(minutes: 5));

        verify(logger.warning(any, any, any)).called(1);
      }),
    );

    test(
      'stops retrying once a retry succeeds',
      () => fakeAsync((async) {
        failStart();
        unawaited(initForeground());
        async.flushMicrotasks();
        startSucceeds();
        async.elapse(const Duration(minutes: 10));

        verify(mqtt.start()).called(2);
      }),
    );

    test(
      'is not retried once the app is hidden',
      () => fakeAsync((async) {
        failStart();
        unawaited(initForeground());
        async.flushMicrotasks();
        clearInteractions(mqtt);

        store
          ..didChangeAppLifecycleState(AppLifecycleState.inactive)
          ..didChangeAppLifecycleState(AppLifecycleState.hidden);
        async.elapse(const Duration(minutes: 10));

        verifyNever(mqtt.start());
      }),
    );
  });

  group('on desktop', () {
    setUp(() => store = newStore(closesInBackground: false));

    test('going away keeps the connection, and a return does not reopen it', () async {
      await initForeground();
      clearInteractions(mqtt);

      store
        ..didChangeAppLifecycleState(AppLifecycleState.inactive)
        ..didChangeAppLifecycleState(AppLifecycleState.hidden)
        ..didChangeAppLifecycleState(AppLifecycleState.paused)
        ..didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);

      verifyNever(mqtt.stop());
      verifyNever(mqtt.start());
    });

    test('init connects even when the app is not in the foreground', () async {
      await store.init(lifecycleState: AppLifecycleState.hidden);

      verify(mqtt.start()).called(1);
    });

    test(
      'a return retries a failed connect at once',
      () => fakeAsync((async) {
        failStart();
        unawaited(initForeground());
        async.flushMicrotasks();
        startSucceeds();

        bounce();
        async.flushMicrotasks();
        verify(mqtt.start()).called(2);

        // The pending retry was replaced, not left to fire as well.
        async.elapse(const Duration(minutes: 10));
        verifyNever(mqtt.start());
      }),
    );

    test('drops are still reported per foreground period', () async {
      await initForeground();
      store
        ..handleConnectionChanged(connected: true)
        ..handleConnectionChanged(connected: false)
        ..didChangeAppLifecycleState(AppLifecycleState.inactive);

      expect(captureDropParams()['count'], 1);
    });
  });

  group('a dropped connection', () {
    test(
      'is retried when nobody asked for it',
      () => fakeAsync((async) {
        unawaited(initForeground());
        async.flushMicrotasks();
        clearInteractions(mqtt);

        open = false;
        store.handleConnectionChanged(connected: false);
        async.elapse(const Duration(seconds: 5));

        verify(mqtt.start()).called(1);
      }),
    );

    test('lets a return reconnect at once', () async {
      await initForeground();
      clearInteractions(mqtt);

      open = false;
      store.handleConnectionChanged(connected: false);
      bounce();
      await Future<void>.delayed(Duration.zero);

      verify(mqtt.start()).called(1);
    });

    test(
      'is not retried after a deliberate close',
      () => fakeAsync((async) {
        unawaited(initForeground());
        async.flushMicrotasks();
        store.didChangeAppLifecycleState(AppLifecycleState.hidden);
        clearInteractions(mqtt);

        store.handleConnectionChanged(connected: false);
        async.elapse(const Duration(minutes: 10));

        verifyNever(mqtt.start());
      }),
    );

    test(
      'backs off while the broker stays down',
      () => fakeAsync((async) {
        unawaited(initForeground());
        async.flushMicrotasks();
        clearInteractions(mqtt);
        failStart();

        open = false;
        store
          ..handleConnectionChanged(connected: true)
          ..handleConnectionChanged(connected: false);
        expectRetriesAfter(async, [5, 10, 20, 40, 60, 60]);
      }),
    );

    test(
      'is retried at once, and the backoff restarts, once a reconnect has held',
      () => fakeAsync((async) {
        unawaited(initForeground());
        async.flushMicrotasks();
        failStart();

        open = false;
        store.handleConnectionChanged(connected: false);
        // Fails at 5 and 15 s, reconnects at 35 s.
        async.elapse(const Duration(seconds: 15));
        startSucceeds();
        async.elapse(const Duration(seconds: 20));
        store.handleConnectionChanged(connected: true);
        async.elapse(const Duration(seconds: 10));
        clearInteractions(mqtt);
        failStart();

        open = false;
        store.handleConnectionChanged(connected: false);
        async.elapse(Duration.zero);
        verify(mqtt.start()).called(1);
        async.elapse(const Duration(seconds: 5));
        verify(mqtt.start()).called(1);
      }),
    );

    test(
      'keeps backing off while each connection drops at once',
      () => fakeAsync((async) {
        unawaited(initForeground());
        async.flushMicrotasks();
        clearInteractions(mqtt);
        // The broker accepts the connect, then closes it straight away.
        when(mqtt.start()).thenAnswer((_) async {
          store
            ..handleConnectionChanged(connected: true)
            ..handleConnectionChanged(connected: false);
        });

        open = false;
        store
          ..handleConnectionChanged(connected: true)
          ..handleConnectionChanged(connected: false);
        expectRetriesAfter(async, [5, 10, 20, 40, 60]);
      }),
    );
  });

  group('registration while already backgrounded', () {
    // Deferred init can land after the app has gone away, and registering an
    // observer replays nothing — so without seeding, the socket would be
    // opened and then held until a full lifecycle cycle completed.
    test('does not connect, and defers to the next resume', () async {
      await store.init(lifecycleState: AppLifecycleState.paused);

      verifyNever(mqtt.start());

      store.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);

      verify(mqtt.start()).called(1);
    });
  });

  group('a connect that outlives the foreground', () {
    late Completer<void> handshake;

    setUp(() {
      handshake = Completer<void>();
      when(mqtt.start()).thenAnswer((_) => handshake.future);
    });

    // stop() cannot cancel a handshake already in flight, so the intent is
    // re-read once it lands; otherwise a late success leaves MQTT running.
    test('is closed again once it lands', () async {
      final pending = initForeground();
      store.didChangeAppLifecycleState(AppLifecycleState.paused);
      handshake.complete();
      await pending;

      // Once for the backgrounding, once for the late handshake.
      verify(mqtt.stop()).called(2);
    });

    test('settling while hidden does not void the next connect', () async {
      final pending = initForeground();
      store.didChangeAppLifecycleState(AppLifecycleState.hidden);
      handshake.complete();
      await pending;
      startSucceeds();
      clearInteractions(mqtt);

      store.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      // One start, kept: a stale void would throw it away and start again.
      verify(mqtt.start()).called(1);

      bounce();
      await Future<void>.delayed(Duration.zero);
      verifyNever(mqtt.start());
    });

    test('a resume mid-handshake joins it, then replaces the voided attempt', () async {
      final pending = initForeground();
      store
        ..didChangeAppLifecycleState(AppLifecycleState.paused)
        ..didChangeAppLifecycleState(AppLifecycleState.resumed);

      // Joined rather than raced: no second connection while one is in flight.
      verify(mqtt.start()).called(1);

      handshake.complete();
      await pending;
      await Future<void>.delayed(Duration.zero);

      // The pause cleared what that attempt needed to finish, so it is replaced
      // once it settles. Accepting it would leave MQTT down for the whole
      // foreground period, with nothing left to retry.
      verify(mqtt.start()).called(1);
    });
  });

  group('drop counting', () {
    test('reports unwanted drops once, on leaving the foreground', () async {
      await initForeground();

      store
        ..handleConnectionChanged(connected: true)
        ..handleConnectionChanged(connected: false)
        ..handleConnectionChanged(connected: true)
        ..handleConnectionChanged(connected: false);

      verifyNoDropReport();

      store.didChangeAppLifecycleState(AppLifecycleState.paused);

      expect(captureDropParams()['count'], 2);
    });

    test('a deliberate close is not counted', () async {
      await initForeground();

      store
        ..didChangeAppLifecycleState(AppLifecycleState.paused)
        ..handleConnectionChanged(connected: false)
        ..didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      store.didChangeAppLifecycleState(AppLifecycleState.paused);

      verifyNoDropReport();
    });

    test('drops while away are not counted', () async {
      await initForeground();
      store
        ..handleConnectionChanged(connected: true)
        ..didChangeAppLifecycleState(AppLifecycleState.inactive)
        ..handleConnectionChanged(connected: false);
      bounce();
      store.didChangeAppLifecycleState(AppLifecycleState.inactive);

      verifyNoDropReport();
    });

    test('a clean foreground period reports nothing', () async {
      await initForeground();

      store.didChangeAppLifecycleState(AppLifecycleState.paused);

      verifyNoDropReport();
    });

    test('dispose reports what the last foreground period accrued', () async {
      await initForeground();
      store
        ..handleConnectionChanged(connected: true)
        ..handleConnectionChanged(connected: false);

      await store.dispose();

      expect(captureDropParams()['count'], 1);
    });

    // The client signals a retry sequence more than once; only the transition
    // that started it is a drop.
    test('a repeated disconnect signal is one drop', () async {
      await initForeground();

      store
        ..handleConnectionChanged(connected: true)
        ..handleConnectionChanged(connected: false)
        ..handleConnectionChanged(connected: false)
        ..didChangeAppLifecycleState(AppLifecycleState.paused);

      expect(captureDropParams()['count'], 1);
    });
  });
}
