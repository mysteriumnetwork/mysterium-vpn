import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:openvpn_dart/openvpn_dart.dart';

import '../support/mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockRemoteConfigStore remoteConfig;
  late MockVpnProtocolStore protocolStore;
  late MockAuthSessionStore authSession;
  late MockAnalyticsStore analytics;
  late UdpBlockedSuggestionStore store;

  setUp(() {
    remoteConfig = MockRemoteConfigStore();
    protocolStore = MockVpnProtocolStore();
    authSession = MockAuthSessionStore();
    analytics = MockAnalyticsStore();

    when(remoteConfig.shouldCheckUdp).thenReturn(true);
    when(protocolStore.isProtocolPickerAvailable).thenReturn(true);
    when(protocolStore.availableProtocols).thenReturn(ProtocolType.values);
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    when(authSession.isAuthenticated).thenReturn(true);

    store = UdpBlockedSuggestionStore(remoteConfig, protocolStore, authSession, analytics);
  });

  group('shouldRunCheck', () {
    test('is true on WireGuard when the remote flag allows it', () {
      expect(store.shouldRunCheck, true);
    });

    test('is false off WireGuard, where the result is not actionable', () {
      for (final protocol in [ProtocolType.openvpn, ProtocolType.vless]) {
        when(protocolStore.protocol).thenReturn(protocol);

        expect(store.shouldRunCheck, false, reason: protocol.name);
      }
    });

    test('is false when shouldCheckUdp is off', () {
      when(remoteConfig.shouldCheckUdp).thenReturn(false);

      expect(store.shouldRunCheck, false);
    });
  });

  /// The picker with VLESS turned off by its flag.
  void turnVlessOff() =>
      when(protocolStore.availableProtocols)
          .thenReturn([ProtocolType.wireguard, ProtocolType.openvpn]);

  group('fallbackProtocol', () {
    test('is VLESS when the picker offers it and the session is authenticated', () {
      expect(store.fallbackProtocol, ProtocolType.vless);
    });

    test('is OpenVPN when VLESS is turned off', () {
      turnVlessOff();

      expect(store.fallbackProtocol, ProtocolType.openvpn);
    });

    test('is null when the protocol picker is not available', () {
      when(protocolStore.isProtocolPickerAvailable).thenReturn(false);

      expect(store.fallbackProtocol, isNull);
    });

    test('is null when unauthenticated', () {
      when(authSession.isAuthenticated).thenReturn(false);

      expect(store.fallbackProtocol, isNull);
    });
  });

  group('onUdpBlocked', () {
    test('raises the suggestion and logs detection plus the fallback trigger', () {
      store.onUdpBlocked('timeout');

      expect(store.suggestionEpoch, 1);
      verify(
        analytics.logEvent(
          AnalyticsEvent.udpBlocked,
          parameters: {'error': 'timeout', 'suggested': true},
        ),
      ).called(1);
      verify(
        analytics.logEvent(
          AnalyticsEvent.dpiProtocolFallbackTriggered,
          parameters: {'error': 'timeout', 'from_protocol': 'wireguard'},
        ),
      ).called(1);
    });

    test('logs detection but never the trigger when there is nothing to offer', () {
      when(protocolStore.isProtocolPickerAvailable).thenReturn(false);

      store.onUdpBlocked('timeout');

      expect(store.suggestionEpoch, 0);
      verify(
        analytics.logEvent(
          AnalyticsEvent.udpBlocked,
          parameters: {'error': 'timeout', 'suggested': false},
        ),
      ).called(1);
      verifyNever(
        analytics.logEvent(
          AnalyticsEvent.dpiProtocolFallbackTriggered,
          parameters: anyNamed('parameters'),
        ),
      );
    });

    /// What the plugin throws when its platform side fails with [code].
    Future<Object> openVpnInitError(String code) async {
      const channel = MethodChannel('id.mysteriumvpn.openvpn_flutter/vpncontrol');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: code));
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      try {
        await OpenVPNDart().initialize();
      } catch (e) {
        return e;
      }
      fail('initialize did not throw');
    }

    test('stops offering OpenVPN once it has no TAP driver to run on', () async {
      turnVlessOff();
      final error = await openVpnInitError('TAP_DRIVER_REQUIRED');

      store
        ..onFallbackError(error, protocol: ProtocolType.openvpn)
        ..onUdpBlocked('timeout');

      expect(store.suggestionEpoch, 0);
      verify(
        analytics.logEvent(
          AnalyticsEvent.udpBlocked,
          parameters: {'error': 'timeout', 'suggested': false},
        ),
      ).called(1);
    });

    test('keeps offering VLESS when OpenVPN has no TAP driver', () async {
      store
        ..onOpenVpnError(await openVpnInitError('TAP_DRIVER_REQUIRED'))
        ..onUdpBlocked('timeout');

      expect(store.fallbackProtocol, ProtocolType.vless);
      expect(store.suggestionEpoch, 1);
    });

    test('keeps offering after a switch that ran but did not reconnect', () {
      store
        ..onFallbackOutcome(ProtocolSwitchOutcome.notReconnected, protocol: ProtocolType.vless)
        ..onUdpBlocked('timeout');

      expect(store.suggestionEpoch, 1);
    });

    test('keeps offering after an error that may not come back', () async {
      final errors = [
        TimeoutException('openvpn did not start'),
        PlatformException(code: 'DISCONNECT'),
        Exception('db write failed'),
        await openVpnInitError('OPENVPN_NOT_FOUND'),
      ];
      turnVlessOff();
      for (final (index, error) in errors.indexed) {
        store
          ..onFallbackError(error, protocol: ProtocolType.openvpn)
          ..onUdpBlocked('timeout');

        expect(store.suggestionEpoch, index + 1, reason: '$error');
      }
    });
  });

  group('funnel events', () {
    test('onDialogShown logs the dialog-shown event', () {
      store.onDialogShown();

      verify(analytics.logEvent(AnalyticsEvent.dpiProtocolFallbackDialogShown)).called(1);
    });

    test('onDecision logs accepted or declined', () {
      store.onDecision(accepted: true);
      verify(analytics.logEvent(AnalyticsEvent.dpiProtocolFallbackAccepted)).called(1);

      store.onDecision(accepted: false);
      verify(analytics.logEvent(AnalyticsEvent.dpiProtocolFallbackDeclined)).called(1);
    });

    test('onFallbackOutcome logs success only when the reconnect landed', () {
      store.onFallbackOutcome(ProtocolSwitchOutcome.switched, protocol: ProtocolType.vless);

      verify(
        analytics.logEvent(
          AnalyticsEvent.dpiProtocolFallbackSucceeded,
          parameters: {'protocol': 'vless', 'reconnected': true},
        ),
      ).called(1);
    });

    test('onFallbackOutcome logs a failure when the reconnect did not land', () {
      store.onFallbackOutcome(ProtocolSwitchOutcome.notReconnected, protocol: ProtocolType.vless);

      verify(
        analytics.logEvent(
          AnalyticsEvent.dpiProtocolFallbackFailed,
          parameters: {'protocol': 'vless', 'reconnected': false},
        ),
      ).called(1);
    });

    test('onFallbackOutcome logs nothing for a switch that ended on another protocol', () {
      store.onFallbackOutcome(ProtocolSwitchOutcome.superseded, protocol: ProtocolType.vless);

      verifyNever(analytics.logEvent(any, parameters: anyNamed('parameters')));
    });

    test('onFallbackError logs a failure carrying the error and the protocol tried', () {
      store.onFallbackError(Exception('boom'), protocol: ProtocolType.openvpn);

      verify(
        analytics.logEvent(
          AnalyticsEvent.dpiProtocolFallbackFailed,
          parameters: {'protocol': 'openvpn', 'reconnected': false, 'error': 'Exception: boom'},
        ),
      ).called(1);
    });
  });

  test('every detection advances the epoch, so none is ever swallowed', () {
    store.onUdpBlocked('timeout');
    expect(store.suggestionEpoch, 1);

    // The view may not have consumed the first one — e.g. Home was unmounted.
    // A flag would already be `true` here and produce no observable change.
    store.onUdpBlocked('timeout again');

    expect(store.suggestionEpoch, 2);
  });
}
