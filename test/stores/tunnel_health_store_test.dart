import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:talker/talker.dart';

import 'tunnel_health_store_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<TunnelHealthProbe>(),
  MockSpec<TunnelHealthReporter>(),
  MockSpec<RemoteConfigStore>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<VpnStore>(),
  MockSpec<VpnProtocolStore>(),
])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const location = VPNLocation(
    id: 'de',
    ipType: IPType.datacenter,
    translations: {},
    countryCode: 'de',
  );

  const healthy = TunnelHealthSample(
    tunnelled: (elapsed: Duration(milliseconds: 50), ip: '10.0.0.1', error: null),
    direct: (elapsed: Duration(milliseconds: 200), ip: '203.0.113.9', error: null),
    bypassVerified: true,
    controlReachable: true,
  );

  const degraded = TunnelHealthSample(
    tunnelled: (elapsed: null, ip: null, error: 'timeout'),
    direct: (elapsed: Duration(milliseconds: 200), ip: '203.0.113.9', error: null),
    bypassVerified: true,
    controlReachable: true,
  );

  late MockTunnelHealthProbe probe;
  late MockTunnelHealthReporter reporter;
  late MockRemoteConfigStore config;
  late MockAnalyticsStore analytics;
  late MockVpnStore vpnStore;
  late MockVpnProtocolStore protocolStore;
  late DateTime now;

  /// Flipped by the signed-out test; every other test runs authenticated.
  late bool authenticated;

  // Matcher registration happens during argument evaluation, so wrapping the
  // call keeps `verify`/`when` working while naming it once.
  Future<TunnelHealthSample> anyProbe() =>
      probe.probe(exitIp: anyNamed('exitIp'), controlIps: anyNamed('controlIps'));

  void stubProbe(TunnelHealthSample sample) => when(anyProbe()).thenAnswer((_) async => sample);

  Future<void> anyReport() => reporter.report(
    sessionId: anyNamed('sessionId'),
    hash: anyNamed('hash'),
    destinationCountry: anyNamed('destinationCountry'),
    trigger: anyNamed('trigger'),
  );

  setUp(() {
    authenticated = true;
    probe = MockTunnelHealthProbe();
    reporter = MockTunnelHealthReporter();
    config = MockRemoteConfigStore();
    analytics = MockAnalyticsStore();
    vpnStore = MockVpnStore();
    protocolStore = MockVpnProtocolStore();
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    now = DateTime.utc(2026, 10, 6, 12);

    when(config.tunnelHealthConfig)
        .thenReturn(const TunnelHealthConfig(enabled: true, minBackgroundSeconds: 60));

    when(vpnStore.isConnected).thenReturn(true);
    when(vpnStore.connectedIpPoolCount).thenReturn(5);
    when(vpnStore.vpnConnection).thenReturn(
      const VpnConnection(
        connectionIP: '10.0.0.1',
        location: location,
        sessionId: 'sess-1',
        hash: 'hash-abc',
      ),
    );
    when(vpnStore.tunnelStatistics()).thenAnswer((_) async => null);
    stubProbe(healthy);
    when(anyReport()).thenAnswer((_) async {});
  });

  TunnelHealthStore build({void Function(VoidCallback)? schedule}) {
    final store = TunnelHealthStore(
      probe,
      reporter,
      vpnStore,
      protocolStore,
      config,
      analytics,
      Talker(),
      () => authenticated,
      clock: () => now,
      confirmDelay: Duration.zero,
      // Run inline: a plain test() never pumps a frame.
      schedule: schedule ?? (callback) => callback(),
    );
    addTearDown(store.dispose);
    return store;
  }

  /// Replays the states Flutter actually emits. `paused` is never delivered
  /// immediately before `resumed`: ServicesBinding expands the gap into
  /// hidden -> inactive -> resumed, one observer callback each.
  Future<void> resumeAfter(TunnelHealthStore store, Duration backgrounded) async {
    store.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(backgrounded);
    store
      ..didChangeAppLifecycleState(AppLifecycleState.hidden)
      ..didChangeAppLifecycleState(AppLifecycleState.inactive)
      ..didChangeAppLifecycleState(AppLifecycleState.resumed);
    await store.pendingCheck;
  }

  group('queued report flush', () {
    test('flushes on construction, the only retry a force quit leaves', () async {
      build();
      await pumpEventQueue();

      verify(reporter.flushPending()).called(1);
    });

    test('does not flush while signed out — every report would be rejected', () async {
      authenticated = false;
      build();
      await pumpEventQueue();

      verifyNever(reporter.flushPending());
    });

    test('a failing flush never escapes into the zone', () async {
      when(reporter.flushPending()).thenThrow(Exception('offline'));

      expect(build, returnsNormally);
      await pumpEventQueue();
    });
  });

  group('trigger', () {
    test('a check cancelled by a momentary inactive is still owed', () async {
      // The shade pulled down between the resume and its frame bumps the
      // generation; the resume that follows is far too short to earn another.
      // resumeAfter is unusable here — it awaits a callback we hold back.
      stubProbe(healthy);
      final queued = <VoidCallback>[];
      final store = build(schedule: queued.add);
      void lifecycle(List<AppLifecycleState> states) =>
          states.forEach(store.didChangeAppLifecycleState);
      void runQueued() {
        final pending = [...queued];
        queued.clear();
        for (final callback in pending) {
          callback();
        }
      }

      lifecycle([AppLifecycleState.paused]);
      now = now.add(const Duration(minutes: 10));
      lifecycle([
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
        // The shade, before the earned check's frame ever paints.
        AppLifecycleState.inactive,
      ]);
      runQueued();
      verifyNever(anyProbe());

      now = now.add(const Duration(seconds: 2));
      lifecycle([AppLifecycleState.resumed]);
      runQueued();
      await store.pendingCheck;

      verify(anyProbe()).called(1);
    });

    test('probes on resume after the minimum background duration', () async {
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      verify(anyProbe()).called(1);
    });

    test('does not probe when backgrounded for less than the minimum', () async {
      final store = build();
      await resumeAfter(store, const Duration(seconds: 10));

      verifyNever(anyProbe());
    });

    test('does not probe when the kill switch is off', () async {
      when(config.tunnelHealthConfig).thenReturn(const TunnelHealthConfig());
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      verifyNever(anyProbe());
    });

    test('does not probe while signed out', () async {
      // The store is constructed at startup, so the observer is live on the
      // login screen. Probing there is pointless, and flushing would drain the
      // queue only to have every report rejected as unauthenticated.
      authenticated = false;
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      verifyNever(anyProbe());
    });

    test('a callback queued before backgrounding is dropped, not run late', () async {
      // Backgrounding cannot cancel a queued post-frame callback and no frame
      // paints while away, so it survives to the next resume. Without a
      // generation token it would run then, alongside the fresh one.
      // Driven directly rather than via resumeAfter, which awaits
      // pendingCheck - and nothing completes it while the callback is held.
      final pending = <VoidCallback>[];
      final store = build(schedule: pending.add);

      void lifecycle(AppLifecycleState state) => store.didChangeAppLifecycleState(state);

      lifecycle(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 10));
      lifecycle(AppLifecycleState.hidden);
      lifecycle(AppLifecycleState.inactive);
      lifecycle(AppLifecycleState.resumed);
      expect(pending, hasLength(1));

      lifecycle(AppLifecycleState.paused);

      pending.single();
      await pumpEventQueue();

      verifyNever(anyProbe());
    });

    test('does not probe when the minimum is 0 (disabled)', () async {
      when(config.tunnelHealthConfig)
          .thenReturn(const TunnelHealthConfig(enabled: true, minBackgroundSeconds: 0));
      final store = build();
      await resumeAfter(store, const Duration(hours: 2));

      verifyNever(anyProbe());
    });

    test('probes even when disconnected — the no-network check still applies', () async {
      when(vpnStore.isConnected).thenReturn(false);
      when(vpnStore.vpnConnection).thenReturn(null);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      verify(anyProbe()).called(greaterThanOrEqualTo(1));
    });

    test('does not probe on a resume that was not preceded by a pause', () async {
      final store = build()..didChangeAppLifecycleState(AppLifecycleState.resumed);
      await store.pendingCheck;

      verifyNever(anyProbe());
    });
  });

  group('backgrounded detection', () {
    test('desktop never delivers paused, so inactive starts the clock', () async {
      // What macOS/Windows actually emit when the window loses focus.
      final store = build()..didChangeAppLifecycleState(AppLifecycleState.inactive);
      now = now.add(const Duration(minutes: 10));
      store.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await store.pendingCheck;

      verify(anyProbe()).called(1);
    });

    test('the first non-resumed state wins, so the clock is not restarted', () async {
      // Mobile's real chain: the hidden -> paused hop must not reset it.
      final store = build()..didChangeAppLifecycleState(AppLifecycleState.inactive);
      now = now.add(const Duration(minutes: 10));
      store
        ..didChangeAppLifecycleState(AppLifecycleState.hidden)
        ..didChangeAppLifecycleState(AppLifecycleState.paused)
        ..didChangeAppLifecycleState(AppLifecycleState.resumed);
      await store.pendingCheck;

      verify(anyProbe()).called(1);
    });

    test('a brief interruption is still too short to qualify', () async {
      final store = build()..didChangeAppLifecycleState(AppLifecycleState.inactive);
      now = now.add(const Duration(seconds: 2));
      store.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await store.pendingCheck;

      verifyNever(anyProbe());
    });
  });

  group('verdict', () {
    test('a healthy sample raises nothing', () async {
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 0);
      verifyNever(anyReport());
    });

    test('a confirmed degraded sample bumps the epoch and reports', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 1);
      verify(anyReport()).called(1);
    });

    test('a confirmed degraded sample marks the tunnel as one not to fetch through', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      verify(vpnStore.markTunnelDegraded()).called(1);
    });

    test('a degraded verdict that does not reconfirm stays silent', () async {
      var call = 0;
      when(anyProbe()).thenAnswer((_) async => call++ == 0 ? degraded : healthy);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 0);
      verifyNever(anyReport());
    });

    test('disconnecting during the confirm delay aborts', () async {
      when(anyProbe()).thenAnswer((_) async {
        when(vpnStore.isConnected).thenReturn(false);
        return degraded;
      });
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 0);
      verify(anyProbe()).called(1);
    });

    test('a confirmed no-network verdict bumps the snackbar epoch', () async {
      const offline = TunnelHealthSample(
        tunnelled: (elapsed: null, ip: null, error: 'timeout'),
        direct: (elapsed: null, ip: null, error: 'timeout'),
        bypassVerified: false,
        controlReachable: false,
      );
      stubProbe(offline);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.noNetworkEpoch, 1);
      expect(store.degradationEpoch, 0);
      verifyNever(anyReport());
    });

    test('no-network fires again on every confirmed verdict — it is ungated', () async {
      const offline = TunnelHealthSample(
        tunnelled: (elapsed: null, ip: null, error: 'timeout'),
        direct: (elapsed: null, ip: null, error: 'timeout'),
        bypassVerified: false,
        controlReachable: false,
      );
      stubProbe(offline);
      final store = build();

      await resumeAfter(store, const Duration(minutes: 10));
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.noNetworkEpoch, 2);
    });

    test('an unverified bypass stays silent whatever the timings say', () async {
      when(anyProbe()).thenAnswer(
        (_) async => const TunnelHealthSample(
          tunnelled: (elapsed: null, ip: null, error: 'timeout'),
          direct: (elapsed: Duration(milliseconds: 200), ip: '10.0.0.1', error: null),
          bypassVerified: false,
          controlReachable: true,
        ),
      );
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 0);
    });
  });

  group('analytics parameters', () {
    const offline = TunnelHealthSample(
      tunnelled: (elapsed: null, ip: null, error: 'timeout'),
      direct: (elapsed: null, ip: null, error: 'timeout'),
      bypassVerified: false,
      controlReachable: false,
    );

    Map<String, dynamic> captureParams(AnalyticsEvent event) =>
        verify(analytics.logEvent(event, parameters: captureAnyNamed('parameters'))).captured.single
            as Map<String, dynamic>;

    test('no-network carries the same dimensions as degraded', () async {
      stubProbe(offline);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      final params = captureParams(AnalyticsEvent.tunnelHealthNoNetwork);
      expect(params['protocol'], 'wireguard');
      expect(params['ip_type'], 'datacenter');
      expect(params['verdict'], 'noNetwork');
      expect(params['connected'], isTrue);
      expect(params['control_reachable'], isFalse);
    });

    test('an unconfirmed verdict records what the confirming probe saw', () async {
      var call = 0;
      when(anyProbe()).thenAnswer((_) async => call++ == 0 ? degraded : healthy);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      final params = captureParams(AnalyticsEvent.tunnelHealthSuppressed);
      expect(params['reason'], 'unconfirmed');
      // Without this, a recovery and an inconclusive confirm are the same row.
      expect(params['confirm_verdict'], 'healthy');
    });

    test('a first-probe suppression carries no confirming verdict', () async {
      stubProbe(
        const TunnelHealthSample(
          tunnelled: (elapsed: null, ip: null, error: 'timeout'),
          direct: (elapsed: Duration(milliseconds: 200), ip: '203.0.113.9', error: null),
          bypassVerified: false,
          controlReachable: true,
        ),
      );
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      final params = captureParams(AnalyticsEvent.tunnelHealthSuppressed);
      expect(params['reason'], 'bypassUnavailable');
      expect(params.containsKey('confirm_verdict'), isFalse);
      // Suppressed checks outnumber confirmed ones, so they need the same
      // dimensions or the biggest bucket cannot be sliced at all.
      expect(params['protocol'], 'wireguard');
      expect(params['ip_type'], 'datacenter');
    });

    // An unreadable counter pair is what forces the degraded verdict, so the
    // two have to be told apart in the data.
    test('stats_read is false when the platform counters were unavailable', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(captureParams(AnalyticsEvent.tunnelHealthDegraded)['stats_outcome'], 'null');
    });

    test('stats_outcome names a throwing read separately from an empty one', () async {
      when(vpnStore.tunnelStatistics()).thenThrow(Exception('platform channel down'));
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(captureParams(AnalyticsEvent.tunnelHealthDegraded)['stats_outcome'], 'error');
    });

    test('stats_outcome is ok when they were read', () async {
      when(vpnStore.tunnelStatistics()).thenAnswer(
        (_) async => TunnelStats(totalDownload: 10, totalUpload: 10, latestHandshake: now),
      );
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      final params = captureParams(AnalyticsEvent.tunnelHealthDegraded);
      expect(params['stats_outcome'], 'ok');
      expect(params['handshake_age_s'], 0);
    });

    // Matching a prompt to its verdict on timestamp breaks when the dialog
    // waits in the queue, so all three events carry the same id instead.
    test('the verdict and the prompt it raises share a prompt_id', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      final degradedParams = captureParams(AnalyticsEvent.tunnelHealthDegraded);
      store
        ..onDialogShown(promptId: 1)
        ..onAction(refreshed: true, promptId: 1);

      expect(degradedParams['prompt_id'], 1);
      expect(captureParams(AnalyticsEvent.tunnelHealthDialogShown)['prompt_id'], 1);
      expect(captureParams(AnalyticsEvent.tunnelHealthAction)['prompt_id'], 1);
    });

    // The epoch advances when a later resume diagnoses a replacement session,
    // which can happen while an earlier dialog is still open. Its events must
    // stay joined to the verdict that raised them, not to the newest one.
    test('the prompt events use the id captured when the prompt was queued', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      store
        ..degradationEpoch = 7
        ..onDialogShown(promptId: 1)
        ..onAction(refreshed: false, promptId: 1);

      expect(captureParams(AnalyticsEvent.tunnelHealthDialogShown)['prompt_id'], 1);
      expect(captureParams(AnalyticsEvent.tunnelHealthAction)['prompt_id'], 1);
    });

    // A second verdict for a session already claimed raises no prompt, so
    // tagging it would point at a dialog that never describes it.
    test('a verdict that raises no prompt carries no prompt_id', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));
      clearInteractions(analytics);
      await resumeAfter(store, const Duration(minutes: 10));

      final params = captureParams(AnalyticsEvent.tunnelHealthDegraded);
      expect(params.containsKey('prompt_id'), isFalse);
    });

    // A prompt with no action to offer would otherwise look like a user who
    // was offered a refresh and declined it.
    test('the dialog event records whether a refresh was offered', () async {
      when(vpnStore.connectedIpPoolCount).thenReturn(1);
      build().onDialogShown(promptId: 1);

      final params = captureParams(AnalyticsEvent.tunnelHealthDialogShown);
      expect(params['can_refresh'], isFalse);
    });
  });

  group('refresh availability', () {
    test('an unknown pool size still offers a refresh', () {
      when(vpnStore.connectedIpPoolCount).thenReturn(0);

      expect(build().canRefreshIp, isTrue);
    });

    test('a pool of exactly one does not', () {
      when(vpnStore.connectedIpPoolCount).thenReturn(1);

      expect(build().canRefreshIp, isFalse);
    });

    test('a larger pool does', () {
      when(vpnStore.connectedIpPoolCount).thenReturn(5);

      expect(build().canRefreshIp, isTrue);
    });
  });

  group('stats corroboration', () {
    test('a tunnel that moved data both ways vetoes the hard case', () async {
      stubProbe(degraded);
      var reads = 0;
      when(vpnStore.tunnelStatistics()).thenAnswer((_) async {
        reads++;
        return TunnelStats(totalDownload: reads * 100000, totalUpload: reads * 100000);
      });
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 0);
    });

    test('a stats read that throws leaves the verdict untouched', () async {
      stubProbe(degraded);
      when(vpnStore.tunnelStatistics()).thenThrow(Exception('no plugin'));
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 1);
    });
  });

  group('gating', () {
    test('reports the session fields the backend keys on, triggered as auto', () async {
      stubProbe(degraded);
      final store = build();

      await resumeAfter(store, const Duration(minutes: 10));

      final call = verify(
        reporter.report(
          sessionId: captureAnyNamed('sessionId'),
          hash: captureAnyNamed('hash'),
          destinationCountry: captureAnyNamed('destinationCountry'),
          trigger: captureAnyNamed('trigger'),
        ),
      )..called(1);

      expect(call.captured, ['sess-1', 'hash-abc', 'de', TunnelHealthTrigger.auto]);
    });

    test('reports a session only once across several degraded resumes', () async {
      stubProbe(degraded);
      final store = build();

      await resumeAfter(store, const Duration(minutes: 10));
      await resumeAfter(store, const Duration(minutes: 10));

      verify(anyReport()).called(1);
    });

    test('reports again once the session id changes', () async {
      stubProbe(degraded);
      final store = build();

      await resumeAfter(store, const Duration(minutes: 10));
      when(vpnStore.vpnConnection).thenReturn(
        const VpnConnection(connectionIP: '10.0.0.2', location: location, sessionId: 'sess-2'),
      );
      await resumeAfter(store, const Duration(minutes: 10));

      verify(anyReport()).called(2);
    });

    test('skips the report when there is no session id but still prompts', () async {
      stubProbe(degraded);
      when(vpnStore.vpnConnection)
          .thenReturn(const VpnConnection(connectionIP: '10.0.0.1', location: location));
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      verifyNever(anyReport());
      expect(store.degradationEpoch, 1);
    });

    test('does not bump the epoch twice for one session once shown', () async {
      stubProbe(degraded);
      final store = build();

      await resumeAfter(store, const Duration(minutes: 10));
      store.onDialogShown(promptId: 1);
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 1);
    });

    test('claims the session when the prompt is queued, not when it opens', () async {
      // The view can be holding the first prompt behind another dialog, so a
      // gate that waited for onDialogShown would queue a second one.
      stubProbe(degraded);
      final store = build();

      await resumeAfter(store, const Duration(minutes: 10));
      await resumeAfter(store, const Duration(minutes: 10));

      expect(store.degradationEpoch, 1);
    });
  });

  group('lifecycle', () {
    test('dispose removes the observer and clears the session sets', () async {
      stubProbe(degraded);
      final store = build();
      await resumeAfter(store, const Duration(minutes: 10));

      store.dispose();
      // Counted from here: a confirmed verdict already probed twice above.
      clearInteractions(probe);
      await resumeAfter(store, const Duration(minutes: 10));

      verifyNever(anyProbe());
    });
  });
}
