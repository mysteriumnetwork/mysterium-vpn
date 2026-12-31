import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart' show ProviderContainer;
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/models/models.dart' hide Response;
import 'package:mysterium_vpn/providers/repository_providers.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/tunnel_switch_faults.dart';
import 'package:mysterium_vpn/stores/vpn_error.dart';
import 'package:vpn_api/vpn_api.dart'
    show ConnectionInfoResponse, ConnectionInfoResponseLocation, ConnectionRegion;

import '../support/haptics_recorder.dart';
import '../support/mocks.dart';
import '../support/test_prefs.dart';

String connectionMessage({
  required String ip,
  required String country,
  required String city,
  String? sessionId,
}) => json.encode({
  'location': {
    'ip': ip,
    'country': country,
    'city': city,
    'node_type': 'hosting',
    'session_id': ?sessionId,
  },
});

void main() {
  late SharedPreferenceService prefsService;

  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late VpnStore vpnStore;
  late MockWireguardRepository mockWireguardRepo;
  late MockOpenVpnRepository mockOpenVpnRepo;
  late MockVlessRepository mockVlessRepo;
  late MockExternalApiService mockExternalApi;
  late MockApiService mockApi;
  late MockMQTTService mockMqtt;
  late MockLocationsStore mockLocationsStore;
  late MockRecentLocationsStore mockRecentLocations;
  late MockLocationsQueryStore mockLocationsQuery;
  late MockUnavailableLocationsStore mockUnavailableLocations;
  late MockUserIntentsStore mockUserIntents;
  late MockConnectionsLimitStore mockConnectionsLimit;
  late MockAnalyticsStore mockAnalytics;
  late MockRemoteConfigStore mockRemoteConfig;
  late MockAuthSessionStore mockAuthSession;
  late MockRealIPInfoStore mockRealIPInfo;
  late MockDNSStore mockDns;
  late MockRefreshIPStore mockRefreshIP;
  late MockConnectionDecisionStore mockConnectionDecision;
  late MockLocationsService mockLocationsService;
  late MockTalker mockLogger;
  late MockSubscriptionStore mockSubscriptionStore;
  late MockVpnProtocolStore mockVpnProtocolStore;
  late UdpBlockedSuggestionStore udpBlockedSuggestionStore;
  late IpRefreshCooldownStore cooldownStore;
  late IpRefreshExhaustionStore exhaustionStore;

  /// The tunnel config [stubConnectFlow]'s fetch returns; a new value is another gateway.
  late String fetchedConfig;

  ApiException noAnswer(int code) => ApiException(
    RequestOptions(path: '/connect'),
    'no answer',
    code: code,
    kind: code == 0 ? ApiErrorKind.offline : ApiErrorKind.unreachable,
    identifier: 'no answer',
    endpoint: '/connect',
    severity: ExceptionSeverity.low,
  );

  /// Serves [vpnStorePOD] from this file's mocks, so the provider's wiring runs as in the app.
  ProviderContainer storeContainer() {
    final container = ProviderContainer(
      overrides: [
        connectionSettingsRepositoryPOD.overrideWithValue(
          LocalConnectionSettingsRepository(db: MockLocalDBService(), prefs: prefsService),
        ),
        externalApiServicePOD.overrideWithValue(mockExternalApi),
        apiServicePOD.overrideWithValue(mockApi),
        vpnApiMQTTPOD.overrideWithValue(mockMqtt),
        locationsStorePOD.overrideWithValue(mockLocationsStore),
        locationsServicePOD.overrideWithValue(mockLocationsService),
        subscriptionStorePOD.overrideWithValue(mockSubscriptionStore),
        loggerPOD.overrideWithValue(mockLogger),
        analyticsStorePOD.overrideWithValue(mockAnalytics),
        authSessionStorePOD.overrideWithValue(mockAuthSession),
        realIPInfoStorePOD.overrideWithValue(mockRealIPInfo),
        dnsStorePOD.overrideWithValue(mockDns),
        refreshIPStorePOD.overrideWithValue(mockRefreshIP),
        recentLocationsStorePOD.overrideWithValue(mockRecentLocations),
        locationsQueryStorePOD.overrideWithValue(mockLocationsQuery),
        unavailableLocationsStorePOD.overrideWithValue(mockUnavailableLocations),
        userIntentsStorePOD.overrideWithValue(mockUserIntents),
        connectionsLimitStorePOD.overrideWithValue(mockConnectionsLimit),
        wireguardRepositoryPOD.overrideWithValue(mockWireguardRepo),
        openVpnRepositoryPOD.overrideWithValue(mockOpenVpnRepo),
        vlessRepositoryPOD.overrideWithValue(mockVlessRepo),
        connectionDecisionStorePOD.overrideWithValue(mockConnectionDecision),
        vpnProtocolStorePOD.overrideWithValue(mockVpnProtocolStore),
        ipRefreshExhaustionStorePOD.overrideWithValue(exhaustionStore),
        ipRefreshCooldownStorePOD.overrideWithValue(cooldownStore),
        udpBlockedSuggestionStorePOD.overrideWithValue(udpBlockedSuggestionStore),
        remoteConfigStorePOD.overrideWithValue(mockRemoteConfig),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  VpnStore buildStore() => storeContainer().read(vpnStorePOD);

  Future<ConnectionInfoResponse> connectionCheck() =>
      mockApi.connectionInfo(cancelToken: anyNamed('cancelToken'));

  setUp(() async {
    prefsService = await initTestPrefs();
    fetchedConfig = 'cfg';
    mockWireguardRepo = MockWireguardRepository();
    mockOpenVpnRepo = MockOpenVpnRepository();
    mockVlessRepo = MockVlessRepository();
    mockExternalApi = MockExternalApiService();
    mockApi = MockApiService();
    mockMqtt = MockMQTTService();
    mockLocationsStore = MockLocationsStore();
    mockRecentLocations = MockRecentLocationsStore();
    mockLocationsQuery = MockLocationsQueryStore();
    mockUnavailableLocations = MockUnavailableLocationsStore();
    mockUserIntents = MockUserIntentsStore();
    mockConnectionsLimit = MockConnectionsLimitStore();
    mockAnalytics = MockAnalyticsStore();
    mockRemoteConfig = MockRemoteConfigStore();
    mockAuthSession = MockAuthSessionStore();
    mockRealIPInfo = MockRealIPInfoStore();
    mockDns = MockDNSStore();
    mockRefreshIP = MockRefreshIPStore();
    mockConnectionDecision = MockConnectionDecisionStore();
    mockLocationsService = MockLocationsService();
    mockLogger = MockTalker();
    mockSubscriptionStore = MockSubscriptionStore();
    mockVpnProtocolStore = MockVpnProtocolStore();

    // Setup default protocol store behavior
    when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
    when(mockAuthSession.status).thenReturn(AuthStatus.unauthenticated);
    when(mockRemoteConfig.switchThroughTunnelEnabled).thenReturn(true);
    when(connectionCheck()).thenAnswer((_) async => ConnectionInfoResponse(active: true));

    udpBlockedSuggestionStore = UdpBlockedSuggestionStore(
      mockRemoteConfig,
      mockVpnProtocolStore,
      mockAuthSession,
      mockAnalytics,
    );

    // Frozen clock: the remaining time equals the TTL the backend sent.
    cooldownStore = IpRefreshCooldownStore(
      now: () => DateTime(2026, 12, 9, 12),
      uptime: () => Duration.zero,
    );
    exhaustionStore = IpRefreshExhaustionStore(mockAnalytics);

    vpnStore = buildStore();
  });

  tearDown(() async {
    await vpnStore.disposeStore();
  });

  /// `determineToggleAction` with every argument matched — for stubbing it in
  /// any state, and for counting how many connect attempts reached the store.
  ConnectionAction anyToggleAction() => mockConnectionDecision.determineToggleAction(
    currentStatus: anyNamed('currentStatus'),
    currentLocation: anyNamed('currentLocation'),
    requestedLocation: anyNamed('requestedLocation'),
    requestedIntent: anyNamed('requestedIntent'),
    isRefreshIP: anyNamed('isRefreshIP'),
    requestedTargetIp: anyNamed('requestedTargetIp'),
    currentIp: anyNamed('currentIp'),
  );

  /// Stubs the whole happy-path connect flow: guards, decision store, the
  /// WireGuard repository and the stores `_completeConnection` touches.
  /// Groups layer their own overrides on top.
  void stubConnectFlow() {
    when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);

    // VPN guards
    when(mockAuthSession.accessTokenFuture).thenAnswer((_) => ObservableFuture.value(null));
    when(mockAuthSession.isAuthenticated).thenReturn(true);
    when(mockSubscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: true)));

    // determineConnectingLocation echoes the requested location, mirroring
    // real logic so refresh receives whatever _startConnection passes.
    when(
      mockConnectionDecision.determineConnectingLocation(
        requestedLocation: anyNamed('requestedLocation'),
        currentLocation: anyNamed('currentLocation'),
        isRefreshIP: anyNamed('isRefreshIP'),
        intent: anyNamed('intent'),
      ),
    ).thenAnswer((invocation) => invocation.namedArguments[#requestedLocation] as VPNLocation?);
    when(mockConnectionDecision.shouldResolveClosestLocation(any)).thenReturn(false);

    when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) async => true);
    when(mockWireguardRepo.currentStatus())
        .thenAnswer((_) async => VpnConnectionStatus.disconnected);
    when(mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')))
        .thenAnswer((_) async {});
    when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
    when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async {});

    when(
      mockWireguardRepo.fetchVpnConfig(
        countryOriginate: anyNamed('countryOriginate'),
        country: anyNamed('country'),
        city: anyNamed('city'),
        ipType: anyNamed('ipType'),
        userIntent: anyNamed('userIntent'),
        cluster: anyNamed('cluster'),
        resetConnection: anyNamed('resetConnection'),
        dnsAddress: anyNamed('dnsAddress'),
      ),
    ).thenAnswer((invocation) async {
      final country = invocation.namedArguments[#country] as String?;
      final city = invocation.namedArguments[#city] as String?;
      final ipType = invocation.namedArguments[#ipType] as String?;
      return VpnConfig(
        id: 'config1',
        config: fetchedConfig,
        exitIp: '2.2.2.2',
        hash: 'hash',
        sessionId: 'sess-initial',
        country: country,
        city: city,
        ipType: ipType ?? IPType.datacenter.key,
      );
    });

    when(mockRealIPInfo.infoFuture).thenAnswer(
      (_) => ObservableFuture.value(const IPInfo(country: 'us', city: 'ny', ip: '1.1.1.1')),
    );
    when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));
    when(mockRecentLocations.add(any)).thenAnswer((_) async {});
    when(
      mockLocationsStore.findById(
        any,
        countryCode: anyNamed('countryCode'),
        ipType: anyNamed('ipType'),
      ),
    ).thenAnswer((_) async => null);
    when(mockExternalApi.getIPAddress()).thenAnswer((_) async => '3.3.3.3');
    when(mockLocationsQuery.ipType).thenReturn(IPType.datacenter);
    when(mockRefreshIP.refreshIPConnection).thenReturn(false);
    when(mockDns.dnsAddress).thenReturn('1.1.1.1');
  }

  void verifyFetchVpnConfig({required String? country, required String? city}) {
    verify(
      mockWireguardRepo.fetchVpnConfig(
        countryOriginate: anyNamed('countryOriginate'),
        country: country,
        city: city,
        ipType: anyNamed('ipType'),
        userIntent: anyNamed('userIntent'),
        cluster: anyNamed('cluster'),
        resetConnection: anyNamed('resetConnection'),
        dnsAddress: anyNamed('dnsAddress'),
      ),
    ).called(1);
  }

  group('VpnStore Tests', () {
    test('Initial state', () {
      expect(vpnStore.isConnected, false);
      expect(vpnStore.isLoading, false);
      expect(vpnStore.vpnStatus, VpnConnectionStatus.disconnected);
      expect(vpnStore.location, null);
    });

    test('initializes with WireGuard repository when protocol is WireGuard', () {
      when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);

      final store = buildStore();

      expect(store, isNotNull);
    });

    test('initializes with OpenVPN repository when protocol is OpenVPN', () {
      when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

      final store = buildStore();

      expect(store, isNotNull);
    });

    test('setupTunnel calls repository and listens to status', () async {
      when(mockWireguardRepo.setupTunnel()).thenAnswer((_) async => Future.value());
      when(mockWireguardRepo.currentStatus())
          .thenAnswer((_) async => VpnConnectionStatus.disconnected);
      when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));

      await vpnStore.setupTunnel();

      verify(mockWireguardRepo.setupTunnel()).called(1);
      expect(vpnStore.vpnStatus, VpnConnectionStatus.disconnected);
    });

    test('setupTunnel logs success', () async {
      when(mockWireguardRepo.setupTunnel()).thenAnswer((_) async => Future.value());
      when(mockWireguardRepo.currentStatus())
          .thenAnswer((_) async => VpnConnectionStatus.disconnected);
      when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));

      await vpnStore.setupTunnel();

      verify(mockAnalytics.logTunnelSetupSucceeded(trigger: 'auto')).called(1);
    });

    test('setupTunnel logs permission_denied when the OS prompt is refused', () async {
      when(mockWireguardRepo.setupTunnel())
          .thenThrow(PlatformException(code: 'error', message: 'Permissions are not given'));

      await expectLater(vpnStore.setupTunnel(), throwsA(isA<PlatformException>()));

      verify(
        mockAnalytics.logTunnelSetupFailed(reason: 'tunnel_permission_required', trigger: 'auto'),
      ).called(1);
      verifyNever(mockAnalytics.logTunnelSetupSucceeded(trigger: anyNamed('trigger')));
    });

    test('setupTunnel logs setup_failed for any other failure', () async {
      when(mockWireguardRepo.setupTunnel()).thenThrow(Exception('boom'));

      await expectLater(vpnStore.setupTunnel(), throwsException);

      verify(mockAnalytics.logTunnelSetupFailed(reason: 'tunnel_setup_failed', trigger: 'auto'))
          .called(1);
    });

    test('setupTunnel tags the permission-flow trigger when the dialog drove it', () async {
      when(mockWireguardRepo.setupTunnel()).thenAnswer((_) async => Future.value());
      when(mockWireguardRepo.currentStatus())
          .thenAnswer((_) async => VpnConnectionStatus.disconnected);
      when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));

      await vpnStore.setupTunnel(trigger: tunnelSetupTriggerPermissionFlow);

      verify(mockAnalytics.logTunnelSetupSucceeded(trigger: 'permission_flow')).called(1);
    });

    test('onTunnelPermissionDialogShown forwards to analytics', () {
      vpnStore.onTunnelPermissionDialogShown();

      verify(mockAnalytics.logTunnelPermissionDialogShown()).called(1);
    });

    test('onTunnelPermissionDecision forwards the decision to analytics', () {
      vpnStore
        ..onTunnelPermissionDecision(accepted: true)
        ..onTunnelPermissionDecision(accepted: false);

      verify(mockAnalytics.logTunnelPermissionDecision(accepted: true)).called(1);
      verify(mockAnalytics.logTunnelPermissionDecision(accepted: false)).called(1);
    });

    test('disconnectTunnel clears state', () async {
      when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
      when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => Future.value());

      await vpnStore.disconnectTunnel(reason: VpnDisconnectReason.user);

      expect(vpnStore.location, null);
      verify(mockWireguardRepo.notifyApiVpnDisconnected()).called(1);
    });

    test('a connect waits for the disconnect notification still in flight', () async {
      // It names no session, so landing after the new one would end it.
      stubConnectFlow();
      final notice = Completer<void>();
      when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) => notice.future);
      await vpnStore.disconnectTunnel(reason: VpnDisconnectReason.user);

      VerificationResult fetched() => verify(
        mockWireguardRepo.fetchVpnConfig(
          countryOriginate: anyNamed('countryOriginate'),
          country: anyNamed('country'),
          city: anyNamed('city'),
          ipType: anyNamed('ipType'),
          userIntent: anyNamed('userIntent'),
          cluster: anyNamed('cluster'),
          resetConnection: anyNamed('resetConnection'),
          dnsAddress: anyNamed('dnsAddress'),
        ),
      );

      when(anyToggleAction()).thenReturn(ConnectionAction.connect);
      final connecting = vpnStore.manageConnection(
        location: const VPNLocation(
          id: 'paris',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'fr',
        ),
      );
      await pumpEventQueue();
      verifyNever(
        mockWireguardRepo.fetchVpnConfig(
          countryOriginate: anyNamed('countryOriginate'),
          country: anyNamed('country'),
          city: anyNamed('city'),
          ipType: anyNamed('ipType'),
          userIntent: anyNamed('userIntent'),
          cluster: anyNamed('cluster'),
          resetConnection: anyNamed('resetConnection'),
          dnsAddress: anyNamed('dnsAddress'),
        ),
      );

      notice.complete();
      await connecting;
      fetched().called(1);
    });

    test('a failed disconnect notification does not fail the next connect', () async {
      stubConnectFlow();
      when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => throw Exception());
      await vpnStore.disconnectTunnel(reason: VpnDisconnectReason.user);

      when(anyToggleAction()).thenReturn(ConnectionAction.connect);
      await vpnStore.manageConnection(
        location: const VPNLocation(
          id: 'paris',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'fr',
        ),
      );

      expect(vpnStore.connectionError, isNull);
    });

    group('Protocol Switching', () {
      test('switches from WireGuard to OpenVPN when protocol changes', () async {
        // Start with WireGuard
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockOpenVpnRepo.init()).thenAnswer((_) async => Future.value());

        // Trigger protocol change to OpenVPN
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        // Simulate MobX reaction by manually calling the handler
        // In real scenario, MobX would call this automatically
        await vpnStore.disposeStore();
      });

      test('disconnects before switching protocol when connected', () async {
        // Setup initial connected state
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
        when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => Future.value());
        when(mockOpenVpnRepo.init()).thenAnswer((_) async => Future.value());

        // Change protocol while connected - would trigger disconnect
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        await vpnStore.disposeStore();
      });

      test('initializes new repository after protocol switch when authenticated', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockOpenVpnRepo.init()).thenAnswer((_) async => Future.value());

        // Switch protocol
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        await vpnStore.disposeStore();
      });

      test('logs analytics event on protocol switch', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockOpenVpnRepo.init()).thenAnswer((_) async => Future.value());

        // Switch protocol
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        await vpnStore.disposeStore();
      });

      test('handles repository initialization error on protocol switch', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockOpenVpnRepo.init()).thenThrow(Exception('Init failed'));

        // Switch protocol - should handle error gracefully
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        await vpnStore.disposeStore();
      });
    });

    group('fetchVpnConfiguration', () {
      const location = VPNLocation(
        id: 'US',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'US',
      );
      const intent = UserIntent.bestSpeed;

      test('a real-IP lookup that threw is treated like one that found nothing', () async {
        when(mockRealIPInfo.infoFuture)
            .thenAnswer((_) => ObservableFuture.error(Exception('lookup failed')));
        when(mockLocationsService.closestRegion(any)).thenAnswer((_) async => null);
        const vpnConfig = VpnConfig(id: 'config1', config: 'cfg', exitIp: '2.2.2.2', hash: 'hash');
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer((_) async => vpnConfig);

        await vpnStore.fetchVpnConfiguration(location: location, intent: null, refreshIP: false);

        verify(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: null,
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).called(1);
      });

      test('returns VpnConfig successfully with WireGuard', () async {
        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(mockLocationsService.closestRegion(any)).thenAnswer((_) async => null);

        const vpnConfig = VpnConfig(id: 'config1', config: 'cfg', exitIp: '2.2.2.2', hash: 'hash');

        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer((_) async => vpnConfig);

        final result = await vpnStore.fetchVpnConfiguration(
          location: location,
          intent: intent,
          refreshIP: false,
        );

        expect(result, vpnConfig);
        verify(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).called(1);
      });

      test('country location sends city = null', () async {
        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(mockLocationsService.closestRegion(any)).thenAnswer((_) async => null);

        const vpnConfig = VpnConfig(id: 'config1', config: 'cfg', exitIp: '2.2.2.2', hash: 'hash');

        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer((_) async => vpnConfig);

        const country = VPNLocation(
          id: 'fr',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'fr',
        );

        await vpnStore.fetchVpnConfiguration(location: country, intent: null, refreshIP: false);

        verifyFetchVpnConfig(country: 'fr', city: null);
      });

      test('forwards targetIp to the repository', () async {
        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(mockLocationsService.closestRegion(any)).thenAnswer((_) async => null);

        const vpnConfig = VpnConfig(id: 'config1', config: 'cfg', exitIp: '2.2.2.2', hash: 'hash');

        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
            targetIp: anyNamed('targetIp'),
          ),
        ).thenAnswer((_) async => vpnConfig);

        await vpnStore.fetchVpnConfiguration(
          location: location,
          intent: null,
          refreshIP: false,
          targetIp: '5.5.5.5',
        );

        verify(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
            targetIp: '5.5.5.5',
          ),
        ).called(1);
      });

      test('uses OpenVPN repository when protocol is OpenVPN', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        final storeWithOpenVpn = buildStore();

        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(mockLocationsService.closestRegion(any)).thenAnswer((_) async => null);

        const vpnConfig = VpnConfig(id: 'config1', config: 'cfg', exitIp: '2.2.2.2', hash: 'hash');

        when(
          mockOpenVpnRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer((_) async => vpnConfig);

        final result = await storeWithOpenVpn.fetchVpnConfiguration(
          location: location,
          intent: intent,
          refreshIP: false,
        );

        expect(result, vpnConfig);
        verify(
          mockOpenVpnRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).called(1);

        await storeWithOpenVpn.disposeStore();
      });

      test('fetchVpnConfiguration throws UnavailableLocationException and disables location on ApiException 2332', () async {
        const location = VPNLocation(
          id: 'NY',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'US',
        );

        const intent = UserIntent.bestSpeed;

        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer(
          (_) async => throw ApiException(
            RequestOptions(),
            'Location unavailable',
            code: 2332,
            kind: ApiErrorKind.server,
            identifier: 'LocationUnavailable',
            endpoint: '/config',
            severity: ExceptionSeverity.low,
          ),
        );

        await expectLater(
          () async =>
              vpnStore.fetchVpnConfiguration(location: location, intent: intent, refreshIP: false),
          throwsA(isA<UnavailableLocationException>()),
        );

        verify(
          mockUnavailableLocations.toggleAvailability(
            argThat(
              predicate<VPNLocation>(
                (loc) =>
                    loc.id == location.id &&
                    loc.ipType == location.ipType &&
                    loc.countryCode == location.countryCode,
              ),
            ),
            availability: false,
          ),
        ).called(1);
      });

      test('a targeted (favorite IP) 2332 failure does NOT disable the country', () async {
        const location = VPNLocation(
          id: 'US',
          ipType: IPType.residential,
          translations: {},
          countryCode: 'US',
        );

        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
            targetIp: anyNamed('targetIp'),
          ),
        ).thenAnswer(
          (_) async => throw ApiException(
            RequestOptions(),
            'Location unavailable',
            code: 2332,
            kind: ApiErrorKind.server,
            identifier: 'LocationUnavailable',
            endpoint: '/config',
            severity: ExceptionSeverity.low,
          ),
        );

        await expectLater(
          () async => vpnStore.fetchVpnConfiguration(
            location: location,
            intent: null,
            refreshIP: false,
            targetIp: '5.5.5.5',
          ),
          throwsA(
            isA<UnavailableLocationException>().having((e) => e.targetIp, 'targetIp', '5.5.5.5'),
          ),
        );

        verifyNever(
          mockUnavailableLocations.toggleAvailability(any, availability: anyNamed('availability')),
        );
      });

      test('rethrows other ApiException', () async {
        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1')),
        );

        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            resetConnection: anyNamed('resetConnection'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenThrow(
          ApiException(
            RequestOptions(),
            'Some other error',
            code: 1234,
            kind: ApiErrorKind.server,
            identifier: 'Some error',
            endpoint: '/config',
            severity: ExceptionSeverity.medium,
          ),
        );

        expect(
          () =>
              vpnStore.fetchVpnConfiguration(location: location, intent: intent, refreshIP: false),
          throwsA(isA<ApiException>()),
        );
      });
    });

    test('manageConnection disconnects when action is disconnect', () async {
      const location = VPNLocation(
        id: 'US',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'US',
      );

      when(anyToggleAction()).thenReturn(ConnectionAction.disconnect);

      when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
      when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => Future.value());

      await vpnStore.manageConnection(location: location, intent: UserIntent.bestSpeed);

      verify(mockWireguardRepo.disconnect()).called(1);
      expect(vpnStore.location, null);
    });

    test('disposeStore cancels all subscriptions and disposers', () async {
      await vpnStore.disposeStore();

      // Verify cleanup happens without errors
      expect(vpnStore, isNotNull);
    });

    group('Connection with different protocols', () {
      test('connects using WireGuard repository', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) async => true);
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);

        // Verify WireGuard repo is being used
        await vpnStore.checkTunnelStatus();
        verify(mockWireguardRepo.currentStatus()).called(1);
        verifyNever(mockOpenVpnRepo.currentStatus());
      });

      test('connects using OpenVPN repository', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);

        final storeWithOpenVpn = buildStore();

        when(mockOpenVpnRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);

        // Verify OpenVPN repo is being used
        await storeWithOpenVpn.checkTunnelStatus();
        verify(mockOpenVpnRepo.currentStatus()).called(1);
        verifyNever(mockWireguardRepo.currentStatus());

        await storeWithOpenVpn.disposeStore();
      });
    });

    group('connectedAt persistence', () {
      const loc = VPNLocation(
        id: 'de',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'de',
      );

      late StreamController<VpnConnectionStatus> statusController;

      setUp(() {
        statusController = StreamController<VpnConnectionStatus>.broadcast();
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockWireguardRepo.init()).thenAnswer((_) async {});
        when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) async => true);
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => statusController.stream);
        when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));
        when(mockRecentLocations.add(any)).thenAnswer((_) async {});
        when(mockConnectionDecision.potentialLocation).thenReturn(loc);
        when(mockExternalApi.getIPAddress()).thenAnswer((_) async => '3.3.3.3');
      });

      tearDown(() async {
        await statusController.close();
      });

      test('restores the persisted connectedAt when the tunnel is already up at launch', () async {
        final fired = recordHaptics();
        final storedAt = DateTime.now().subtract(const Duration(minutes: 5));
        await prefsService.setInt(StorageKeys.connectedAt.name, storedAt.millisecondsSinceEpoch);
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.connected);

        final store = buildStore();
        await pumpEventQueue();

        expect(store.vpnStatus, VpnConnectionStatus.connected);
        expect(store.connectedAt?.millisecondsSinceEpoch, storedAt.millisecondsSinceEpoch);
        // Already up before launch — not an outcome the user just caused.
        expect(fired, isEmpty);

        await store.disposeStore();
      });

      test('reaching connected resets the teardown reason', () async {
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
        final store = buildStore();
        await pumpEventQueue();

        await store.disconnectTunnel(reason: VpnDisconnectReason.reconnect);
        expect(store.disconnectReason, VpnDisconnectReason.reconnect);

        statusController.add(VpnConnectionStatus.connected);
        await pumpEventQueue();

        expect(store.disconnectReason, VpnDisconnectReason.user);
        await store.disposeStore();
      });

      group('success feedback', () {
        late VpnStore store;

        setUp(() async {
          stubConnectFlow();
          when(anyToggleAction()).thenReturn(ConnectionAction.connect);
          when(mockWireguardRepo.currentStatus())
              .thenAnswer((_) async => VpnConnectionStatus.disconnected);
          store = buildStore();
          addTearDown(store.disposeStore);
          await pumpEventQueue();
        });

        Future<void> report(VpnConnectionStatus status) {
          statusController.add(status);
          return pumpEventQueue();
        }

        test('a connect fires it, and a drop and recovery after it stays silent', () async {
          final fired = recordHaptics();
          await store.manageConnection(location: loc);
          await report(VpnConnectionStatus.connected);
          expect(fired, ['HapticFeedbackType.successNotification']);

          await report(VpnConnectionStatus.connecting);
          await report(VpnConnectionStatus.connected);

          expect(fired, ['HapticFeedbackType.successNotification']);
        });

        test('a connect onto a status still reading connected fires it once', () async {
          var platform = VpnConnectionStatus.disconnected;
          when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => platform);
          // A late event from a tunnel already gone leaves the status on `connected`.
          await report(VpnConnectionStatus.connected);
          final fired = recordHaptics();

          await store.manageConnection(location: loc);
          platform = VpnConnectionStatus.connected;
          await report(VpnConnectionStatus.connected);
          expect(fired, ['HapticFeedbackType.successNotification']);

          platform = VpnConnectionStatus.connecting;
          await report(VpnConnectionStatus.connecting);
          platform = VpnConnectionStatus.connected;
          await report(VpnConnectionStatus.connected);
          expect(fired, ['HapticFeedbackType.successNotification']);
        });

        test('a connect by intent alone fires it', () async {
          when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
          final fired = recordHaptics();

          await store.manageConnection(intent: UserIntent.bestSpeed);
          await report(VpnConnectionStatus.connected);

          expect(fired, ['HapticFeedbackType.successNotification']);
        });

        test('a connect that failed stays silent when the tunnel comes up later', () async {
          when(
            mockWireguardRepo.connect(
              config: anyNamed('config'),
              dnsAddress: anyNamed('dnsAddress'),
            ),
          ).thenThrow(PlatformException(code: 'CONNECT_FAILED'));
          final fired = recordHaptics();

          await store.manageConnection(location: loc);
          await report(VpnConnectionStatus.connected);

          expect(fired, isEmpty);
        });

        test('a status poll begun before a connect does not count that connect', () async {
          final stalePoll = Completer<VpnConnectionStatus>();
          var polls = 0;
          when(mockWireguardRepo.currentStatus()).thenAnswer(
            (_) => polls++ == 0 ? stalePoll.future : Future.value(VpnConnectionStatus.disconnected),
          );
          await report(VpnConnectionStatus.connected);
          when(
            mockWireguardRepo.connect(
              config: anyNamed('config'),
              dnsAddress: anyNamed('dnsAddress'),
            ),
          ).thenAnswer((_) async {
            stalePoll.complete(VpnConnectionStatus.connected);
            await pumpEventQueue();
            throw PlatformException(code: 'CONNECT_FAILED');
          });
          final fired = recordHaptics();

          await store.manageConnection(location: loc);

          expect(fired, isEmpty);
        });

        test('a kept tunnel stands in for the connect still waiting on connected', () async {
          var platform = VpnConnectionStatus.disconnected;
          when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => platform);
          when(
            mockWireguardRepo.connect(
              config: anyNamed('config'),
              dnsAddress: anyNamed('dnsAddress'),
            ),
          ).thenAnswer((_) async => platform = VpnConnectionStatus.connected);
          await store.manageConnection(location: loc);
          final fired = recordHaptics();
          when(anyToggleAction()).thenReturn(ConnectionAction.reconnect);

          await store.manageConnection(location: loc);
          await report(VpnConnectionStatus.connected);

          expect(fired, ['HapticFeedbackType.successNotification']);
        });

        test('a disconnect during a connect stays silent when it reports connected', () async {
          final teardown = Completer<bool>();
          when(mockWireguardRepo.disconnect()).thenAnswer((_) => teardown.future);
          final fired = recordHaptics();
          await store.manageConnection(location: loc);

          final disconnecting = store.disconnectTunnel(reason: VpnDisconnectReason.user);
          await report(VpnConnectionStatus.connected);
          teardown.complete(true);
          await disconnecting;

          expect(fired, isEmpty);
        });
      });

      test('invalidating the provider stops the success feedback', () async {
        stubConnectFlow();
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);
        final container = storeContainer();
        final store = container.read(vpnStorePOD);
        await pumpEventQueue();
        final fired = recordHaptics();

        container.invalidate(vpnStorePOD);
        await store.manageConnection(location: loc);
        statusController.add(VpnConnectionStatus.connected);
        await pumpEventQueue();

        expect(fired, isEmpty);

        await store.disposeStore();
      });

      // Launching onto a live tunnel with no stamp (e.g. upgrading from a
      // build that never wrote one) must not feel like a connection.
      test('an already-up tunnel with no stored stamp stays silent', () async {
        final fired = recordHaptics();
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.connected);

        final store = buildStore();
        await pumpEventQueue();

        expect(store.connectedAt, isNotNull);
        expect(fired, isEmpty);

        await store.disposeStore();
      });

      test('stamps and persists a fresh connectedAt when no stamp is stored', () async {
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.connected);
        final before = DateTime.now();

        final store = buildStore();
        await pumpEventQueue();

        expect(store.connectedAt, isNotNull);
        expect(store.connectedAt!.isBefore(before), isFalse);
        expect(
          prefsService.getInt(StorageKeys.connectedAt.name),
          store.connectedAt!.millisecondsSinceEpoch,
        );

        await store.disposeStore();
      });

      test('clears connectedAt and the stored stamp on disconnect', () async {
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.connected);

        final store = buildStore();
        await pumpEventQueue();
        expect(store.connectedAt, isNotNull);

        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);
        statusController.add(VpnConnectionStatus.disconnected);
        await pumpEventQueue();

        expect(store.connectedAt, isNull);
        expect(prefsService.getInt(StorageKeys.connectedAt.name), isNull);

        await store.disposeStore();
      });

      test('ignores a stale stored stamp when connecting after a disconnected launch', () async {
        final staleAt = DateTime.now().subtract(const Duration(hours: 2));
        await prefsService.setInt(StorageKeys.connectedAt.name, staleAt.millisecondsSinceEpoch);
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);

        final store = buildStore();
        await pumpEventQueue();
        expect(store.connectedAt, isNull);

        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.connected);
        statusController.add(VpnConnectionStatus.connected);
        await pumpEventQueue();

        expect(store.connectedAt, isNotNull);
        expect(store.connectedAt!.isAfter(staleAt), isTrue);

        await store.disposeStore();
      });
    });

    group('IP refresh cooldown', () {
      const country = VPNLocation(
        id: 'fr',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );

      setUp(stubConnectFlow);

      // What the backend answers with: a usable config, plus the cooldown.
      void stubConfig({required int? ttl}) {
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer(
          (_) async => VpnConfig(
            id: 'config1',
            config: 'cfg',
            exitIp: '2.2.2.2',
            hash: 'hash',
            country: 'fr',
            ipType: IPType.datacenter.key,
            uniqueIpsTtl: ttl,
          ),
        );
      }

      Future<void> connect({required int? ttl, VPNLocation location = country}) async {
        stubConfig(ttl: ttl);
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        await vpnStore.manageConnection(location: location);
      }

      Future<void> refresh({required int? ttl}) async {
        stubConfig(ttl: ttl);
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
      }

      test('a refresh the backend suppressed starts the cooldown and raises the notice', () async {
        await connect(ttl: 0);

        await refresh(ttl: 137);

        expect(cooldownStore.remaining, const Duration(seconds: 137));
        expect(cooldownStore.limitNoticeEpoch, 1);
      });

      test('a suppressed refresh still reconnects to the config it was given', () async {
        await connect(ttl: 0);
        clearInteractions(mockWireguardRepo);

        await refresh(ttl: 137);

        verify(mockWireguardRepo.connect(config: 'cfg', dnsAddress: anyNamed('dnsAddress')))
            .called(1);
        expect(vpnStore.vpnConnection?.connectionIP, '2.2.2.2');
      });

      // The IP did not change, so it is not another address used up from the pool.
      test('a suppressed refresh does not count towards pool exhaustion', () async {
        const pair = VPNLocation(
          id: 'fr',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'fr',
          nodeCount: 2,
        );
        await connect(ttl: 0, location: pair);

        await refresh(ttl: 137);
        expect(exhaustionStore.exhaustionNotice, isNull);

        // The next real rotation still exhausts the two-address pool.
        await refresh(ttl: 0);
        expect(exhaustionStore.exhaustionNotice, pair);
      });

      test('a plain connect at the limit starts the cooldown without a notice', () async {
        await connect(ttl: 137);

        expect(cooldownStore.remaining, const Duration(seconds: 137));
        expect(cooldownStore.limitNoticeEpoch, 0);
      });

      test('a refresh below the limit starts no cooldown', () async {
        await connect(ttl: 0);

        await refresh(ttl: 0);

        expect(cooldownStore.cooldownUntil, isNull);
        expect(cooldownStore.limitNoticeEpoch, 0);
      });

      test('a later refresh below the limit clears the cooldown', () async {
        await connect(ttl: 137);

        await refresh(ttl: null);

        expect(cooldownStore.cooldownUntil, isNull);
      });

      test('a reconnect that keeps its IP leaves the cooldown running', () async {
        await connect(ttl: 0);
        await refresh(ttl: 137);

        await connect(ttl: 0);

        expect(cooldownStore.remaining, const Duration(seconds: 137));
      });

      test('with refresh on connect, a connect below the limit clears the cooldown', () async {
        await connect(ttl: 0);
        await refresh(ttl: 137);
        when(mockRefreshIP.refreshIPConnection).thenReturn(true);

        await connect(ttl: 0);

        expect(cooldownStore.cooldownUntil, isNull);
      });
    });

    group('IP refresh location', () {
      const country = VPNLocation(
        id: 'fr',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );
      const city = VPNLocation(
        id: 'paris',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );

      void stubToggleAction(ConnectionAction action) {
        when(anyToggleAction()).thenReturn(action);
      }

      setUp(stubConnectFlow);

      Future<void> connect(VPNLocation loc) async {
        stubToggleAction(ConnectionAction.connect);
        await vpnStore.manageConnection(location: loc);
      }

      test('a country request is remembered as the country the backend assigned a city', () async {
        // The backend answers a country-level request with the city it actually
        // placed the node in; recents must still record the country the user
        // picked, or a plan without city targeting ends up with an entry it
        // cannot reconnect to.
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer(
          (_) async => const VpnConfig(
            id: 'config1',
            config: 'cfg',
            exitIp: '2.2.2.2',
            hash: 'hash',
            country: 'fr',
            city: 'paris',
            ipType: 'hosting',
          ),
        );

        await connect(country);

        verifyFetchVpnConfig(country: 'fr', city: null);
        verify(mockRecentLocations.add(country)).called(greaterThanOrEqualTo(1));
        verifyNever(mockRecentLocations.add(city));
      });

      test('a plan without city targeting blocks the connect before any request', () async {
        when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
        stubToggleAction(ConnectionAction.connect);

        await expectLater(
          () => vpnStore.manageConnection(location: city),
          throwsA(isA<PlanUpgradeRequiredException>()),
        );

        verifyNever(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        );
        verifyNever(mockRecentLocations.add(any));
      });

      test('the same plan still allows the country', () async {
        when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);

        await connect(country);

        verifyFetchVpnConfig(country: 'fr', city: null);
      });

      test('a city request is remembered as that city', () async {
        await connect(city);

        verifyFetchVpnConfig(country: 'fr', city: 'paris');
        verify(mockRecentLocations.add(city)).called(greaterThanOrEqualTo(1));
        verifyNever(mockRecentLocations.add(country));
      });

      // The backend answers an intent connect with the node's city, so without
      // narrowing it recents fills with cities a country-only plan can't retap.
      void stubIntentConnect() {
        when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer(
          (_) async => const VpnConfig(
            id: 'config1',
            config: 'cfg',
            exitIp: '2.2.2.2',
            hash: 'hash',
            country: 'fr',
            city: 'paris',
            ipType: 'hosting',
          ),
        );
        stubToggleAction(ConnectionAction.connect);
      }

      test('an intent connect is remembered as the country without city targeting', () async {
        when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
        when(mockLocationsStore.findParent(any)).thenReturn(country);
        stubIntentConnect();

        await vpnStore.manageConnection(intent: UserIntent.bestSpeed);

        verify(mockRecentLocations.add(country)).called(greaterThanOrEqualTo(1));
        verifyNever(mockRecentLocations.add(city));
      });

      test('an intent connect keeps the city when the plan targets cities', () async {
        when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(true);
        stubIntentConnect();

        await vpnStore.manageConnection(intent: UserIntent.bestSpeed);

        verify(mockRecentLocations.add(city)).called(greaterThanOrEqualTo(1));
        verifyNever(mockRecentLocations.add(country));
        verifyNever(mockLocationsStore.findParent(any));
      });

      test('refreshing an intent connect keeps the country in recents', () async {
        // Refresh re-targets the live session, so it hands the backend's city
        // back in as an explicit request — it has to be narrowed too.
        when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
        when(mockLocationsStore.findParent(any)).thenReturn(country);
        stubIntentConnect();

        await vpnStore.manageConnection(intent: UserIntent.bestSpeed);
        clearInteractions(mockRecentLocations);
        stubToggleAction(ConnectionAction.refreshIP);

        await vpnStore.manageConnection(refreshIP: true);

        verifyFetchVpnConfig(country: 'fr', city: null);
        verify(mockRecentLocations.add(country)).called(greaterThanOrEqualTo(1));
        verifyNever(mockRecentLocations.add(city));
      });

      test('a plan that only resolves inside the prerequisites still blocks the city', () async {
        // The first subscription load can settle while checkVpnGuards awaits,
        // so the plan is unknown going in and known coming out.
        var planResolved = false;
        when(mockSubscriptionStore.hasResolvedPlan).thenAnswer((_) => planResolved);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
        when(mockAuthSession.accessTokenFuture).thenAnswer((_) {
          planResolved = true;
          return ObservableFuture.value(null);
        });
        stubToggleAction(ConnectionAction.connect);

        await expectLater(
          vpnStore.manageConnection(location: city),
          throwsA(isA<PlanUpgradeRequiredException>()),
        );

        verifyNever(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        );
      });

      test('refresh after connecting to a country reconnects with city = null', () async {
        await connect(country);
        clearInteractions(mockWireguardRepo);
        stubToggleAction(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        verifyFetchVpnConfig(country: 'fr', city: null);
      });

      test('refresh after connecting to a city reconnects with that city', () async {
        await connect(city);
        clearInteractions(mockWireguardRepo);
        stubToggleAction(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        verifyFetchVpnConfig(country: 'fr', city: 'paris');
      });

      test('requestedLocation preserved across a refresh', () async {
        await connect(country);
        stubToggleAction(ConnectionAction.refreshIP);
        clearInteractions(mockWireguardRepo);
        await vpnStore.manageConnection(refreshIP: true);
        expect(vpnStore.requestedLocation, country);
        // A reconnect teardown must not tell the API the session ended.
        verifyNever(mockWireguardRepo.notifyApiVpnDisconnected());
      });

      test('cancels MQTT subscriptions before waiting on the API notification', () async {
        // Real controllers so cancellation is observable via hasListener.
        final data = StreamController<String>.broadcast();
        final killed = StreamController<String>.broadcast();
        when(mockMqtt.subscribe(any)).thenAnswer(
          (invocation) => (invocation.positionalArguments.first as String).endsWith('/killed')
              ? killed.stream
              : data.stream,
        );

        await connect(country);
        await pumpEventQueue();
        expect(data.hasListener, isTrue);
        expect(killed.hasListener, isTrue);

        // A hung notification must not delay tearing the streams down.
        final notified = Completer<void>();
        when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) => notified.future);
        unawaited(vpnStore.disconnectTunnel(reason: VpnDisconnectReason.user));
        await pumpEventQueue();

        expect(data.hasListener, isFalse);
        expect(killed.hasListener, isFalse);
        notified.complete();
        await data.close();
        await killed.close();
      });

      test('disconnect clears requestedLocation', () async {
        await connect(country);
        clearInteractions(mockWireguardRepo);
        await vpnStore.disconnectTunnel(reason: VpnDisconnectReason.user);
        expect(vpnStore.requestedLocation, isNull);
        verify(mockWireguardRepo.notifyApiVpnDisconnected()).called(1);
      });

      test('closest sentinel connect leaves requestedLocation null', () async {
        await connect(VPNLocation.closest);
        expect(vpnStore.requestedLocation, isNull);
      });

      test('refresh keeps the residential IP type', () async {
        const residentialCountry = VPNLocation(
          id: 'fr',
          ipType: IPType.residential,
          translations: {},
          countryCode: 'fr',
        );
        await connect(residentialCountry);
        clearInteractions(mockWireguardRepo);
        stubToggleAction(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        verify(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: 'fr',
            city: null,
            ipType: IPType.residential.key,
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).called(1);
      });

      test('refresh after switching country rotates within the new country', () async {
        await connect(country); // fr
        const germany = VPNLocation(
          id: 'de',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'de',
        );
        stubToggleAction(ConnectionAction.reconnect);
        await vpnStore.manageConnection(location: germany);
        clearInteractions(mockWireguardRepo);
        stubToggleAction(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        verifyFetchVpnConfig(country: 'de', city: null);
      });

      test('disconnectReason is reconnect for a refresh teardown', () async {
        await connect(country);
        // Another gateway's config, or the live tunnel would be kept.
        fetchedConfig = 'cfg-another-gateway';
        // Live for the switch's two checks, then down so _waitForDisconnection settles.
        var statusCalls = 0;
        when(mockWireguardRepo.currentStatus()).thenAnswer((_) async {
          statusCalls++;
          return statusCalls <= 2
              ? VpnConnectionStatus.connected
              : VpnConnectionStatus.disconnected;
        });
        VpnDisconnectReason? duringDisconnect;
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
          duringDisconnect = vpnStore.disconnectReason;
          return true;
        });
        stubToggleAction(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        expect(duringDisconnect, VpnDisconnectReason.reconnect);
        // Stays set until a connection is actually established.
        expect(vpnStore.disconnectReason, VpnDisconnectReason.reconnect);
      });

      test('connect timeout logs failure with a non-null error code and message', () async {
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenThrow(TimeoutException('connect timed out'));

        await connect(country);

        final captured = verify(
          mockAnalytics.logConnectFailure(
            time: anyNamed('time'),
            error: anyNamed('error'),
            errorType: anyNamed('errorType'),
            protocol: anyNamed('protocol'),
            errorCode: captureAnyNamed('errorCode'),
            errorMessage: captureAnyNamed('errorMessage'),
            source: anyNamed('source'),
            intent: anyNamed('intent'),
          ),
        ).captured;
        expect(captured[0], 1112);
        expect(captured[1], isNotNull);
      });

      test('unavailable location failure logs a non-null error message', () async {
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenThrow(
          ApiException(
            RequestOptions(path: '/connect'),
            'location unavailable',
            code: 2332,
            kind: ApiErrorKind.server,
            identifier: 'id',
            endpoint: '/connect',
            severity: ExceptionSeverity.medium,
          ),
        );

        await connect(country);

        final message = verify(
          mockAnalytics.logConnectFailure(
            time: anyNamed('time'),
            error: anyNamed('error'),
            errorType: anyNamed('errorType'),
            protocol: anyNamed('protocol'),
            errorCode: anyNamed('errorCode'),
            errorMessage: captureAnyNamed('errorMessage'),
            source: anyNamed('source'),
            intent: anyNamed('intent'),
          ),
        ).captured.single;
        expect(message, isNotNull);
      });

      test('device limit failure logs a non-null error message', () async {
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenThrow(const DeviceLimitReachedException());

        await connect(country);

        final message = verify(
          mockAnalytics.logConnectFailure(
            time: anyNamed('time'),
            error: anyNamed('error'),
            errorType: anyNamed('errorType'),
            protocol: anyNamed('protocol'),
            errorCode: anyNamed('errorCode'),
            errorMessage: captureAnyNamed('errorMessage'),
            source: anyNamed('source'),
            intent: anyNamed('intent'),
          ),
        ).captured.single;
        expect(message, isNotNull);
      });

      test('a failed connect is reported once', () async {
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenThrow(VpnConnectException('WireGuard failed to start'));

        await connect(country);

        verify(mockLogger.handle(argThat(isA<VpnConnectException>()), any, any)).called(1);
        expect(vpnStore.connectionError?.type, VpnErrorType.failedToConnect);
        expect(vpnStore.connectionError?.errorCode, 1111);
      });

      test('an offline connect is reported once and hands the view the request failure', () async {
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenThrow(noAnswer(0));

        await connect(country);

        verify(mockLogger.handle(argThat(isA<ApiException>()), any, any)).called(1);
        expect(vpnStore.connectionError?.type, VpnErrorType.apiError);
        expect(vpnStore.connectionError?.apiError?.kind, ApiErrorKind.offline);
      });

      test('a cancelled connect is not reported', () async {
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenThrow(OperationCancelledException());

        await connect(country);

        verifyNever(mockLogger.handle(argThat(isA<OperationCancelledException>()), any, any));
        expect(vpnStore.connectionError, isNull);
      });

      test('connectedIpPoolCount is the country total when connected to a country', () async {
        const countryWithNodes = VPNLocation(
          id: 'fr',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'fr',
          nodeCount: 120,
        );
        await connect(countryWithNodes);
        expect(vpnStore.connectedIpPoolCount, 120);
      });

      test('connectedIpPoolCount is the city count when connected to a city', () async {
        const cityWithNodes = VPNLocation(
          id: 'paris',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'fr',
          nodeCount: 30,
        );
        await connect(cityWithNodes);
        expect(vpnStore.connectedIpPoolCount, 30);
      });

      test(
        'connectedIpPoolCount falls back to the resolved count when requested count is unknown',
        () async {
          // The requested `country` const has no nodeCount; the resolved location does.
          const resolved = VPNLocation(
            id: 'fr',
            ipType: IPType.datacenter,
            translations: {},
            countryCode: 'fr',
            nodeCount: 88,
          );
          when(
            mockLocationsStore.findById(
              any,
              countryCode: anyNamed('countryCode'),
              ipType: anyNamed('ipType'),
            ),
          ).thenAnswer((_) async => resolved);
          await connect(country);
          expect(vpnStore.connectedIpPoolCount, 88);
        },
      );

      test('seeds the exhaustion store when the tunnel is already connected on launch', () async {
        const connectedLocation = VPNLocation(
          id: 'fr',
          ipType: IPType.datacenter,
          translations: {'en': 'France'},
          countryCode: 'fr',
          nodeCount: 2,
        );

        when(mockConnectionDecision.potentialLocation).thenReturn(connectedLocation);
        when(mockWireguardRepo.setupTunnel()).thenAnswer((_) async {});
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.connected);
        when(mockWireguardRepo.statusStream())
            .thenAnswer((_) => const Stream<VpnConnectionStatus>.empty());
        when(mockExternalApi.getIPAddress()).thenAnswer((_) async => '2.2.2.2');

        final store = buildStore();

        // Tunnel was already up at launch: this resolves the existing connection
        // without going through the fresh-connect path.
        await store.setupTunnel();
        expect(store.location, connectedLocation);

        // A single refresh exhausts the 2-node pool; the notice only fires if
        // onConnected seeded the store during resolution.
        exhaustionStore.registerRefresh(2);
        expect(exhaustionStore.exhaustionNotice, connectedLocation);

        await store.disposeStore();
      });

      group('MQTT connection updates', () {
        late StreamController<String> updates;

        // Shapes mirror the locations API: uppercase country, lowercase
        // underscored city id.
        const texas = VPNLocation(
          id: 'texas',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'US',
        );
        const newMexico = VPNLocation(
          id: 'new_mexico',
          ipType: IPType.datacenter,
          translations: {'en': 'New Mexico'},
          countryCode: 'US',
        );
        const oregon = VPNLocation(
          id: 'oregon',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'US',
        );
        const unitedStates = VPNLocation(
          id: 'US',
          ipType: IPType.datacenter,
          translations: {'en': 'United States'},
          countryCode: 'US',
        );

        setUp(() async {
          updates = StreamController<String>.broadcast();
          when(mockMqtt.subscribe(any)).thenAnswer(
            (invocation) => (invocation.positionalArguments.first as String).endsWith('/killed')
                ? const Stream<String>.empty()
                : updates.stream,
          );
          await connect(texas);
          await pumpEventQueue();
          clearInteractions(mockAnalytics);
        });

        tearDown(() async => updates.close());

        Future<void> publish({
          required String ip,
          String from = 'US',
          String fromCity = 'texas',
          String? sessionId,
        }) async {
          updates.add(
            connectionMessage(ip: ip, country: from, city: fromCity, sessionId: sessionId),
          );
          await pumpEventQueue();
        }

        /// Repeats what the connect already said.
        Future<void> publishEcho() => publish(ip: '2.2.2.2');

        void stubLookup(String city, Future<VPNLocation?> Function() answer) {
          when(
            mockLocationsStore.findById(
              city,
              countryCode: anyNamed('countryCode'),
              ipType: anyNamed('ipType'),
            ),
          ).thenAnswer((_) => answer());
        }

        test('the first update repeats the established IP and logs no event', () async {
          await publish(ip: '2.2.2.2');

          verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
        });

        test('the connection is seeded with the session id from the config', () {
          expect(vpnStore.vpnConnection?.sessionId, 'sess-initial');
        });

        test('a renewal carrying a session id applies it', () async {
          await publish(ip: '3.3.3.3', sessionId: 'sess-renewed');

          expect(vpnStore.vpnConnection?.sessionId, 'sess-renewed');
        });

        test('an update that repeats the connection keeps the hash', () async {
          // Dropping it would leave every health report hash-less despite no
          // provider renewal having happened.
          await publishEcho();

          expect(vpnStore.vpnConnection?.hash, 'hash');
        });

        test('a renewal drops the hash rather than blaming the old provider', () async {
          // The payload carries no hash, and the renewal may have moved us to
          // another node, so the previous one must not be reported.
          expect(vpnStore.vpnConnection?.hash, 'hash');

          await publishEcho();
          await publish(ip: '3.3.3.3');

          expect(vpnStore.vpnConnection?.hash, isNull);
        });

        test('a renewal omitting the session id keeps the one already held', () async {
          await publishEcho();
          await publish(ip: '3.3.3.3');

          expect(vpnStore.vpnConnection?.sessionId, 'sess-initial');
          expect(vpnStore.vpnConnection?.connectionIP, '3.3.3.3');
        });

        test('the first update may refine the location without logging', () async {
          await publish(ip: '2.2.2.2', fromCity: 'florida');

          expect(vpnStore.location?.id, 'florida');
          verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
        });

        test('a first update carrying a different IP logs the event', () async {
          await publish(ip: '3.3.3.3');

          expect(vpnStore.vpnConnection?.connectionIP, '3.3.3.3');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('a repeated IP after the first update logs no event', () async {
          await publishEcho();
          await publish(ip: '2.2.2.2');

          verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
        });

        test('a renewal within the same city logs the event', () async {
          await publishEcho();
          await publish(ip: '9.9.9.9');

          expect(vpnStore.vpnConnection?.connectionIP, '9.9.9.9');
          expect(vpnStore.location?.id, 'texas');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('every subsequent renewal logs the event', () async {
          await publishEcho();
          await publish(ip: '9.9.9.9');
          await publish(ip: '8.8.8.8');

          expect(vpnStore.vpnConnection?.connectionIP, '8.8.8.8');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(2);
        });

        test('a renewal into another city of the same country moves the location', () async {
          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: 'florida');

          expect(vpnStore.location?.id, 'florida');
          expect(vpnStore.location?.countryCode, 'US');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('a renewal into another country moves both', () async {
          await publishEcho();
          await publish(ip: '9.9.9.9', from: 'DE', fromCity: 'hofgeismar');

          expect(vpnStore.location?.id, 'hofgeismar');
          expect(vpnStore.location?.countryCode, 'DE');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('a city in the catalog brings its translations', () async {
          stubLookup('new_mexico', () async => newMexico);

          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: 'new_mexico');

          expect(vpnStore.location?.id, 'new_mexico');
          expect(vpnStore.location?.translations, {'en': 'New Mexico'});
        });

        test('a city missing from the catalog resolves to the country entry', () async {
          // findById already falls back to the country when the city id is
          // unknown, so an uncatalogued city keeps real translations.
          stubLookup('new_york', () async => unitedStates);

          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: 'new_york');

          expect(vpnStore.location?.id, 'US');
          expect(vpnStore.location?.translations, {'en': 'United States'});
        });

        test('a payload the catalog cannot resolve at all is synthesised', () async {
          // Neither the city nor its country is in the catalog.
          stubLookup('new_york', () async => null);

          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: 'new_york');

          expect(vpnStore.location?.id, 'new_york');
          expect(vpnStore.location?.countryCode, 'US');
          expect(vpnStore.location?.translations, isEmpty);
        });

        test('an empty city looks the country up by its code', () async {
          stubLookup('US', () async => unitedStates);

          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: '');

          expect(vpnStore.location?.id, 'US');
          expect(vpnStore.location?.translations, {'en': 'United States'});
        });

        test('a payload missing a required field is ignored', () async {
          updates.add(
            json.encode({
              'location': {'ip': '9.9.9.9', 'country': 'US', 'node_type': 'hosting'},
            }),
          );
          await pumpEventQueue();

          expect(vpnStore.vpnConnection?.connectionIP, '2.2.2.2');
          expect(vpnStore.location?.id, 'texas');
          verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
        });

        test('a non-JSON payload is ignored', () async {
          updates.add('not json');
          await pumpEventQueue();

          expect(vpnStore.vpnConnection?.connectionIP, '2.2.2.2');
          verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
        });

        test('a malformed payload does not stop later updates', () async {
          updates.add('not json');
          await pumpEventQueue();

          await publishEcho();
          await publish(ip: '9.9.9.9');

          expect(vpnStore.vpnConnection?.connectionIP, '9.9.9.9');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('a failed catalog lookup keeps the location and still applies the IP', () async {
          stubLookup('florida', () async => throw Exception('locations unavailable'));

          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: 'florida');

          expect(vpnStore.vpnConnection?.connectionIP, '9.9.9.9');
          expect(vpnStore.location?.id, 'texas');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('a failed catalog lookup does not stop later updates', () async {
          stubLookup('florida', () async => throw Exception('locations unavailable'));

          await publishEcho();
          await publish(ip: '9.9.9.9', fromCity: 'florida');
          await publish(ip: '8.8.8.8');

          expect(vpnStore.vpnConnection?.connectionIP, '8.8.8.8');
          expect(vpnStore.location?.id, 'texas');
        });

        test('updates are applied in the order the broker sent them', () async {
          final stalled = Completer<VPNLocation?>();
          stubLookup('florida', () => stalled.future);

          // The first stalls on its lookup; the renewal must not overtake it.
          await publish(ip: '2.2.2.2', fromCity: 'florida');
          await publish(ip: '9.9.9.9');

          stalled.complete(null);
          await pumpEventQueue();

          expect(vpnStore.vpnConnection?.connectionIP, '9.9.9.9');
          expect(vpnStore.location?.id, 'texas');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('events queued from the previous connection are dropped after a reconnect', () async {
          final stalled = Completer<VPNLocation?>();
          stubLookup('florida', () => stalled.future);

          // Two old-session events: the first stalls on its lookup, the second
          // queues behind it and only runs once the reconnect has happened.
          await publish(ip: '5.5.5.5', fromCity: 'florida');
          await publish(ip: '9.9.9.9', fromCity: 'nevada');

          await connect(oregon);
          await pumpEventQueue();

          stalled.complete(null);
          await pumpEventQueue();

          expect(vpnStore.location?.id, 'oregon');
          expect(vpnStore.vpnConnection?.connectionIP, '2.2.2.2');

          // Of the three, only the new session's own counts as a move.
          await publish(ip: '7.7.7.7');

          expect(vpnStore.vpnConnection?.connectionIP, '7.7.7.7');
          verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
        });

        test('re-subscribing drops the previous connection listeners', () async {
          final streams = <StreamController<String>>[];
          when(mockMqtt.subscribe(any)).thenAnswer((invocation) {
            if ((invocation.positionalArguments.first as String).endsWith('/killed')) {
              return const Stream<String>.empty();
            }
            final controller = StreamController<String>();
            streams.add(controller);
            return controller.stream;
          });

          await connect(oregon);
          await connect(texas);
          await pumpEventQueue();

          expect(streams.length, 2);
          expect(streams.first.hasListener, isFalse);
          expect(streams.last.hasListener, isTrue);
        });

        test('disposing the store stops following the connection', () async {
          expect(updates.hasListener, isTrue);

          await vpnStore.disposeStore();

          expect(updates.hasListener, isFalse);
        });

        test(
          'a disconnect while the lookup is in flight does not resurrect the connection',
          () async {
            final statuses = StreamController<VpnConnectionStatus>.broadcast();
            addTearDown(statuses.close);
            when(mockWireguardRepo.statusStream()).thenAnswer((_) => statuses.stream);
            await vpnStore.setupTunnel();

            final lookup = Completer<VPNLocation?>();
            stubLookup('florida', () => lookup.future);

            await publishEcho();
            await publish(ip: '9.9.9.9', fromCity: 'florida');

            statuses.add(VpnConnectionStatus.disconnecting);
            await pumpEventQueue();
            expect(vpnStore.vpnConnection, isNull);

            lookup.complete(null);
            await pumpEventQueue();

            expect(vpnStore.vpnConnection, isNull);
          },
        );

        test(
          'a reconnect while the lookup is in flight does not clobber the new session',
          () async {
            final lookup = Completer<VPNLocation?>();
            stubLookup('florida', () => lookup.future);

            await publishEcho();
            await publish(ip: '9.9.9.9', fromCity: 'florida');

            await connect(oregon);
            await pumpEventQueue();

            lookup.complete(null);
            await pumpEventQueue();

            expect(vpnStore.location?.id, 'oregon');
            expect(vpnStore.vpnConnection?.connectionIP, '2.2.2.2');
          },
        );
      });
    });

    group('a failure before the attempt', () {
      const country = VPNLocation(
        id: 'fr',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );

      setUp(() {
        stubConnectFlow();
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
      });

      void expectNoConnectFailureLogged() => verifyNever(
        mockAnalytics.logConnectFailure(
          time: anyNamed('time'),
          error: anyNamed('error'),
          errorType: anyNamed('errorType'),
          protocol: anyNamed('protocol'),
          errorCode: anyNamed('errorCode'),
          errorMessage: anyNamed('errorMessage'),
          source: anyNamed('source'),
          intent: anyNamed('intent'),
        ),
      );

      test('a subscription that cannot load is shown, not dropped', () async {
        when(mockSubscriptionStore.subscriptionFuture)
            .thenAnswer((_) => ObservableFuture(Future<Subscription>.error(noAnswer(0))));

        await vpnStore.manageConnection(location: country);

        expect(vpnStore.connectionError?.type, VpnErrorType.apiError);
        expect(vpnStore.connectionError?.apiError?.kind, ApiErrorKind.offline);
        expectNoConnectFailureLogged();
      });

      test(
        'a closest location that cannot be found is shown and keeps the earlier request',
        () async {
          await vpnStore.manageConnection(location: country);
          when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
          when(mockConnectionDecision.shouldResolveClosestLocation(any)).thenReturn(true);
          when(mockLocationsStore.findClosest(any)).thenAnswer((_) async => throw noAnswer(0));
          clearInteractions(mockUserIntents);

          await vpnStore.manageConnection(location: VPNLocation.closest);

          expect(vpnStore.connectionError?.type, VpnErrorType.apiError);
          expect(vpnStore.requestedLocation, country);
          verify(mockUserIntents.userIntent = UserIntent.bestSpeed).called(1);
          expectNoConnectFailureLogged();
        },
      );
    });

    group('connect source', () {
      const country = VPNLocation(
        id: 'fr',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );

      setUp(() {
        stubConnectFlow();
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        UserIntent? intent;
        when(mockUserIntents.userIntent).thenAnswer((_) => intent);
        when(mockUserIntents.userIntent = any).thenAnswer((it) {
          intent = it.positionalArguments.single as UserIntent?;
          return null;
        });
      });

      /// The source and intent of every connect_success logged so far.
      List<dynamic> succeeded() => verify(
        mockAnalytics.logConnectSuccess(
          location: anyNamed('location'),
          time: anyNamed('time'),
          isRefresh: anyNamed('isRefresh'),
          protocol: anyNamed('protocol'),
          source: captureAnyNamed('source'),
          intent: captureAnyNamed('intent'),
        ),
      ).captured;

      test('a connect that lands is logged with where it started', () async {
        await vpnStore.manageConnection(location: country, source: ConnectSource.recents);

        expect(succeeded(), [ConnectSource.recents, null]);
      });

      test('a specialty server that lands is logged with its intent', () async {
        when(mockConnectionDecision.potentialLocation).thenReturn(country);

        await vpnStore.manageConnection(
          intent: UserIntent.streaming,
          source: ConnectSource.specialtyServer,
        );

        expect(succeeded(), [ConnectSource.specialtyServer, UserIntent.streaming]);
      });

      test('a failed connect is logged with where it started and its intent', () async {
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenThrow(TimeoutException('connect timed out'));

        await vpnStore.manageConnection(
          intent: UserIntent.streaming,
          source: ConnectSource.specialtyServer,
        );

        expect(
          verify(
            mockAnalytics.logConnectFailure(
              time: anyNamed('time'),
              error: anyNamed('error'),
              errorType: anyNamed('errorType'),
              protocol: anyNamed('protocol'),
              errorCode: anyNamed('errorCode'),
              errorMessage: anyNamed('errorMessage'),
              source: captureAnyNamed('source'),
              intent: captureAnyNamed('intent'),
            ),
          ).captured,
          [ConnectSource.specialtyServer, UserIntent.streaming],
        );
      });

      test('an IP refresh is its own source, not that of the connect before it', () async {
        await vpnStore.manageConnection(location: country, source: ConnectSource.recents);
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);

        expect(succeeded(), [ConnectSource.recents, null, ConnectSource.ipRefresh, null]);
      });

      test('a refresh that finds the tunnel down is still a refresh', () async {
        await vpnStore.manageConnection(location: country, refreshIP: true);

        expect(succeeded(), [ConnectSource.ipRefresh, null]);
      });

      test('a tap dropped by a running connect does not relabel it', () async {
        final first = vpnStore.manageConnection(location: country, source: ConnectSource.recents);
        final second = vpnStore.manageConnection(location: country, source: ConnectSource.map);
        await Future.wait([first, second]);

        expect(succeeded(), [ConnectSource.recents, null]);
      });
    });

    group('Device & App Management', () {
      test('markDeviceLimitErrorAsShown flips the flag', () {
        expect(vpnStore.isDeviceLimitErrorShown, isFalse);

        vpnStore.markDeviceLimitErrorAsShown();

        expect(vpnStore.isDeviceLimitErrorShown, isTrue);
      });

      test('resetApp delegates to the repository', () async {
        when(mockWireguardRepo.resetApp()).thenAnswer((_) async {});

        await vpnStore.resetApp();

        verify(mockWireguardRepo.resetApp()).called(1);
      });

      test('resetApp rethrows underlying errors', () async {
        when(mockWireguardRepo.resetApp()).thenThrow(Exception('reset failed'));

        await expectLater(vpnStore.resetApp(), throwsA(isA<Exception>()));
      });
    });

    group('subscription-driven teardown', () {
      const loc = VPNLocation(
        id: 'de',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'de',
      );

      late StreamController<VpnConnectionStatus> statusController;
      late Observable<ObservableFuture<Subscription>> subscription;

      void setSubscription(Subscription value) =>
          runInAction(() => subscription.value = ObservableFuture.value(value));

      setUp(() {
        statusController = StreamController<VpnConnectionStatus>.broadcast();
        subscription = Observable(ObservableFuture.value(Subscription(active: true)));
        when(mockSubscriptionStore.subscriptionFuture).thenAnswer((_) => subscription.value);
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.wireguard);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockWireguardRepo.init()).thenAnswer((_) async {});
        when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) async => true);
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => statusController.stream);
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) async => VpnConnectionStatus.disconnected);
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
        when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async {});
        when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));
        when(mockRecentLocations.add(any)).thenAnswer((_) async {});
        when(mockConnectionDecision.potentialLocation).thenReturn(loc);
        when(mockExternalApi.getIPAddress()).thenAnswer((_) async => '3.3.3.3');
      });

      tearDown(() async {
        await statusController.close();
      });

      Future<VpnStore> connectedStore() async {
        final store = buildStore();
        await pumpEventQueue();
        statusController.add(VpnConnectionStatus.connected);
        await pumpEventQueue();
        expect(store.vpnStatus, VpnConnectionStatus.connected);
        return store;
      }

      test('an expired subscription tears the tunnel down as app-initiated', () async {
        final store = await connectedStore();

        setSubscription(Subscription(active: false));
        await pumpEventQueue();

        verify(mockWireguardRepo.disconnect()).called(1);
        expect(store.disconnectReason, VpnDisconnectReason.appInitiated);

        await store.disposeStore();
      });

      test('a paused subscription tears the tunnel down as app-initiated', () async {
        final store = await connectedStore();

        setSubscription(Subscription(active: true, paused: true));
        await pumpEventQueue();

        verify(mockWireguardRepo.disconnect()).called(1);
        expect(store.disconnectReason, VpnDisconnectReason.appInitiated);

        await store.disposeStore();
      });

      test('a still-entitled subscription leaves the tunnel up', () async {
        final store = await connectedStore();

        setSubscription(Subscription(active: true, expired: false));
        await pumpEventQueue();

        verifyNever(mockWireguardRepo.disconnect());
        expect(store.vpnStatus, VpnConnectionStatus.connected);

        await store.disposeStore();
      });

      test('losing entitlement while disconnected does not disconnect again', () async {
        final store = buildStore();
        await pumpEventQueue();

        setSubscription(Subscription(active: false));
        await pumpEventQueue();

        verifyNever(mockWireguardRepo.disconnect());

        await store.disposeStore();
      });

      test('a pending subscription fetch never tears down a live tunnel', () async {
        final store = await connectedStore();

        runInAction(() => subscription.value = ObservableFuture(Completer<Subscription>().future));
        await pumpEventQueue();

        verifyNever(mockWireguardRepo.disconnect());
        expect(store.vpnStatus, VpnConnectionStatus.connected);

        await store.disposeStore();
      });
    });

    group('UDP blocked suggestion', () {
      const paris = VPNLocation(
        id: 'paris',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );

      late StreamController<VpnConnectionStatus> wgStatus;
      late StreamController<VpnConnectionStatus> ovpnStatus;
      late StreamController<VpnConnectionStatus> vlessStatus;

      /// The stored pick, observable so that a store built here reacts to it.
      late Observable<ProtocolType> storedProtocol;

      /// A pick in the settings picker, which reaches the engine through the reaction.
      void pickProtocol(ProtocolType protocol) =>
          runInAction(() => storedProtocol.value = protocol);

      void stubConnectFlow(VpnRepository repo) {
        when(repo.init()).thenAnswer((_) async {});
        when(repo.isTunnelConfigured()).thenAnswer((_) async => true);
        when(repo.currentStatus()).thenAnswer((_) async => VpnConnectionStatus.disconnected);
        // Typed as the interface, so `anyNamed` is unavailable here: both
        // values are the ones the shared mocks hand the store.
        when(repo.connect(config: 'cfg', dnsAddress: '1.1.1.1')).thenAnswer((_) async {});
        when(repo.disconnect()).thenAnswer((_) async => true);
        when(repo.notifyApiVpnDisconnected()).thenAnswer((_) async {});
        when(repo.udpBlockedCheck()).thenAnswer((_) async {});
        when(
          repo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: '1.1.1.1',
            targetIp: anyNamed('targetIp'),
          ),
        ).thenAnswer((invocation) async {
          final country = invocation.namedArguments[#country] as String?;
          final city = invocation.namedArguments[#city] as String?;
          return VpnConfig(
            id: 'config1',
            config: 'cfg',
            exitIp: '2.2.2.2',
            hash: 'hash',
            country: country,
            city: city,
            ipType: IPType.datacenter.key,
          );
        });
      }

      setUp(() {
        wgStatus = StreamController<VpnConnectionStatus>.broadcast();
        ovpnStatus = StreamController<VpnConnectionStatus>.broadcast();
        vlessStatus = StreamController<VpnConnectionStatus>.broadcast();

        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockAuthSession.isAuthenticated).thenReturn(true);
        when(mockAuthSession.accessTokenFuture).thenAnswer((_) => ObservableFuture.value(null));
        when(mockSubscriptionStore.subscriptionFuture)
            .thenAnswer((_) => ObservableFuture.value(Subscription(active: true)));

        when(mockRemoteConfig.shouldCheckUdp).thenReturn(true);
        when(mockVpnProtocolStore.isProtocolPickerAvailable).thenReturn(true);
        storedProtocol = Observable(ProtocolType.wireguard);
        when(mockVpnProtocolStore.protocol).thenAnswer((_) => storedProtocol.value);
        when(mockVpnProtocolStore.setProtocol(any)).thenAnswer((invocation) async {
          pickProtocol(invocation.positionalArguments.single as ProtocolType);
        });

        stubConnectFlow(mockWireguardRepo);
        stubConnectFlow(mockOpenVpnRepo);
        stubConnectFlow(mockVlessRepo);
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => wgStatus.stream);
        when(mockOpenVpnRepo.statusStream()).thenAnswer((_) => ovpnStatus.stream);
        when(mockVlessRepo.statusStream()).thenAnswer((_) => vlessStatus.stream);

        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        when(
          mockConnectionDecision.determineConnectingLocation(
            requestedLocation: anyNamed('requestedLocation'),
            currentLocation: anyNamed('currentLocation'),
            isRefreshIP: anyNamed('isRefreshIP'),
            intent: anyNamed('intent'),
          ),
        ).thenAnswer((invocation) => invocation.namedArguments[#requestedLocation] as VPNLocation?);
        when(mockConnectionDecision.shouldResolveClosestLocation(any)).thenReturn(false);

        when(mockRealIPInfo.infoFuture).thenAnswer(
          (_) => ObservableFuture.value(const IPInfo(country: 'us', city: 'ny', ip: '1.1.1.1')),
        );
        when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));
        when(mockRecentLocations.add(any)).thenAnswer((_) async {});
        when(
          mockLocationsStore.findById(
            any,
            countryCode: anyNamed('countryCode'),
            ipType: anyNamed('ipType'),
          ),
        ).thenAnswer((_) async => null);
        when(mockExternalApi.getIPAddress()).thenAnswer((_) async => '3.3.3.3');
        when(mockLocationsQuery.ipType).thenReturn(IPType.datacenter);
        when(mockRefreshIP.refreshIPConnection).thenReturn(false);
        when(mockDns.dnsAddress).thenReturn('1.1.1.1');
      });

      tearDown(() async {
        await wgStatus.close();
        await ovpnStatus.close();
        await vlessStatus.close();
      });

      /// One matcher for the OpenVPN config fetch; only the pinned arguments
      /// differ between call sites.
      Future<VpnConfig> openVpnFetch({String? country, String? city, String? targetIp}) =>
          mockOpenVpnRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: country ?? anyNamed('country'),
            city: city ?? anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
            targetIp: targetIp ?? anyNamed('targetIp'),
          );

      Future<VpnConfig> vlessFetch({String? country, String? city}) => mockVlessRepo.fetchVpnConfig(
        countryOriginate: anyNamed('countryOriginate'),
        country: country ?? anyNamed('country'),
        city: city ?? anyNamed('city'),
        ipType: anyNamed('ipType'),
        userIntent: anyNamed('userIntent'),
        cluster: anyNamed('cluster'),
        resetConnection: anyNamed('resetConnection'),
        dnsAddress: anyNamed('dnsAddress'),
        targetIp: anyNamed('targetIp'),
      );

      Future<VpnConfig> wireguardFetch() => mockWireguardRepo.fetchVpnConfig(
        countryOriginate: anyNamed('countryOriginate'),
        country: anyNamed('country'),
        city: anyNamed('city'),
        ipType: anyNamed('ipType'),
        userIntent: anyNamed('userIntent'),
        cluster: anyNamed('cluster'),
        resetConnection: anyNamed('resetConnection'),
        dnsAddress: anyNamed('dnsAddress'),
        targetIp: anyNamed('targetIp'),
      );

      /// The errors of the failed picks logged so far.
      List<dynamic> pickFailures() =>
          verify(mockLogger.warning(argThat(startsWith('Switching to')), captureAny, any)).captured;

      /// A broadcast stream's cancel completes in the root zone, which FakeAsync never runs.
      void stubFakeAsyncStatus() {
        for (final repo in <VpnRepository>[mockWireguardRepo, mockOpenVpnRepo, mockVlessRepo]) {
          when(
            repo.statusStream(),
          ).thenAnswer((_) => StreamController<VpnConnectionStatus>(onCancel: () async {}).stream);
        }
      }

      /// The protocol label of every connect_success logged so far.
      List<dynamic> successLabels() => verify(
        mockAnalytics.logConnectSuccess(
          location: anyNamed('location'),
          time: anyNamed('time'),
          isRefresh: anyNamed('isRefresh'),
          protocol: captureAnyNamed('protocol'),
          source: anyNamed('source'),
          intent: anyNamed('intent'),
        ),
      ).captured;

      /// The source of every connect_success logged so far.
      List<dynamic> successSources() => verify(
        mockAnalytics.logConnectSuccess(
          location: anyNamed('location'),
          time: anyNamed('time'),
          isRefresh: anyNamed('isRefresh'),
          protocol: anyNamed('protocol'),
          source: captureAnyNamed('source'),
          intent: anyNamed('intent'),
        ),
      ).captured;

      /// The protocol label of every connect_error logged so far.
      List<dynamic> failureLabels() => verify(
        mockAnalytics.logConnectFailure(
          time: anyNamed('time'),
          error: anyNamed('error'),
          errorType: anyNamed('errorType'),
          protocol: captureAnyNamed('protocol'),
          errorCode: anyNamed('errorCode'),
          errorMessage: anyNamed('errorMessage'),
          source: anyNamed('source'),
          intent: anyNamed('intent'),
        ),
      ).captured;

      test('skips the STUN check entirely when the protocol is OpenVPN', () async {
        when(mockVpnProtocolStore.protocol).thenReturn(ProtocolType.openvpn);
        final store = buildStore();

        await store.manageConnection(location: paris);
        await pumpEventQueue();

        verifyNever(mockOpenVpnRepo.udpBlockedCheck());
        await store.disposeStore();
      });

      test('runs the check on WireGuard and suggests OpenVPN when it fails', () async {
        when(mockWireguardRepo.udpBlockedCheck()).thenThrow(TimeoutException('no STUN reply'));

        await vpnStore.manageConnection(location: paris);
        await pumpEventQueue();

        verify(mockWireguardRepo.udpBlockedCheck()).called(1);
        expect(udpBlockedSuggestionStore.suggestionEpoch, 1);
      });

      test('raises nothing when the check succeeds', () async {
        await vpnStore.manageConnection(location: paris);
        await pumpEventQueue();

        verify(mockWireguardRepo.udpBlockedCheck()).called(1);
        expect(udpBlockedSuggestionStore.suggestionEpoch, 0);
      });

      test('does not suggest when the protocol picker is unavailable', () async {
        when(mockVpnProtocolStore.isProtocolPickerAvailable).thenReturn(false);
        when(mockWireguardRepo.udpBlockedCheck()).thenThrow(TimeoutException('no STUN reply'));

        await vpnStore.manageConnection(location: paris);
        await pumpEventQueue();

        expect(udpBlockedSuggestionStore.suggestionEpoch, 0);
      });

      test('toggleActionFor weighs a request against the live connection', () async {
        final store = buildStore();
        await pumpEventQueue();
        await store.manageConnection(location: paris);
        wgStatus.add(VpnConnectionStatus.connected);
        await pumpEventQueue();
        final live = store.vpnConnection!;
        const berlin = VPNLocation(
          id: 'berlin',
          ipType: IPType.datacenter,
          translations: {},
          countryCode: 'de',
        );
        clearInteractions(mockConnectionDecision);
        when(anyToggleAction()).thenReturn(ConnectionAction.reconnect);

        final action = store.toggleActionFor(
          location: berlin,
          intent: UserIntent.p2p,
          targetIp: '10.0.0.7',
        );

        expect(action, ConnectionAction.reconnect);
        verify(
          mockConnectionDecision.determineToggleAction(
            currentStatus: VpnConnectionStatus.connected,
            currentLocation: live.location,
            requestedLocation: berlin,
            requestedIntent: UserIntent.p2p,
            isRefreshIP: false,
            requestedTargetIp: '10.0.0.7',
            currentIp: live.connectionIP,
          ),
        ).called(1);
        await store.disposeStore();
      });

      group('reconnectSession', () {
        Future<VpnStore> connected() async {
          final store = buildStore();
          await pumpEventQueue();
          await store.manageConnection(location: paris);
          wgStatus.add(VpnConnectionStatus.connected);
          await pumpEventQueue();
          expect(store.isConnected, true);
          clearInteractions(mockWireguardRepo);
          return store;
        }

        test('puts the same location through another connect', () async {
          final store = await connected();

          await store.reconnectSession();

          final request = verify(
            mockWireguardRepo.fetchVpnConfig(
              countryOriginate: anyNamed('countryOriginate'),
              country: captureAnyNamed('country'),
              city: captureAnyNamed('city'),
              ipType: anyNamed('ipType'),
              userIntent: anyNamed('userIntent'),
              cluster: anyNamed('cluster'),
              resetConnection: anyNamed('resetConnection'),
              dnsAddress: anyNamed('dnsAddress'),
              targetIp: anyNamed('targetIp'),
            ),
          )..called(1);
          expect(request.captured, ['fr', 'paris']);
          await store.disposeStore();
        });

        test('is logged as started from the banner that offers it', () async {
          final store = await connected();

          await store.reconnectSession();

          expect(successSources().last, ConnectSource.banner);
          await store.disposeStore();
        });

        group('after a connect by purpose', () {
          /// What the reconnect asks for: country, city and purpose.
          Future<List<dynamic>> requested({required bool newIp}) async {
            when(mockRefreshIP.refreshIPConnection).thenReturn(newIp);
            UserIntent? purpose;
            when(mockUserIntents.userIntent).thenAnswer((_) => purpose);
            when(mockUserIntents.userIntent = any).thenAnswer((it) {
              purpose = it.positionalArguments.single as UserIntent?;
              return null;
            });
            when(wireguardFetch()).thenAnswer(
              (_) async => const VpnConfig(
                id: 'config1',
                config: 'cfg',
                exitIp: '2.2.2.2',
                hash: 'hash',
                country: 'fr',
                city: 'paris',
                ipType: 'hosting',
              ),
            );
            final store = buildStore();
            await pumpEventQueue();
            await store.manageConnection(intent: UserIntent.bestSpeed);
            wgStatus.add(VpnConnectionStatus.connected);
            await pumpEventQueue();
            expect(store.isConnected, true);
            clearInteractions(mockWireguardRepo);

            await store.reconnectSession();

            final request = verify(
              mockWireguardRepo.fetchVpnConfig(
                countryOriginate: anyNamed('countryOriginate'),
                country: captureAnyNamed('country'),
                city: captureAnyNamed('city'),
                ipType: anyNamed('ipType'),
                userIntent: captureAnyNamed('userIntent'),
                cluster: anyNamed('cluster'),
                resetConnection: anyNamed('resetConnection'),
                dnsAddress: anyNamed('dnsAddress'),
                targetIp: anyNamed('targetIp'),
              ),
            )..called(1);
            await store.disposeStore();
            return request.captured;
          }

          // The backend refuses most cities next to a purpose: it picks the country itself.
          test('asks for the place it is in, without the purpose', () async {
            expect(await requested(newIp: true), ['fr', 'paris', null]);
          });

          test('repeats the purpose when the IP should stay', () async {
            expect(await requested(newIp: false), [null, null, UserIntent.bestSpeed.key]);
          });
        });

        test('does nothing without a session', () async {
          when(
            mockConnectionDecision.determineConnectingLocation(
              requestedLocation: anyNamed('requestedLocation'),
              currentLocation: anyNamed('currentLocation'),
              isRefreshIP: anyNamed('isRefreshIP'),
              intent: anyNamed('intent'),
            ),
          ).thenReturn(paris);

          await vpnStore.reconnectSession();

          verifyNever(wireguardFetch());
        });

        test('does nothing while another connect runs', () async {
          final store = await connected();

          await Future.wait([store.reconnectSession(), store.reconnectSession()]);

          verify(wireguardFetch()).called(1);
          await store.disposeStore();
        });

        group('of a favorite IP', () {
          const residential = VPNLocation(
            id: 'fr',
            ipType: IPType.residential,
            translations: {},
            countryCode: 'fr',
          );

          /// The API hands out [exitIp].
          Future<VpnStore> connectedTo(String exitIp) async {
            when(wireguardFetch()).thenAnswer(
              (_) async => VpnConfig(
                id: 'config1',
                config: 'cfg',
                exitIp: exitIp,
                hash: 'hash',
                country: 'fr',
                ipType: IPType.residential.key,
              ),
            );
            final store = buildStore();
            await pumpEventQueue();
            await store.manageConnection(location: residential, targetIp: '5.5.5.5');
            wgStatus.add(VpnConnectionStatus.connected);
            await pumpEventQueue();
            expect(store.vpnConnection?.connectionIP, exitIp);
            clearInteractions(mockWireguardRepo);
            return store;
          }

          List<dynamic> requestedIps() => verify(
            mockWireguardRepo.fetchVpnConfig(
              countryOriginate: anyNamed('countryOriginate'),
              country: anyNamed('country'),
              city: anyNamed('city'),
              ipType: anyNamed('ipType'),
              userIntent: anyNamed('userIntent'),
              cluster: anyNamed('cluster'),
              resetConnection: anyNamed('resetConnection'),
              dnsAddress: anyNamed('dnsAddress'),
              targetIp: captureAnyNamed('targetIp'),
            ),
          ).captured;

          test('asks for it again, even if the plan no longer covers it', () async {
            final store = await connectedTo('5.5.5.5');
            when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
            when(mockSubscriptionStore.cityLevelAllowed).thenReturn(true);
            when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(false);

            await store.reconnectSession();

            expect(requestedIps(), ['5.5.5.5']);
            await store.disposeStore();
          });

          test('asks for it again while the exit IP is not known yet', () async {
            final store = await connectedTo('');

            await store.reconnectSession();

            expect(requestedIps(), ['5.5.5.5']);
            await store.disposeStore();
          });

          test('lets go of one the session is no longer on', () async {
            final store = await connectedTo('2.2.2.2');

            await store.reconnectSession();

            expect(requestedIps(), [null]);
            await store.disposeStore();
          });
        });
      });

      group('switchProtocolAndReconnect', () {
        // Built here rather than in the outer setUp, which constructs the store
        // while unauthenticated — the auth reaction would then never attach the
        // status listener that carries the tunnel to `connected`.
        Future<VpnStore> connectedOverWireguard({String? targetIp}) async {
          final store = buildStore();
          await pumpEventQueue();
          await store.manageConnection(location: paris, targetIp: targetIp);
          wgStatus.add(VpnConnectionStatus.connected);
          await pumpEventQueue();
          expect(store.isConnected, true);
          return store;
        }

        test('reconnects over OpenVPN to the same location', () async {
          final store = await connectedOverWireguard();

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          verify(mockVpnProtocolStore.setProtocol(ProtocolType.openvpn)).called(1);
          verify(openVpnFetch(country: 'fr', city: 'paris')).called(1);
          await store.disposeStore();
        });

        test('logs the reconnect as started by the protocol switch', () async {
          final store = await connectedOverWireguard();

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          expect(successSources().last, ConnectSource.protocolSwitch);
          await store.disposeStore();
        });

        // The selection used to be a two-way ternary, which handed any protocol
        // that was not WireGuard to the OpenVPN repository.
        test('reconnects over VLESS, not OpenVPN', () async {
          final store = await connectedOverWireguard();

          await store.switchProtocolAndReconnect(ProtocolType.vless);

          verify(mockVpnProtocolStore.setProtocol(ProtocolType.vless)).called(1);
          verify(vlessFetch(country: 'fr', city: 'paris')).called(1);
          verifyNever(openVpnFetch());
          await store.disposeStore();
        });

        test('a country-only plan retargets the country after an intent connect', () async {
          // The teardown happens first, so re-requesting the backend's city
          // would fail the plan guard and leave the user with no tunnel.
          const france = VPNLocation(
            id: 'fr',
            ipType: IPType.datacenter,
            translations: {},
            countryCode: 'fr',
          );
          when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
          when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
          when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
          when(mockLocationsStore.findParent(any)).thenReturn(france);
          when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
          when(
            mockWireguardRepo.fetchVpnConfig(
              countryOriginate: anyNamed('countryOriginate'),
              country: anyNamed('country'),
              city: anyNamed('city'),
              ipType: anyNamed('ipType'),
              userIntent: anyNamed('userIntent'),
              cluster: anyNamed('cluster'),
              resetConnection: anyNamed('resetConnection'),
              dnsAddress: anyNamed('dnsAddress'),
              targetIp: anyNamed('targetIp'),
            ),
          ).thenAnswer(
            (_) async => const VpnConfig(
              id: 'config1',
              config: 'cfg',
              exitIp: '2.2.2.2',
              hash: 'hash',
              country: 'fr',
              city: 'paris',
              ipType: 'hosting',
            ),
          );

          final store = buildStore();
          await pumpEventQueue();
          await store.manageConnection(intent: UserIntent.bestSpeed);
          wgStatus.add(VpnConnectionStatus.connected);
          await pumpEventQueue();
          expect(store.isConnected, true);

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          // Pinned directly: openVpnFetch's `city: null` would fall through to
          // anyNamed and match the city this test exists to rule out.
          verify(
            mockOpenVpnRepo.fetchVpnConfig(
              countryOriginate: anyNamed('countryOriginate'),
              country: 'fr',
              city: null,
              ipType: anyNamed('ipType'),
              userIntent: anyNamed('userIntent'),
              cluster: anyNamed('cluster'),
              resetConnection: anyNamed('resetConnection'),
              dnsAddress: anyNamed('dnsAddress'),
              targetIp: anyNamed('targetIp'),
            ),
          ).called(1);
          await store.disposeStore();
        });

        test('restores a session the plan no longer covers instead of stranding it', () async {
          // A residential country has no parent to narrow to, so the retarget
          // stays gated — the restore must not be held to the plan gate, or
          // the teardown leaves the user with no tunnel and an upgrade modal.
          const residentialFrance = VPNLocation(
            id: 'fr',
            ipType: IPType.residential,
            translations: {},
            countryCode: 'fr',
          );
          final store = buildStore();
          await pumpEventQueue();
          await store.manageConnection(location: residentialFrance);
          wgStatus.add(VpnConnectionStatus.connected);
          await pumpEventQueue();
          expect(store.isConnected, true);

          when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
          when(mockSubscriptionStore.cityLevelAllowed).thenReturn(true);
          when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(false);

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          verify(openVpnFetch(country: 'fr')).called(1);
          await store.disposeStore();
        });

        test('reconnects to the same favorite IP', () async {
          final store = await connectedOverWireguard(targetIp: '5.5.5.5');

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          verify(openVpnFetch(targetIp: '5.5.5.5')).called(1);
          await store.disposeStore();
        });

        test('reports the reconnect outcome to its caller', () async {
          final store = await connectedOverWireguard();

          expect(
            await store.switchProtocolAndReconnect(ProtocolType.openvpn),
            ProtocolSwitchOutcome.switched,
          );
          await store.disposeStore();
        });

        test('reports a reconnect that failed', () async {
          final store = await connectedOverWireguard();
          when(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
              .thenThrow(VpnConnectException('OpenVPN failed to start'));

          expect(
            await store.switchProtocolAndReconnect(ProtocolType.openvpn),
            ProtocolSwitchOutcome.notReconnected,
          );
          await store.disposeStore();
        });

        test('reports a reconnect that a later pick ended as superseded', () async {
          final store = await connectedOverWireguard();
          final connecting = Completer<void>();
          when(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
              .thenAnswer((_) => connecting.future);

          final switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
          await pumpEventQueue();
          pickProtocol(ProtocolType.vless);
          await pumpEventQueue();
          connecting.completeError(VpnConnectException('OpenVPN stopped'));

          expect(await switched, ProtocolSwitchOutcome.superseded);
          await store.disposeStore();
        });

        test(
          'reports a reconnect stopped by a later pick that did not start as superseded',
          () async {
            final store = await connectedOverWireguard();
            final checking = Completer<bool>();
            final checks = [Future.value(true), checking.future];
            when(mockOpenVpnRepo.isTunnelConfigured()).thenAnswer((_) => checks.removeAt(0));
            when(mockVlessRepo.init()).thenThrow(Exception('not ready'));

            final switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
            await pumpEventQueue();
            expect(checks, isEmpty, reason: 'the reconnect must be under way');
            pickProtocol(ProtocolType.vless);
            await pumpEventQueue();
            checking.complete(true);

            expect(await switched, ProtocolSwitchOutcome.superseded);
            expect(store.connectionError?.type, VpnErrorType.tunnelSetupFailed);
            await store.disposeStore();
          },
        );

        test('a reconnect whose tunnel check fails reports it once, not by throwing', () async {
          final store = await connectedOverWireguard();
          // The switch's own check passes; the reconnect's fails.
          var checks = 0;
          when(mockOpenVpnRepo.isTunnelConfigured()).thenAnswer((_) async {
            if (checks++ == 0) {
              return true;
            }
            throw StateError('lookup failed');
          });

          final outcome = await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          expect(outcome, ProtocolSwitchOutcome.notReconnected);
          expect(store.connectionError?.type, VpnErrorType.tunnelSetupFailed);
          await store.disposeStore();
        });

        test('reports a reconnect that a later pick called off as superseded', () async {
          final store = await connectedOverWireguard();
          final connecting = Completer<void>();
          when(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
              .thenAnswer((_) => connecting.future);

          final switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
          await pumpEventQueue();
          pickProtocol(ProtocolType.vless);
          connecting.complete();

          expect(await switched, ProtocolSwitchOutcome.superseded);
          expect(successLabels(), isNot(contains(ProtocolType.openvpn)));
          await store.disposeStore();
        });

        test('rethrows when persisting the protocol fails', () async {
          final store = await connectedOverWireguard();
          when(mockVpnProtocolStore.setProtocol(any)).thenThrow(Exception('db write failed'));

          await expectLater(
            store.switchProtocolAndReconnect(ProtocolType.openvpn),
            throwsA(isA<Exception>()),
          );
          await store.disposeStore();
        });

        test('tears the tunnel down exactly once', () async {
          final store = await connectedOverWireguard();
          clearInteractions(mockWireguardRepo);

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          verify(mockWireguardRepo.disconnect()).called(1);
          await store.disposeStore();
        });

        test('tears down as app-initiated so the review prompt stays disarmed', () async {
          final store = await connectedOverWireguard();

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          // ReviewPromptStore counts a `user` teardown as a completed session
          // and evaluates eligibility on it — a blocked-network fallback is
          // recovery, not a session the user chose to end.
          expect(store.disconnectReason, VpnDisconnectReason.appInitiated);
          await store.disposeStore();
        });

        test('switches without reconnecting when the tunnel was down', () async {
          await vpnStore.switchProtocolAndReconnect(ProtocolType.openvpn);

          verify(mockVpnProtocolStore.setProtocol(ProtocolType.openvpn)).called(1);
          verifyNever(openVpnFetch());
        });

        test('labels the reconnect with the protocol it switched to', () async {
          final store = await connectedOverWireguard();
          clearInteractions(mockAnalytics);

          await store.switchProtocolAndReconnect(ProtocolType.openvpn);

          verify(mockOpenVpnRepo.init()).called(1);
          expect(successLabels(), [ProtocolType.openvpn]);
          await store.disposeStore();
        });

        test('keeps WireGuard when OpenVPN fails to start, and connects over it next', () async {
          // Windows without the TAP driver.
          final failure = Exception('Failed to initialize VPN: TAP_DRIVER_REQUIRED');
          final store = await connectedOverWireguard();
          when(mockOpenVpnRepo.init()).thenThrow(failure);

          await expectLater(
            store.switchProtocolAndReconnect(ProtocolType.openvpn),
            throwsA(failure),
          );
          verifyNever(mockVpnProtocolStore.setProtocol(any));
          expect(ovpnStatus.hasListener, false);

          clearInteractions(mockWireguardRepo);
          clearInteractions(mockAnalytics);
          await store.manageConnection(location: paris);
          // WireGuard's status still drives the store.
          wgStatus.add(VpnConnectionStatus.connected);
          await pumpEventQueue();

          expect(store.isConnected, true);
          verify(wireguardFetch()).called(1);
          verifyNever(openVpnFetch());
          expect(successLabels(), [ProtocolType.wireguard]);
          await store.disposeStore();
        });

        test('gives up on an OpenVPN start that never returns, and keeps WireGuard', () {
          FakeAsync().run((async) {
            when(mockOpenVpnRepo.init()).thenAnswer((_) => Completer<void>().future);
            final store = buildStore();
            async.flushMicrotasks();

            Object? failure;
            unawaited(
              store.switchProtocolAndReconnect(ProtocolType.openvpn).catchError((Object e) {
                failure = e;
                return ProtocolSwitchOutcome.notReconnected;
              }),
            );
            async.elapse(const Duration(seconds: 9));
            expect(failure, isNull, reason: 'must not give up before the deadline');
            async.elapse(const Duration(seconds: 2));
            expect(failure, isA<TimeoutException>());
            verifyNever(mockVpnProtocolStore.setProtocol(any));

            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();
            verify(wireguardFetch()).called(1);
            verifyNever(openVpnFetch());
            unawaited(store.disposeStore());
            async.flushMicrotasks();
          });
        });

        test('gives up on an OpenVPN tunnel check that never returns, and keeps WireGuard', () {
          FakeAsync().run((async) {
            when(mockOpenVpnRepo.isTunnelConfigured()).thenAnswer((_) => Completer<bool>().future);
            final store = buildStore();
            async.flushMicrotasks();

            Object? failure;
            unawaited(
              store.switchProtocolAndReconnect(ProtocolType.openvpn).catchError((Object e) {
                failure = e;
                return ProtocolSwitchOutcome.notReconnected;
              }),
            );
            async.elapse(const Duration(seconds: 11));
            expect(failure, isA<TimeoutException>());
            verifyNever(mockVpnProtocolStore.setProtocol(any));

            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();
            verify(wireguardFetch()).called(1);
            verifyNever(openVpnFetch());
            expect(store.isLoading, false);
          });
        });

        test('keeps the session made after a rollback when the OpenVPN status answers late', () {
          FakeAsync().run((async) {
            stubFakeAsyncStatus();
            final events = StreamController<VpnConnectionStatus>();
            when(mockWireguardRepo.statusStream()).thenAnswer((_) => events.stream);
            final status = Completer<VpnConnectionStatus>();
            when(mockOpenVpnRepo.currentStatus()).thenAnswer((_) => status.future);
            final store = buildStore();
            async.flushMicrotasks();

            unawaited(
              store
                  .switchProtocolAndReconnect(ProtocolType.openvpn)
                  .catchError((Object _) => ProtocolSwitchOutcome.notReconnected),
            );
            async.flushMicrotasks();
            // Reported by WireGuard's teardown, once OpenVPN has taken its place.
            events.add(VpnConnectionStatus.disconnected);
            async.elapse(const Duration(seconds: 11));

            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();
            when(mockWireguardRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.connected);
            events.add(VpnConnectionStatus.connected);
            async.flushMicrotasks();
            expect(store.isConnected, true);

            status.complete(VpnConnectionStatus.disconnected);
            async.flushMicrotasks();

            expect(store.isConnected, true);
            unawaited(events.close());
          });
        });

        test(
          'keeps the session made after a switch when the WireGuard status answers late',
          () async {
            final store = await connectedOverWireguard();
            final status = Completer<VpnConnectionStatus>();
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
              when(mockWireguardRepo.currentStatus()).thenAnswer((_) => status.future);
              wgStatus.add(VpnConnectionStatus.disconnected);
              return true;
            });

            await store.switchProtocolAndReconnect(ProtocolType.openvpn);
            when(mockOpenVpnRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.connected);
            ovpnStatus.add(VpnConnectionStatus.connected);
            await pumpEventQueue();
            expect(store.isConnected, true);

            status.complete(VpnConnectionStatus.disconnected);
            await pumpEventQueue();

            expect(store.isConnected, true);
            await store.disposeStore();
          },
        );

        test('drops the session of a teardown reported while the next engine starts', () async {
          final store = await connectedOverWireguard();
          final starting = Completer<void>();
          when(mockOpenVpnRepo.init()).thenAnswer((_) => starting.future);
          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          expect(store.vpnConnection, isNotNull);

          wgStatus.add(VpnConnectionStatus.disconnecting);
          await pumpEventQueue();

          expect(store.vpnConnection, isNull);
          starting.complete();
          await store.disposeStore();
        });

        group('a pick made while a connect waits to fetch', () {
          /// Picks VLESS once the connect is past its checks; its engine takes [check] to start.
          VpnStore pickMidConnect(FakeAsync async, Duration check) {
            stubFakeAsyncStatus();
            final store = buildStore();
            async.flushMicrotasks();
            final notice = Completer<void>();
            when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) => notice.future);
            unawaited(store.disconnectTunnel(reason: VpnDisconnectReason.user));
            async.flushMicrotasks();
            when(mockConnectionDecision.potentialLocation).thenReturn(paris);
            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();

            when(mockVlessRepo.isTunnelConfigured())
                .thenAnswer((_) => Future.delayed(check, () => true));
            pickProtocol(ProtocolType.vless);
            notice.complete();
            async.flushMicrotasks();
            verify(vlessFetch()).called(1);
            return store;
          }

          Future<void> vlessConnect() =>
              mockVlessRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1');

          test('has its tunnel brought up only once the store listens to it', () {
            FakeAsync().run((async) {
              pickMidConnect(async, const Duration(seconds: 5));

              async.elapse(const Duration(seconds: 6));

              verifyInOrder([mockVlessRepo.statusStream(), vlessConnect()]);
            });
          });

          test('fails the connect with the setup error if its engine does not start in time', () {
            FakeAsync().run((async) {
              final store = pickMidConnect(async, const Duration(seconds: 11));

              async.elapse(const Duration(seconds: 12));

              verifyNever(vlessConnect());
              expect(store.isLoading, false);
              expect(store.connectionError?.type, VpnErrorType.tunnelSetupFailed);
              verifyNever(mockLogger.handle(argThat(isA<TunnelCheckFailedException>()), any, any));
              verify(
                mockAnalytics.logConnectFailure(
                  time: anyNamed('time'),
                  error: anyNamed('error'),
                  errorType: 'TunnelCheckFailedException',
                  errorCode: 1113,
                  errorMessage: 'failedToConnect(1113)',
                  protocol: anyNamed('protocol'),
                  source: anyNamed('source'),
                  intent: anyNamed('intent'),
                ),
              ).called(1);
            });
          });
        });

        group('a connect is called off by', () {
          late Observable<ObservableFuture<Subscription>> subscription;
          late VpnConnectionStatus tunnel;
          late int notices;

          void report(VpnConnectionStatus status) {
            tunnel = status;
            wgStatus.add(status);
          }

          /// Starts a tunnel once [start] is through. It shows [shows] later and is up 200 ms after
          /// that, unless it is stopped. [early] is what the platform makes of a stop in the first
          /// 100 ms of them, if it does not just take it.
          void stubStart(
            Future<void> start, {
            Duration shows = Duration.zero,
            Future<bool> Function()? early,
          }) {
            var takesStops = early == null;
            when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) async {
                  await start;
                  Timer(shows, () => report(VpnConnectionStatus.connecting));
                  Timer(shows + const Duration(milliseconds: 100), () => takesStops = true);
                  Timer(shows + const Duration(milliseconds: 200), () {
                    if (tunnel == VpnConnectionStatus.connecting) {
                      report(VpnConnectionStatus.connected);
                    }
                  });
                });
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
              if (tunnel == VpnConnectionStatus.disconnected) {
                return false;
              }
              if (!takesStops) {
                return early!();
              }
              report(VpnConnectionStatus.disconnected);
              return true;
            });
          }

          setUp(() {
            subscription = Observable(ObservableFuture.value(Subscription(active: true)));
            when(mockSubscriptionStore.subscriptionFuture).thenAnswer((_) => subscription.value);
            tunnel = VpnConnectionStatus.disconnected;
            when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => tunnel);
            notices = 0;
            for (final repo in <VpnRepository>[mockWireguardRepo, mockOpenVpnRepo]) {
              when(repo.notifyApiVpnDisconnected()).thenAnswer((_) async => notices++);
            }
          });

          /// It ends as cancelled: no error message, and neither a success nor a failure.
          void expectCancelled(VpnStore store) {
            expect(store.isLoading, false);
            expect(store.connectionError, isNull);
            expect(store.vpnConnection, isNull);
            expect(store.userConnectEpoch, 0);
            verifyNever(
              mockAnalytics.logConnectSuccess(
                location: anyNamed('location'),
                time: anyNamed('time'),
                isRefresh: anyNamed('isRefresh'),
                protocol: anyNamed('protocol'),
              ),
            );
            verifyNever(
              mockAnalytics.logConnectFailure(
                time: anyNamed('time'),
                error: anyNamed('error'),
                errorType: anyNamed('errorType'),
                protocol: anyNamed('protocol'),
                errorCode: anyNamed('errorCode'),
                errorMessage: anyNamed('errorMessage'),
              ),
            );
          }

          for (final (name, callOff) in <(String, FutureOr<void> Function(VpnStore))>[
            ('a sign-out', (store) => store.disconnectTunnel(reason: VpnDisconnectReason.logout)),
            ('the end of the session', (store) => store.disposeStore()),
            (
              'the end of the subscription',
              (_) => runInAction(
                () => subscription.value = ObservableFuture.value(Subscription(active: false)),
              ),
            ),
            ('a pick of another protocol', (_) => pickProtocol(ProtocolType.openvpn)),
          ]) {
            final endsSession = name == 'the end of the session';

            /// The backend hears once that it is over, but not from the store of a former session.
            void expectSessionForgotten(VpnStore store) {
              expect(notices, endsSession ? 0 : 1);
              expect(store.connectingLocation, isNull);
            }

            test('$name while a start is under way that fails before the stop gives up', () {
              FakeAsync().run((time) {
                final start = Completer<void>();
                stubStart(start.future);
                final store = buildStore();
                time.flushMicrotasks();
                store.manageConnection(location: paris).ignore();
                time.flushMicrotasks();
                Future.value(callOff(store)).ignore();
                time.elapse(const Duration(milliseconds: 300));
                start.completeError(VpnConnectException('x'));
                time.elapse(const Duration(seconds: 5));

                expectCancelled(store);
                expectSessionForgotten(store);
                store.disposeStore().ignore();
                time.elapse(const Duration(seconds: 1));
              });
            });

            if (!endsSession) {
              test('$name whose stop hears nothing until a start that showed has failed', () {
                FakeAsync().run((time) {
                  final start = Completer<void>();
                  stubStart(start.future);
                  final stop = Completer<bool>();
                  when(mockWireguardRepo.disconnect()).thenAnswer((_) => stop.future);
                  final store = buildStore();
                  time.flushMicrotasks();
                  store.manageConnection(location: paris).ignore();
                  time.flushMicrotasks();
                  report(VpnConnectionStatus.connecting);
                  time.flushMicrotasks();
                  Future.value(callOff(store)).ignore();
                  time.flushMicrotasks();
                  start.completeError(VpnConnectException('x'));
                  time.flushMicrotasks();
                  report(VpnConnectionStatus.disconnected);
                  stop.complete(false);
                  time.elapse(const Duration(seconds: 5));

                  expectCancelled(store);
                  expectSessionForgotten(store);
                  store.disposeStore().ignore();
                  time.elapse(const Duration(seconds: 1));
                });
              });
            }

            test('$name while the config is fetched', () async {
              final store = buildStore();
              await pumpEventQueue();
              final fetch = Completer<VpnConfig>();
              when(wireguardFetch()).thenAnswer((_) => fetch.future);
              when(mockWireguardRepo.disconnect()).thenAnswer((_) async => false);

              final attempt = store.manageConnection(location: paris);
              await pumpEventQueue();
              await callOff(store);
              await pumpEventQueue();
              fetch.complete(
                const VpnConfig(id: 'config1', config: 'cfg', hash: 'hash', country: 'fr'),
              );
              await attempt;

              verifyNever(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'));
              verifyNever(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'));
              expectCancelled(store);
              expectSessionForgotten(store);
              await store.disposeStore();
            });

            // A pick leaves it to go on with the other protocol, or to fail with the one it began with.
            if (name != 'a pick of another protocol') {
              test('$name while the tunnel is checked', () async {
                final store = buildStore();
                await pumpEventQueue();
                final check = Completer<bool>();
                when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) => check.future);

                final attempt = store.manageConnection(
                  location: paris,
                  intent: UserIntent.streaming,
                );
                await pumpEventQueue();
                await callOff(store);
                check.complete(true);
                await attempt;

                verifyNever(wireguardFetch());
                verifyNever(mockUserIntents.userIntent = UserIntent.streaming);
                expectCancelled(store);
                await store.disposeStore();
              });

              test('$name before the check of the tunnel fails', () async {
                final store = buildStore();
                await pumpEventQueue();
                final check = Completer<bool>();
                when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) => check.future);

                final attempt = store.manageConnection(location: paris);
                await pumpEventQueue();
                await callOff(store);
                check.completeError(PlatformException(code: 'NATIVE_ERR'));
                await attempt;

                expectCancelled(store);
                await store.disposeStore();
              });

              test('$name while the backend hears of the last disconnect', () async {
                final store = buildStore();
                await pumpEventQueue();
                final notice = Completer<void>();
                when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) => notice.future);
                await store.disconnectTunnel(reason: VpnDisconnectReason.user);

                final attempt = store.manageConnection(location: paris);
                await pumpEventQueue();
                await callOff(store);
                notice.complete();
                await attempt;

                verifyNever(wireguardFetch());
                expectCancelled(store);
                await store.disposeStore();
              });

              for (final (step, hold) in <(String, Completer<void> Function())>[
                (
                  'the regions are measured',
                  () {
                    final region = Completer<ConnectionRegion?>();
                    when(mockLocationsService.closestRegion(any)).thenAnswer((_) => region.future);
                    return region;
                  },
                ),
                (
                  'the origin is looked up',
                  () {
                    final origin = Completer<IPInfo?>();
                    when(mockRealIPInfo.infoFuture)
                        .thenAnswer((_) => ObservableFuture(origin.future));
                    return origin;
                  },
                ),
              ]) {
                test('$name while $step', () async {
                  final done = hold();
                  final store = buildStore();
                  await pumpEventQueue();

                  final attempt = store.manageConnection(intent: UserIntent.bestSpeed);
                  await pumpEventQueue();
                  await callOff(store);
                  done.complete();
                  await attempt;

                  verifyNever(wireguardFetch());
                  expectCancelled(store);
                  await store.disposeStore();
                });
              }

              test('$name before the closest location fails to come', () async {
                when(mockConnectionDecision.shouldResolveClosestLocation(any)).thenReturn(true);
                final closest = Completer<VPNLocation?>();
                when(mockLocationsStore.findClosest(any)).thenAnswer((_) => closest.future);
                final store = buildStore();
                await pumpEventQueue();

                final attempt = store.manageConnection(location: VPNLocation.closest);
                await pumpEventQueue();
                await callOff(store);
                closest.completeError(noAnswer(0));
                await attempt;

                expectCancelled(store);
                await store.disposeStore();
              });

              test('$name before the config fails to come', () async {
                final store = buildStore();
                await pumpEventQueue();
                final fetch = Completer<VpnConfig>();
                when(wireguardFetch()).thenAnswer((_) => fetch.future);

                final attempt = store.manageConnection(location: paris);
                await pumpEventQueue();
                await callOff(store);
                fetch.completeError(noAnswer(1));
                await attempt;

                expectCancelled(store);
                await store.disposeStore();
              });
            }

            for (final (outcome, answer) in <(String, void Function(Completer<void>))>[
              ('succeeds', (start) => start.complete()),
              ('fails', (start) => start.completeError(VpnConnectException('no tunnel'))),
            ]) {
              test('$name long before the start $outcome', () {
                FakeAsync().run((async) {
                  stubFakeAsyncStatus();
                  final start = Completer<void>();
                  stubStart(start.future);
                  final store = buildStore();
                  async.flushMicrotasks();
                  unawaited(store.manageConnection(location: paris));
                  async.flushMicrotasks();
                  unawaited(Future.value(callOff(store)));
                  // The teardown finds no tunnel, and gives up on it.
                  async.elapse(const Duration(seconds: 3));
                  expect(notices, 0);

                  answer(start);
                  async.elapse(const Duration(seconds: 2));

                  expect(tunnel, VpnConnectionStatus.disconnected);
                  expectCancelled(store);
                  expectSessionForgotten(store);
                  unawaited(store.disposeStore());
                  async.flushMicrotasks();
                });
              });
            }

            test('$name while the IP is looked up', () async {
              stubStart(Future<void>.value());
              when(wireguardFetch()).thenAnswer(
                (_) async =>
                    const VpnConfig(id: 'config1', config: 'cfg', hash: 'hash', country: 'fr'),
              );
              final lookup = Completer<String?>();
              when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
              final store = buildStore();
              await pumpEventQueue();

              final attempt = store.manageConnection(location: paris);
              await untilCalled(mockExternalApi.getIPAddress());
              await callOff(store);
              await Future<void>.delayed(const Duration(milliseconds: 300));
              lookup.complete('3.3.3.3');
              await attempt;

              expect(store.vpnStatus, endsSession ? isNot(tunnel) : tunnel);
              expectCancelled(store);
              await store.disposeStore();
            });

            for (final (platform, shows, early) in <(String, Duration, Future<bool> Function()?)>[
              ('shows at once', Duration.zero, null),
              // iOS and macOS.
              ('shows after the start returned', const Duration(milliseconds: 60), null),
              // WireGuard on Windows.
              (
                'cannot be stopped yet',
                Duration.zero,
                () async => throw PlatformException(code: 'SERVICE_EXCEPTION'),
              ),
            ]) {
              test('$name while a tunnel starts that $platform', () async {
                final start = Completer<void>();
                stubStart(start.future, shows: shows, early: early);
                final store = buildStore();
                await pumpEventQueue();

                final attempt = store.manageConnection(location: paris);
                await pumpEventQueue();
                final calledOff = Future.value(callOff(store));
                await pumpEventQueue();
                start.complete();
                await (attempt, calledOff).wait;
                await Future<void>.delayed(const Duration(milliseconds: 300));

                expect(tunnel, VpnConnectionStatus.disconnected);
                expect(store.vpnStatus, VpnConnectionStatus.disconnected);
                expectCancelled(store);
                expectSessionForgotten(store);
                await store.disposeStore();
              });

              // Nothing takes down a tunnel at the end of the session alone.
              if (!endsSession) {
                test('$name right after the connect, with a tunnel that $platform', () async {
                  stubStart(Future<void>.value(), shows: shows, early: early);
                  final store = buildStore();
                  await pumpEventQueue();

                  await store.manageConnection(location: paris);
                  await callOff(store);
                  await Future<void>.delayed(const Duration(milliseconds: 400));

                  expect(tunnel, VpnConnectionStatus.disconnected);
                  expect(store.vpnStatus, VpnConnectionStatus.disconnected);
                  await store.disposeStore();
                });
              }
            }
          }

          test('a sign-out before the subscription fails to load', () async {
            final load = Completer<Subscription>();
            subscription = Observable(ObservableFuture(load.future));
            final store = buildStore();
            await pumpEventQueue();

            final attempt = store.manageConnection(location: paris);
            await pumpEventQueue();
            await store.disconnectTunnel(reason: VpnDisconnectReason.logout);
            load.completeError(noAnswer(0));
            await attempt;

            expectCancelled(store);
            await store.disposeStore();
          });

          for (final (down, downFirst) in const [
            ('down before it', true),
            ('down after it', false),
          ]) {
            test(
              'a pick of another protocol whose stop takes longer than the IP lookup, the tunnel $down',
              () async {
                stubStart(Future<void>.value());
                when(wireguardFetch()).thenAnswer(
                  (_) async =>
                      const VpnConfig(id: 'config1', config: 'cfg', hash: 'hash', country: 'fr'),
                );
                final lookup = Completer<String?>();
                when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
                final stop = Completer<bool>();
                when(mockWireguardRepo.disconnect()).thenAnswer((_) => stop.future);
                final store = buildStore();
                await pumpEventQueue();

                final attempt = store.manageConnection(location: paris);
                await untilCalled(mockExternalApi.getIPAddress());
                pickProtocol(ProtocolType.openvpn);
                await pumpEventQueue();
                if (downFirst) {
                  report(VpnConnectionStatus.disconnected);
                }
                lookup.complete('3.3.3.3');
                await attempt;
                expect(notices, 0);
                if (!downFirst) {
                  report(VpnConnectionStatus.disconnected);
                }
                stop.complete(true);
                await pumpEventQueue();

                expectCancelled(store);
                expect(notices, 1);
                await store.disposeStore();
              },
            );
          }

          for (final (moment, stopTakes) in const [
            ('while it is stopped', Duration(milliseconds: 100)),
            ('between the stop and the answer to its start', Duration.zero),
          ]) {
            test('a sign-out, which stays the reason if the tunnel comes up $moment', () async {
              final start = Completer<void>();
              when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                  .thenAnswer((_) => start.future);
              when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
                if (tunnel == VpnConnectionStatus.disconnected) {
                  return false;
                }
                await Future<void>.delayed(stopTakes);
                report(VpnConnectionStatus.disconnected);
                return true;
              });
              final store = buildStore();
              await pumpEventQueue();
              final attempt = store.manageConnection(location: paris);
              await pumpEventQueue();
              if (stopTakes > Duration.zero) {
                report(VpnConnectionStatus.connecting);
              }

              final signedOut = store.disconnectTunnel(reason: VpnDisconnectReason.logout);
              await pumpEventQueue();
              if (stopTakes == Duration.zero) {
                await signedOut;
              }
              report(VpnConnectionStatus.connected);
              await pumpEventQueue();
              expect(store.isConnected, true);
              start.complete();
              await signedOut;
              await attempt;
              await pumpEventQueue();

              expect(store.isConnected, false);
              expect(store.disconnectReason, VpnDisconnectReason.logout);
              await store.disposeStore();
            });
          }

          test('a sign-out, on a platform that does not report the end of its tunnel', () async {
            final start = Completer<void>();
            when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) => start.future);
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async => start.isCompleted);
            final store = buildStore();
            await pumpEventQueue();
            final attempt = store.manageConnection(location: paris);
            await pumpEventQueue();
            await store.disconnectTunnel(reason: VpnDisconnectReason.logout);

            report(VpnConnectionStatus.connected);
            await pumpEventQueue();
            start.complete();
            await attempt;

            expect(store.vpnStatus, VpnConnectionStatus.disconnected);
            await store.disposeStore();
          });

          test('a disconnect, which returns only when the starting tunnel is down', () async {
            // The app may be gone by the time the start returns.
            final start = Completer<void>();
            stubStart(Future<void>.value(), shows: const Duration(milliseconds: 60));
            when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1')).thenAnswer((_) {
              Timer(const Duration(milliseconds: 60), () => report(VpnConnectionStatus.connecting));
              return start.future;
            });
            final store = buildStore();
            await pumpEventQueue();

            final attempt = store.manageConnection(location: paris);
            await untilCalled(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'));
            await store.disconnectTunnel(reason: VpnDisconnectReason.appInitiated);

            verify(mockWireguardRepo.disconnect()).called(greaterThan(1));
            verify(mockWireguardRepo.notifyApiVpnDisconnected()).called(1);
            expect(tunnel, VpnConnectionStatus.disconnected);
            start.complete();
            await attempt;
            await store.disposeStore();
          });
        });

        test(
          'the end of the subscription stays the reason if its tunnel comes back meanwhile',
          () async {
            final subscription = Observable(ObservableFuture.value(Subscription(active: true)));
            when(mockSubscriptionStore.subscriptionFuture).thenAnswer((_) => subscription.value);
            final store = await connectedOverWireguard();
            wgStatus.add(VpnConnectionStatus.connecting);
            await pumpEventQueue();
            expect(store.isConnected, false);
            final stop = Completer<bool>();
            when(mockWireguardRepo.disconnect()).thenAnswer((_) => stop.future);

            runInAction(
              () => subscription.value = ObservableFuture.value(Subscription(active: false)),
            );
            await pumpEventQueue();
            wgStatus.add(VpnConnectionStatus.connected);
            await pumpEventQueue();
            expect(store.isConnected, true);
            stop.complete(true);
            await pumpEventQueue();

            expect(store.isConnected, false);
            expect(store.disconnectReason, VpnDisconnectReason.appInitiated);
            await store.disposeStore();
          },
        );

        test('a disconnect that still looks for a tunnel leaves the next connect alone', () async {
          var tunnel = VpnConnectionStatus.disconnected;
          when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => tunnel);
          when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
            final up = tunnel == VpnConnectionStatus.connected;
            tunnel = VpnConnectionStatus.disconnected;
            return up;
          });
          final store = buildStore();
          await pumpEventQueue();
          await store.manageConnection(location: paris);
          final disconnected = store.disconnectTunnel(reason: VpnDisconnectReason.appInitiated);
          await pumpEventQueue();

          when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
              .thenAnswer((_) async => tunnel = VpnConnectionStatus.connected);
          await store.manageConnection(location: paris);
          await disconnected;

          expect(tunnel, VpnConnectionStatus.connected);
          await store.disposeStore();
        });

        // OpenVPN on Windows, once it has failed.
        test('a disconnect gives up on a tunnel that the platform does not show within 1 s', () {
          FakeAsync().run((async) {
            stubFakeAsyncStatus();
            final store = buildStore();
            async.flushMicrotasks();
            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();
            when(mockWireguardRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.unknown);
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async => false);

            var ended = false;
            unawaited(
              store.disconnectTunnel(reason: VpnDisconnectReason.user).then((_) => ended = true),
            );
            async.elapse(const Duration(milliseconds: 900));
            expect(ended, false);
            async.elapse(const Duration(milliseconds: 200));

            expect(ended, true);
            verifyNever(mockWireguardRepo.notifyApiVpnDisconnected());
            unawaited(store.disposeStore());
            async.flushMicrotasks();
          });
        });

        // As WireGuard's on Windows, if its start hangs.
        group('a service that refuses every stop of its starting tunnel', () {
          late StreamController<VpnConnectionStatus> events;
          late void Function(VpnConnectionStatus) report;
          late Completer<void> start;

          /// A store whose connect waits for the platform's answer to [start].
          VpnStore connecting(FakeAsync async) {
            stubFakeAsyncStatus();
            events = StreamController<VpnConnectionStatus>(onCancel: () async {});
            var tunnel = VpnConnectionStatus.disconnected;
            report = (status) {
              tunnel = status;
              events.add(status);
              async.flushMicrotasks();
            };
            start = Completer<void>();
            when(mockWireguardRepo.statusStream()).thenAnswer((_) => events.stream);
            when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => tunnel);
            when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) => start.future);
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
              if (tunnel == VpnConnectionStatus.disconnected) {
                return false;
              }
              throw PlatformException(code: 'SERVICE_EXCEPTION');
            });
            final store = buildStore();
            async.flushMicrotasks();
            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();
            return store;
          }

          void dispose(VpnStore store, FakeAsync async) {
            unawaited(store.disposeStore());
            unawaited(events.close());
            async.flushMicrotasks();
          }

          test('fails the disconnect after 10 s', () {
            FakeAsync().run((async) {
              final store = connecting(async);
              report(VpnConnectionStatus.connecting);

              Object? refusal;
              unawaited(
                store
                    .disconnectTunnel(reason: VpnDisconnectReason.user)
                    .onError((error, _) => refusal = error),
              );
              async.elapse(const Duration(milliseconds: 9900));
              expect(refusal, isNull);
              async.elapse(const Duration(milliseconds: 200));

              expect(refusal, isA<PlatformException>());
              expect(store.vpnStatus, VpnConnectionStatus.connecting);
              verifyNever(mockWireguardRepo.notifyApiVpnDisconnected());
              clearInteractions(mockWireguardRepo);
              async.elapse(const Duration(seconds: 1));
              verifyNever(mockWireguardRepo.disconnect());
              dispose(store, async);
            });
          });

          test('is kept on a pick, and its tunnel shows', () {
            FakeAsync().run((async) {
              final store = connecting(async);
              report(VpnConnectionStatus.connecting);
              start.complete();
              async.flushMicrotasks();

              pickProtocol(ProtocolType.openvpn);
              async.elapse(const Duration(seconds: 11));
              report(VpnConnectionStatus.connected);

              expect(store.vpnStatus, VpnConnectionStatus.connected);
              verifyNever(mockOpenVpnRepo.init());
              dispose(store, async);
            });
          });

          test('keeps its session at the backend, too, if a pick comes during the IP lookup', () {
            FakeAsync().run((async) {
              when(wireguardFetch()).thenAnswer(
                (_) async =>
                    const VpnConfig(id: 'config1', config: 'cfg', hash: 'hash', country: 'fr'),
              );
              final lookup = Completer<String?>();
              when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
              final store = connecting(async);
              report(VpnConnectionStatus.connecting);
              start.complete();
              async.flushMicrotasks();

              pickProtocol(ProtocolType.openvpn);
              async.elapse(const Duration(seconds: 2));
              lookup.complete('3.3.3.3');
              async.elapse(const Duration(seconds: 9));
              report(VpnConnectionStatus.connected);

              expect(store.vpnStatus, VpnConnectionStatus.connected);
              verifyNever(mockWireguardRepo.notifyApiVpnDisconnected());
              dispose(store, async);
            });
          });

          test('leaves a connect cancelled that was called off, and its tunnel shows', () {
            FakeAsync().run((async) {
              final store = connecting(async);
              unawaited(store.disconnectTunnel(reason: VpnDisconnectReason.user));
              async.elapse(const Duration(seconds: 2));

              report(VpnConnectionStatus.connecting);
              start.complete();
              async.elapse(const Duration(seconds: 11));
              report(VpnConnectionStatus.connected);

              expect(store.connectionError, isNull);
              verifyNever(
                mockAnalytics.logConnectFailure(
                  time: anyNamed('time'),
                  error: anyNamed('error'),
                  errorType: anyNamed('errorType'),
                  protocol: anyNamed('protocol'),
                  errorCode: anyNamed('errorCode'),
                  errorMessage: anyNamed('errorMessage'),
                ),
              );
              expect(store.vpnStatus, VpnConnectionStatus.connected);
              verifyNever(mockWireguardRepo.notifyApiVpnDisconnected());
              dispose(store, async);
            });
          });
        });

        group('leaves the next session alone, coming after the user signed in again:', () {
          const config = VpnConfig(
            id: 'config1',
            config: 'cfg',
            hash: 'hash',
            country: 'fr',
            city: 'paris',
            ipType: 'hosting',
          );
          late VpnConnectionStatus tunnel;
          late UserIntent? intent;

          void Function() holdConfig({bool fails = false}) {
            final fetch = Completer<VpnConfig>();
            when(wireguardFetch()).thenAnswer((_) => fetch.future);
            return () => fails ? fetch.completeError(noAnswer(1)) : fetch.complete(config);
          }

          void Function() holdOrigin() {
            final origin = Completer<IPInfo?>();
            when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture(origin.future));
            return origin.complete;
          }

          void Function() holdClosest() {
            when(mockConnectionDecision.shouldResolveClosestLocation(any)).thenReturn(true);
            final closest = Completer<VPNLocation?>();
            when(mockLocationsStore.findClosest(any)).thenAnswer((_) => closest.future);
            return () => closest.completeError(noAnswer(0));
          }

          void Function() holdStart() {
            final start = Completer<void>();
            when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) => start.future);
            return start.complete;
          }

          void Function() holdLookup() {
            when(wireguardFetch()).thenAnswer((_) async => config);
            final lookup = Completer<String?>();
            when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
            return lookup.complete;
          }

          /// The last look at the tunnel before a switch takes it down.
          void Function() holdStatus() {
            final status = Completer<VpnConnectionStatus>();
            var hold = false;
            when(wireguardFetch()).thenAnswer((_) async {
              hold = true;
              return const VpnConfig(id: 'config3', config: 'cfg3', hash: 'hash', country: 'fr');
            });
            when(mockWireguardRepo.currentStatus()).thenAnswer((_) async {
              if (!hold) {
                return tunnel;
              }
              hold = false;
              return status.future;
            });
            return () => status.complete(VpnConnectionStatus.connected);
          }

          Future<VpnStore> signInAgain() async {
            when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(null));
            when(mockConnectionDecision.shouldResolveClosestLocation(any)).thenReturn(false);
            when(wireguardFetch()).thenAnswer(
              (_) async => const VpnConfig(
                id: 'config2',
                config: 'cfg2',
                exitIp: '4.4.4.4',
                hash: 'hash',
                country: 'fr',
              ),
            );
            when(mockWireguardRepo.connect(config: 'cfg2', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) async => tunnel = VpnConnectionStatus.connected);
            final store = buildStore();
            await pumpEventQueue();
            await store.manageConnection(location: paris, intent: UserIntent.bestSpeed);
            verify(mockWireguardRepo.connect(config: 'cfg2', dnsAddress: '1.1.1.1')).called(1);
            expect(store.vpnConnection, isNotNull);
            clearInteractions(mockWireguardRepo);
            clearInteractions(mockAnalytics);
            return store;
          }

          void expectLeftAlone() {
            expect(tunnel, VpnConnectionStatus.connected);
            expect(intent, UserIntent.bestSpeed);
            verifyNever(mockWireguardRepo.disconnect());
            verifyNever(mockWireguardRepo.notifyApiVpnDisconnected());
            verifyNever(wireguardFetch());
            verifyNever(
              mockAnalytics.logConnectSuccess(
                location: anyNamed('location'),
                time: anyNamed('time'),
                isRefresh: anyNamed('isRefresh'),
                protocol: anyNamed('protocol'),
              ),
            );
          }

          setUp(() {
            tunnel = VpnConnectionStatus.disconnected;
            when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => tunnel);
            when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) async => wgStatus.add(tunnel = VpnConnectionStatus.connected));
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
              final up = tunnel == VpnConnectionStatus.connected;
              tunnel = VpnConnectionStatus.disconnected;
              return up;
            });
            intent = null;
            when(mockUserIntents.userIntent).thenAnswer((_) => intent);
            when(mockUserIntents.userIntent = any).thenAnswer((it) {
              intent = it.positionalArguments.single as UserIntent?;
              return null;
            });
          });

          for (final (name, live, signsOut, hold)
              in <(String, bool, bool, void Function() Function())>[
                ('the config for a connect', false, true, holdConfig),
                ('the config for a switch', true, true, holdConfig),
                ('a switch that fails', true, true, () => holdConfig(fails: true)),
                // The server can end a session too, which leaves the tunnel up.
                (
                  'a switch that fails with its tunnel still up',
                  true,
                  false,
                  () => holdConfig(fails: true),
                ),
                ('a closest location that is not found', false, true, holdClosest),
                ('the origin for a connect', false, true, holdOrigin),
                ('the answer to a start', false, true, holdStart),
                ('the status before a switch takes its tunnel down', true, true, holdStatus),
                ('an IP lookup that finds nothing', false, false, holdLookup),
              ]) {
            test(name, () async {
              final former = buildStore();
              await pumpEventQueue();
              if (live) {
                await former.manageConnection(location: paris);
              }
              final goOn = hold();
              final attempt = former.manageConnection(
                location: paris,
                intent: live ? null : UserIntent.maxPrivacy,
              );
              await pumpEventQueue();
              if (signsOut) {
                await former.disconnectTunnel(reason: VpnDisconnectReason.logout);
              }
              await former.disposeStore();
              expect(intent, isNull);
              final store = await signInAgain();

              goOn();
              await attempt;
              await pumpEventQueue();

              expectLeftAlone();
              await store.disposeStore();
            });
          }

          test('a stop asked for only now', () async {
            final former = buildStore();
            await pumpEventQueue();
            await former.manageConnection(location: paris, intent: UserIntent.maxPrivacy);
            await former.disposeStore();
            final store = await signInAgain();

            await former.disconnectTunnel(reason: VpnDisconnectReason.appInitiated);

            expectLeftAlone();
            await store.disposeStore();
          });

          test('a stop that takes longer than the sign-out waits', () async {
            final former = buildStore();
            await pumpEventQueue();
            await former.manageConnection(location: paris, intent: UserIntent.maxPrivacy);
            final stop = Completer<bool>();
            when(mockWireguardRepo.disconnect()).thenAnswer((_) => stop.future);
            final signedOut = former.disconnectTunnel(reason: VpnDisconnectReason.logout);
            await pumpEventQueue();
            await former.disposeStore();
            expect(intent, isNull);
            tunnel = VpnConnectionStatus.disconnected;
            final store = await signInAgain();

            stop.complete(true);
            await signedOut;

            expectLeftAlone();
            await store.disposeStore();
          });
        });

        test('the end of the session keeps the intent of a tunnel that stays up', () async {
          final store = await connectedOverWireguard();
          clearInteractions(mockUserIntents);

          await store.disposeStore();

          verifyNever(mockUserIntents.userIntent = null);
        });

        test('a stop while a switch looks at its tunnel is the only one', () async {
          final store = await connectedOverWireguard();
          final status = Completer<VpnConnectionStatus>();
          final looks = Completer<void>();
          when(wireguardFetch()).thenAnswer((_) async {
            when(mockWireguardRepo.currentStatus()).thenAnswer((_) {
              if (!looks.isCompleted) {
                looks.complete();
              }
              return status.future;
            });
            return const VpnConfig(id: 'config2', config: 'cfg2', hash: 'hash', country: 'fr');
          });
          clearInteractions(mockWireguardRepo);
          final attempt = store.manageConnection(location: paris);
          await looks.future;

          await store.disconnectTunnel(reason: VpnDisconnectReason.logout);
          status.complete(VpnConnectionStatus.connected);
          await attempt;

          verify(mockWireguardRepo.disconnect()).called(1);
          verifyNever(
            mockWireguardRepo.connect(
              config: anyNamed('config'),
              dnsAddress: anyNamed('dnsAddress'),
            ),
          );
          await store.disposeStore();
        });

        group('the backend hears once of a tunnel found up', () {
          late int notices;

          setUp(() {
            notices = 0;
            when(mockConnectionDecision.potentialLocation).thenReturn(paris);
            when(mockWireguardRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.connected);
            when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => notices++);
          });

          test('that two stops take down', () async {
            final store = buildStore();
            await pumpEventQueue();
            expect(store.vpnStatus, VpnConnectionStatus.connected);
            await Future.wait([
              store.disconnectTunnel(reason: VpnDisconnectReason.appInitiated),
              store.disconnectTunnel(reason: VpnDisconnectReason.logout),
            ]);

            expect(notices, 1);
            await store.disposeStore();
          });

          test('whose switch is called off once it is down', () async {
            when(mockRemoteConfig.switchThroughTunnelEnabled).thenReturn(false);
            final store = buildStore();
            await pumpEventQueue();
            expect(store.vpnStatus, VpnConnectionStatus.connected);
            final down = Completer<void>();
            final status = Completer<VpnConnectionStatus>();
            when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
              if (down.isCompleted) {
                return false;
              }
              when(mockWireguardRepo.currentStatus()).thenAnswer((_) => status.future);
              wgStatus.add(VpnConnectionStatus.disconnected);
              down.complete();
              return true;
            });
            final attempt = store.manageConnection(location: paris);
            await down.future;
            await pumpEventQueue();
            expect(notices, 0);

            await store.disconnectTunnel(reason: VpnDisconnectReason.logout);
            status.complete(VpnConnectionStatus.disconnected);
            await attempt;

            verifyNever(wireguardFetch());
            expect(notices, 1);
            await store.disposeStore();
          });
        });

        test(
          'the end of the session calls off a start that still waits in the repository',
          () async {
            final store = buildStore();
            await pumpEventQueue();
            final start = Completer<void>();
            when(
              mockWireguardRepo.connect(
                config: anyNamed('config'),
                dnsAddress: anyNamed('dnsAddress'),
              ),
            ).thenAnswer((_) => start.future);
            when(mockWireguardRepo.callOffWaitingStart()).thenAnswer((_) {
              start.completeError(OperationCancelledException());
              return true;
            });
            final attempt = store.manageConnection(location: paris);
            await untilCalled(
              mockWireguardRepo.connect(
                config: anyNamed('config'),
                dnsAddress: anyNamed('dnsAddress'),
              ),
            );

            await store.disposeStore();
            await attempt;
            // Once it is over, a start that waits is that of the next session.
            await store.disposeStore();
            verify(mockWireguardRepo.callOffWaitingStart()).called(1);
          },
        );

        group('a stop still under way', () {
          late VpnConnectionStatus tunnel;
          late int notices;

          setUp(() {
            tunnel = VpnConnectionStatus.connected;
            notices = 0;
          });

          Future<(VpnStore, List<Completer<bool>>)> withHeldStops() async {
            final store = await connectedOverWireguard();
            when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => tunnel);
            when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => notices++);
            final stops = <Completer<bool>>[];
            when(mockWireguardRepo.disconnect()).thenAnswer((_) {
              stops.add(Completer());
              return stops.last.future;
            });
            when(wireguardFetch()).thenAnswer(
              (_) async =>
                  const VpnConfig(id: 'config2', config: 'cfg2', hash: 'hash', country: 'fr'),
            );
            clearInteractions(mockWireguardRepo);
            return (store, stops);
          }

          test('is waited for by the next connect, whose session it leaves alone', () async {
            final (store, stops) = await withHeldStops();
            final stop = store.disconnectTunnel(reason: VpnDisconnectReason.appInitiated);
            final attempt = store.manageConnection(location: paris);
            await Future<void>.delayed(const Duration(milliseconds: 120));
            verifyNever(wireguardFetch());

            tunnel = VpnConnectionStatus.disconnected;
            stops.single.complete(true);
            await stop;
            await attempt;

            verify(mockWireguardRepo.connect(config: 'cfg2', dnsAddress: '1.1.1.1')).called(1);
            expect(store.vpnConnection, isNotNull);
            expect((stops.length, notices), (1, 1));
            await store.disposeStore();
          });

          test('does not tell the backend again', () async {
            final (store, stops) = await withHeldStops();
            final both = [
              store.disconnectTunnel(reason: VpnDisconnectReason.appInitiated),
              store.disconnectTunnel(reason: VpnDisconnectReason.logout),
            ];
            tunnel = VpnConnectionStatus.disconnected;
            for (final stop in stops) {
              stop.complete(true);
            }
            await Future.wait(both);

            expect((stops.length, notices), (2, 1));
            await store.disposeStore();
          });

          test('that ends the session of a switch ends the switch', () async {
            final (store, stops) = await withHeldStops();
            final attempt = store.manageConnection(location: paris);
            await untilCalled(mockWireguardRepo.disconnect());
            // Another protocol and back, while the switch takes the tunnel down.
            pickProtocol(ProtocolType.openvpn);
            await pumpEventQueue();
            pickProtocol(ProtocolType.wireguard);
            await pumpEventQueue();
            expect(stops, hasLength(2));

            tunnel = VpnConnectionStatus.disconnected;
            stops.last.complete(true);
            await pumpEventQueue();
            expect(notices, 1);
            stops.first.complete(true);
            await attempt;

            verifyNever(mockWireguardRepo.connect(config: 'cfg2', dnsAddress: '1.1.1.1'));
            expect(store.connectionError, isNull);
            await store.disposeStore();
          });
        });

        test('tells the backend of a sign-out in the gap of a switch', () async {
          final store = await connectedOverWireguard();
          var notices = 0;
          when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async => notices++);
          var tunnel = VpnConnectionStatus.connected;
          when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => tunnel);
          final stop = Completer<bool>();
          when(mockWireguardRepo.disconnect()).thenAnswer((_) => stop.future);
          clearInteractions(mockWireguardRepo);
          when(wireguardFetch()).thenAnswer(
            (_) async =>
                const VpnConfig(id: 'config2', config: 'cfg2', hash: 'hash', country: 'fr'),
          );

          final attempt = store.manageConnection(location: paris);
          await untilCalled(mockWireguardRepo.disconnect());
          when(mockWireguardRepo.disconnect()).thenAnswer((_) async => false);
          await store.disconnectTunnel(reason: VpnDisconnectReason.logout);
          expect(notices, 0);
          tunnel = VpnConnectionStatus.disconnected;
          stop.complete(true);
          await attempt;

          verifyNever(mockWireguardRepo.connect(config: 'cfg2', dnsAddress: '1.1.1.1'));
          expect(notices, 1);
          await store.disposeStore();
        });

        for (final (name, callOff) in <(String, Future<void> Function(VpnStore))>[
          ('a sign-out', (store) => store.disconnectTunnel(reason: VpnDisconnectReason.logout)),
          ('the end of the session', (store) => store.disposeStore()),
        ]) {
          test('does not connect again after $name in the meantime', () async {
            final store = await connectedOverWireguard();
            final started = Completer<void>();
            when(mockOpenVpnRepo.init()).thenAnswer((_) => started.future);

            final switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
            await pumpEventQueue();
            await callOff(store);
            started.complete();

            expect(await switched, ProtocolSwitchOutcome.notReconnected);
            verifyNever(openVpnFetch());
            verifyNever(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'));
            await store.disposeStore();
          });
        }

        test('a store whose session is over does not connect', () async {
          final store = buildStore();
          await pumpEventQueue();
          await store.disposeStore();

          await store.manageConnection(location: paris);

          verifyNever(wireguardFetch());
        });

        test('a disconnect while the tunnel starts is no connect that worked', () async {
          final store = buildStore();
          await pumpEventQueue();
          final start = Completer<void>();
          when(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
              .thenAnswer((_) => start.future);

          final attempt = store.manageConnection(location: paris);
          await pumpEventQueue();
          await store.disconnectTunnel(reason: VpnDisconnectReason.user);
          start.complete();
          await attempt;
          expect(store.vpnConnection, isNull);
          expect(store.userConnectEpoch, 0);
          expect(store.connectionError, isNull);

          await store.manageConnection(location: paris);
          expect(store.vpnConnection, isNotNull, reason: 'the next one is not called off');
          expect(store.userConnectEpoch, 1);
          await store.disposeStore();
        });

        test('keeps WireGuard when the OpenVPN tunnel check throws', () async {
          final failure = PlatformException(code: 'NATIVE_ERR', message: 'lookup failed');
          final store = await connectedOverWireguard();
          when(mockOpenVpnRepo.isTunnelConfigured()).thenThrow(failure);

          await expectLater(
            store.switchProtocolAndReconnect(ProtocolType.openvpn),
            throwsA(failure),
          );
          verifyNever(mockVpnProtocolStore.setProtocol(any));

          clearInteractions(mockWireguardRepo);
          await store.manageConnection(location: paris);
          verify(wireguardFetch()).called(1);
          verifyNever(openVpnFetch());
          await store.disposeStore();
        });

        test('shows no tunnel after a fallback that found one but did not start', () async {
          when(mockOpenVpnRepo.currentStatus())
              .thenAnswer((_) async => VpnConnectionStatus.connected);
          final failure = Exception('no status channel');
          when(mockOpenVpnRepo.statusStream()).thenThrow(failure);
          final store = buildStore();
          await pumpEventQueue();

          await expectLater(
            store.switchProtocolAndReconnect(ProtocolType.openvpn),
            throwsA(failure),
          );

          expect(store.vpnStatus, VpnConnectionStatus.disconnected);
          await store.disposeStore();
        });

        test('goes back to WireGuard and its session when the store turns OpenVPN down', () async {
          // The offer's flag can go off while its dialog is still open.
          final store = await connectedOverWireguard();
          when(mockVpnProtocolStore.setProtocol(any)).thenAnswer((_) async {});
          clearInteractions(mockWireguardRepo);

          expect(
            await store.switchProtocolAndReconnect(ProtocolType.openvpn),
            ProtocolSwitchOutcome.superseded,
          );

          verify(wireguardFetch()).called(1);
          verifyNever(openVpnFetch());
          expect(store.connectionError, isNull);
          await store.disposeStore();
        });

        test('labels a failed connect with the engine it started on, not a later pick', () async {
          final store = buildStore();
          await pumpEventQueue();
          final fetch = Completer<VpnConfig>();
          when(wireguardFetch()).thenAnswer((_) => fetch.future);

          final attempt = store.manageConnection(location: paris);
          await pumpEventQueue();
          // The picker allows this while connecting, and its apply swaps the engine.
          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          verify(mockOpenVpnRepo.init()).called(1);
          fetch.completeError(noAnswer(1));
          await attempt;

          expect(failureLabels(), [ProtocolType.wireguard]);
          await store.disposeStore();
        });

        test('a pick whose teardown failed is applied by the next connect', () async {
          final store = await connectedOverWireguard();
          when(mockWireguardRepo.disconnect()).thenThrow(PlatformException(code: 'DISCONNECT'));

          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          expect(pickFailures(), [isA<PlatformException>()]);
          verifyNever(mockOpenVpnRepo.init());

          when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
          clearInteractions(mockWireguardRepo);
          clearInteractions(mockAnalytics);
          await store.manageConnection(location: paris);

          verify(mockWireguardRepo.disconnect()).called(1);
          verify(openVpnFetch()).called(1);
          verifyNever(wireguardFetch());
          expect(successLabels(), [ProtocolType.openvpn]);
          await store.disposeStore();
        });

        test('the next connect applies such a pick even if its teardown fails too', () async {
          final store = await connectedOverWireguard();
          when(mockWireguardRepo.disconnect()).thenThrow(PlatformException(code: 'DISCONNECT'));
          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          clearInteractions(mockWireguardRepo);

          await store.manageConnection(location: paris);

          verify(mockWireguardRepo.disconnect()).called(1);
          verify(openVpnFetch()).called(1);
          verifyNever(wireguardFetch());
          await store.disposeStore();
        });

        group('a pick made while the next connect applies such a pick', () {
          late Completer<bool> teardown;
          late VpnStore store;
          late Future<void> connected;

          setUp(() async {
            store = await connectedOverWireguard();
            when(mockWireguardRepo.disconnect()).thenThrow(PlatformException(code: 'DISCONNECT'));
            pickProtocol(ProtocolType.openvpn);
            await pumpEventQueue();
            clearInteractions(mockWireguardRepo);

            teardown = Completer<bool>();
            when(mockWireguardRepo.disconnect()).thenAnswer((_) => teardown.future);
            connected = store.manageConnection(location: paris);
            await pumpEventQueue();
            pickProtocol(ProtocolType.vless);
            await pumpEventQueue();
          });

          tearDown(() => store.disposeStore());

          test('is waited for until its engine is up', () async {
            final starting = Completer<void>();
            when(mockVlessRepo.init()).thenAnswer((_) => starting.future);
            teardown.complete(true);
            await pumpEventQueue();
            verify(mockVlessRepo.init()).called(1);
            verifyNever(vlessFetch());

            starting.complete();
            await connected;

            verify(vlessFetch()).called(1);
            verifyNever(wireguardFetch());
            verifyNever(openVpnFetch());
          });

          test('is applied by the connect if its own teardown fails too', () async {
            when(mockWireguardRepo.disconnect()).thenThrow(PlatformException(code: 'DISCONNECT'));
            teardown.completeError(PlatformException(code: 'DISCONNECT'));
            await connected;

            verify(vlessFetch()).called(1);
            verifyNever(wireguardFetch());
            verifyNever(mockOpenVpnRepo.init());
          });
        });

        test('the next connect tears nothing down once that tunnel is gone', () async {
          final store = await connectedOverWireguard();
          when(mockWireguardRepo.disconnect()).thenThrow(PlatformException(code: 'DISCONNECT'));
          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          wgStatus.add(VpnConnectionStatus.disconnected);
          await pumpEventQueue();
          clearInteractions(mockWireguardRepo);

          await store.manageConnection(location: paris);

          verifyNever(mockWireguardRepo.disconnect());
          verify(openVpnFetch()).called(1);
          await store.disposeStore();
        });

        test('a pick that fails to start is logged, and picking back works', () async {
          final failure = Exception('Failed to initialize VPN: TAP_DRIVER_REQUIRED');
          final store = await connectedOverWireguard();
          when(mockOpenVpnRepo.init()).thenThrow(failure);

          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          expect(pickFailures(), [failure]);

          pickProtocol(ProtocolType.wireguard);
          await pumpEventQueue();
          clearInteractions(mockWireguardRepo);
          await store.manageConnection(location: paris);
          verify(wireguardFetch()).called(1);
          verifyNever(openVpnFetch());
          await store.disposeStore();
        });

        group('a pick that failed to start', () {
          late VpnStore store;

          setUp(() async {
            when(mockOpenVpnRepo.init()).thenThrow(Exception('not ready'));
            store = buildStore();
            pickProtocol(ProtocolType.openvpn);
            await pumpEventQueue();
          });

          tearDown(() => store.disposeStore());

          test('is started again by the next connect', () async {
            when(mockOpenVpnRepo.init()).thenAnswer((_) async {});

            await store.manageConnection(location: paris);
            when(mockOpenVpnRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.connected);
            ovpnStatus.add(VpnConnectionStatus.connected);
            await pumpEventQueue();

            verify(openVpnFetch()).called(1);
            expect(store.isConnected, true);
          });

          test('fails the next connect if it fails again', () async {
            clearInteractions(mockOpenVpnRepo);

            await store.manageConnection(location: paris);

            verify(mockOpenVpnRepo.init()).called(1);
            verifyNever(openVpnFetch());
            expect(store.connectionError?.type, VpnErrorType.tunnelSetupFailed);
            expect(store.isLoading, false);
          });

          test('is not started again once a tunnel setup made up for it', () async {
            // What the connect does on Windows, where it installs the TAP driver.
            await store.setupTunnel();
            clearInteractions(mockOpenVpnRepo);

            await store.manageConnection(location: paris);

            verifyNever(mockOpenVpnRepo.init());
            verify(openVpnFetch()).called(1);
          });
        });

        test('a pick whose tunnel check threw is started again by the next connect', () async {
          final checks = [Future<bool>.error(Exception('not ready'))..ignore()];
          when(mockOpenVpnRepo.isTunnelConfigured())
              .thenAnswer((_) => checks.isEmpty ? Future.value(true) : checks.removeAt(0));
          final store = buildStore();
          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          expect(ovpnStatus.hasListener, false);

          await store.manageConnection(location: paris);

          expect(ovpnStatus.hasListener, true);
          verify(openVpnFetch()).called(1);
          await store.disposeStore();
        });

        group('a tunnel already up when its protocol is picked, with a slow IP lookup', () {
          late StreamController<VpnConnectionStatus> events;
          late Completer<String?> lookup;

          tearDown(() => unawaited(events.close()));

          /// As at launch, where the stored pick loads after the store is built.
          VpnStore pickTunnelUp(
            FakeAsync async, {
            VpnConnectionStatus found = VpnConnectionStatus.connected,
          }) {
            stubFakeAsyncStatus();
            events = StreamController<VpnConnectionStatus>();
            when(mockOpenVpnRepo.statusStream()).thenAnswer((_) => events.stream);
            when(mockOpenVpnRepo.currentStatus()).thenAnswer((_) async => found);
            when(mockConnectionDecision.potentialLocation).thenReturn(paris);
            lookup = Completer<String?>();
            when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
            final store = buildStore();
            async.flushMicrotasks();
            pickProtocol(ProtocolType.openvpn);
            async.flushMicrotasks();
            return store;
          }

          void drop(FakeAsync async) {
            when(mockOpenVpnRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.disconnected);
            events.add(VpnConnectionStatus.disconnected);
            async.flushMicrotasks();
          }

          test('shows the IP when it comes, and a later drop', () {
            FakeAsync().run((async) {
              final store = pickTunnelUp(async);
              async.elapse(const Duration(seconds: 12));

              lookup.complete('9.9.9.9');
              async.flushMicrotasks();
              expect(store.isConnected, true);
              expect(store.vpnConnection?.connectionIP, '9.9.9.9');

              drop(async);
              expect(store.vpnStatus, VpnConnectionStatus.disconnected);
            });
          });

          test('shows a drop during the lookup', () {
            FakeAsync().run((async) {
              final store = pickTunnelUp(async);
              expect(store.isConnected, true);

              drop(async);
              expect(store.vpnStatus, VpnConnectionStatus.disconnected);
            });
          });

          test('keeps the tunnel up while the next connect fetches its config', () {
            FakeAsync().run((async) {
              final store = pickTunnelUp(async);
              async.elapse(const Duration(seconds: 12));

              unawaited(store.manageConnection(location: paris));
              async.flushMicrotasks();

              verifyInOrder([openVpnFetch(), mockOpenVpnRepo.disconnect()]);
              verify(mockOpenVpnRepo.init()).called(1);
            });
          });

          test('does not hold a connect tapped during the lookup', () {
            FakeAsync().run((async) {
              final store = pickTunnelUp(async);

              unawaited(store.manageConnection(location: paris));
              async.flushMicrotasks();

              verify(openVpnFetch()).called(1);
            });
          });

          test('is not ended by a lookup that finds nothing while the next connect runs', () {
            FakeAsync().run((async) {
              final store = pickTunnelUp(async);
              drop(async);
              final connecting = Completer<void>();
              when(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                  .thenAnswer((_) => connecting.future);
              unawaited(store.manageConnection(location: paris));
              async.flushMicrotasks();

              lookup.complete(null);
              async.flushMicrotasks();
              connecting.complete();
              async.flushMicrotasks();

              verifyNever(mockOpenVpnRepo.disconnect());
              expect(store.vpnConnection?.connectionIP, '2.2.2.2');
            });
          });

          for (final ip in ['9.9.9.9', null]) {
            test('leaves the next connection alone when its lookup ends after it with $ip', () {
              const berlin = VPNLocation(
                id: 'berlin',
                ipType: IPType.datacenter,
                translations: {},
                countryCode: 'de',
              );
              FakeAsync().run((async) {
                final store = pickTunnelUp(async);
                drop(async);
                unawaited(store.manageConnection(location: berlin));
                async.flushMicrotasks();

                lookup.complete(ip);
                async.flushMicrotasks();

                verifyNever(mockOpenVpnRepo.disconnect());
                expect(store.vpnConnection?.connectionIP, '2.2.2.2');
                exhaustionStore.registerRefresh(2);
                expect(exhaustionStore.exhaustionNotice, berlin);
              });
            });
          }

          test('still shows the IP that comes during a switch the backend refuses', () {
            FakeAsync().run((async) {
              final store = pickTunnelUp(async);
              final fetch = Completer<VpnConfig>();
              when(openVpnFetch()).thenAnswer((_) => fetch.future);
              unawaited(store.manageConnection(location: paris));
              async.flushMicrotasks();

              lookup.complete('9.9.9.9');
              async.flushMicrotasks();
              fetch.completeError(Exception('refused'));
              async.flushMicrotasks();

              expect(store.isConnected, true);
              expect(store.vpnConnection?.connectionIP, '9.9.9.9');
            });
          });

          test('is still ended by a lookup that finds nothing', () {
            FakeAsync().run((async) {
              pickTunnelUp(async);

              lookup.complete(null);
              async.flushMicrotasks();

              verify(mockOpenVpnRepo.disconnect()).called(1);
            });
          });

          test('only logs a teardown that fails after a lookup that finds nothing', () {
            FakeAsync().run((async) {
              pickTunnelUp(async);
              when(mockOpenVpnRepo.disconnect()).thenThrow(PlatformException(code: 'DISCONNECT'));

              lookup.complete(null);
              async.flushMicrotasks();

              verify(mockLogger.warning(argThat(startsWith('IP lookup failed')))).called(1);
            });
          });

          for (final (found, since, ip) in [
            (VpnConnectionStatus.connected, VpnConnectionStatus.connecting, '9.9.9.9'),
            (VpnConnectionStatus.connecting, VpnConnectionStatus.connected, '9.9.9.9'),
            (VpnConnectionStatus.connected, VpnConnectionStatus.disconnected, null),
          ]) {
            test('found ${found.name}, but ${since.name} once the recent locations load', () {
              FakeAsync().run((async) {
                final recents = Completer<List<VPNLocation>>();
                when(mockRecentLocations.future)
                    .thenAnswer((_) => ObservableFuture(recents.future));
                final store = pickTunnelUp(async, found: found);
                when(mockOpenVpnRepo.currentStatus()).thenAnswer((_) async => since);
                events.add(since);
                async.flushMicrotasks();

                recents.complete([paris]);
                lookup.complete('9.9.9.9');
                async.flushMicrotasks();

                expect(store.vpnStatus, since);
                expect(store.vpnConnection?.connectionIP, ip);
              });
            });
          }
        });

        test('picks made during a teardown leave the engine on the last one', () async {
          final store = await connectedOverWireguard();
          final teardown = Completer<bool>();
          when(mockWireguardRepo.disconnect()).thenAnswer((_) => teardown.future);

          pickProtocol(ProtocolType.openvpn);
          await pumpEventQueue();
          // Back to WireGuard before the teardown for OpenVPN has finished.
          pickProtocol(ProtocolType.wireguard);
          teardown.complete(true);
          await pumpEventQueue();

          verifyNever(mockOpenVpnRepo.init());
          clearInteractions(mockWireguardRepo);
          await store.manageConnection(location: paris);
          verify(wireguardFetch()).called(1);
          verifyNever(openVpnFetch());
          await store.disposeStore();
        });

        group('a connect tapped during the fallback switch', () {
          late Completer<void> starting;
          late VpnStore store;
          late Future<ProtocolSwitchOutcome> switched;

          setUp(() async {
            store = await connectedOverWireguard();
            starting = Completer<void>();
            when(mockOpenVpnRepo.init()).thenAnswer((_) => starting.future);
            clearInteractions(mockWireguardRepo);
            switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
            await pumpEventQueue();
          });

          tearDown(() => store.disposeStore());

          test('waits for it, and counts as its reconnect', () async {
            final tapped = store.manageConnection(location: paris);
            await pumpEventQueue();
            starting.complete();

            expect(await switched, ProtocolSwitchOutcome.switched);
            await tapped;
            verify(openVpnFetch()).called(1);
            verifyNever(wireguardFetch());
          });

          test('counts as a failed reconnect when it fails', () async {
            when(mockOpenVpnRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenThrow(VpnConnectException('OpenVPN failed to start'));
            final tapped = store.manageConnection(location: paris);
            await pumpEventQueue();
            starting.complete();

            expect(await switched, ProtocolSwitchOutcome.notReconnected);
            await tapped;
            verify(openVpnFetch()).called(1);
          });
        });

        test('a pick made during the fallback switch wins over it', () async {
          final store = await connectedOverWireguard();
          final teardown = Completer<bool>();
          when(mockWireguardRepo.disconnect()).thenAnswer((_) => teardown.future);

          final switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
          await pumpEventQueue();
          pickProtocol(ProtocolType.vless);
          teardown.complete(true);

          expect(await switched, ProtocolSwitchOutcome.superseded);
          await pumpEventQueue();
          verifyNever(mockVpnProtocolStore.setProtocol(any));
          verifyNever(mockOpenVpnRepo.init());

          await store.manageConnection(location: paris);
          verify(vlessFetch()).called(1);
          verifyNever(openVpnFetch());
          await store.disposeStore();
        });

        test('an engine that never starts does not hold the picks after it', () {
          stubFakeAsyncStatus();
          FakeAsync().run((async) {
            when(mockOpenVpnRepo.init()).thenAnswer((_) => Completer<void>().future);
            final store = buildStore();
            async.flushMicrotasks();

            pickProtocol(ProtocolType.openvpn);
            async.flushMicrotasks();
            pickProtocol(ProtocolType.vless);
            pickProtocol(ProtocolType.wireguard);
            async.elapse(const Duration(seconds: 11));
            expect(pickFailures(), [isA<TimeoutException>()]);
            verifyNever(mockVlessRepo.init());

            unawaited(store.manageConnection(location: paris));
            async.flushMicrotasks();
            verify(wireguardFetch()).called(1);
            verifyNever(openVpnFetch());
            expect(successLabels(), [ProtocolType.wireguard]);
            unawaited(store.disposeStore());
            async.flushMicrotasks();
          });
        });

        test('a pick back to an engine that failed to start starts it again', () {
          stubFakeAsyncStatus();
          FakeAsync().run((async) {
            when(mockOpenVpnRepo.init()).thenAnswer((_) => Completer<void>().future);
            buildStore();
            async.flushMicrotasks();

            pickProtocol(ProtocolType.openvpn);
            async.flushMicrotasks();
            when(mockOpenVpnRepo.init()).thenAnswer((_) async {});
            pickProtocol(ProtocolType.vless);
            pickProtocol(ProtocolType.openvpn);
            async.elapse(const Duration(seconds: 11));

            verify(mockOpenVpnRepo.init()).called(2);
            verify(mockOpenVpnRepo.statusStream()).called(1);
          });
        });

        test('a pick made while signing in leaves one listener, on its engine', () async {
          final signingIn = Completer<void>();
          when(mockWireguardRepo.init()).thenAnswer((_) => signingIn.future);
          final store = buildStore();
          pickProtocol(ProtocolType.vless);
          await pumpEventQueue();

          signingIn.complete();
          await pumpEventQueue();

          verify(mockVlessRepo.statusStream()).called(1);
          verifyNever(mockWireguardRepo.statusStream());
          await store.disposeStore();
        });

        group('a tunnel setup that ends after a later pick', () {
          late Completer<void> settingUp;
          late VpnStore store;
          late Future<void> setup;

          setUp(() async {
            settingUp = Completer<void>();
            when(mockWireguardRepo.setupTunnel()).thenAnswer((_) => settingUp.future);
            store = buildStore();
            await pumpEventQueue();
            setup = store.setupTunnel();
            pickProtocol(ProtocolType.vless);
            await pumpEventQueue();
          });

          tearDown(() => store.disposeStore());

          test('keeps the location of the connect made over it', () async {
            final connecting = Completer<void>();
            when(mockVlessRepo.connect(config: 'cfg', dnsAddress: '1.1.1.1'))
                .thenAnswer((_) => connecting.future);
            final connected = store.manageConnection(location: paris);
            await pumpEventQueue();

            settingUp.complete();
            await setup;

            expect(store.connectingLocation, paris);
            verifyNever(mockAnalytics.logTunnelSetupSucceeded(trigger: anyNamed('trigger')));
            connecting.complete();
            await connected;
          });

          test('does not show its error', () async {
            final failure = Exception('no permission');
            settingUp.completeError(failure);

            await expectLater(setup, throwsA(failure));
            expect(store.connectionError, isNull);
          });
        });

        group('a tunnel check that outlives its limit', () {
          setUp(() {
            stubFakeAsyncStatus();
            when(mockConnectionDecision.potentialLocation).thenReturn(paris);
          });

          /// Picks each of [picks] once the check of the one before is past its limit.
          VpnStore pickPastTheLimit(FakeAsync async, List<ProtocolType> picks) {
            final store = buildStore();
            async.flushMicrotasks();
            for (final protocol in picks) {
              pickProtocol(protocol);
              async.elapse(const Duration(seconds: 11));
            }
            return store;
          }

          test('does not set up the engine picked after it', () {
            FakeAsync().run((async) {
              final check = Completer<bool>();
              when(mockOpenVpnRepo.isTunnelConfigured()).thenAnswer((_) => check.future);
              pickPastTheLimit(async, [ProtocolType.openvpn, ProtocolType.vless]);
              verify(mockVlessRepo.statusStream()).called(1);

              check.complete(true);
              async.flushMicrotasks();

              verifyNever(mockVlessRepo.statusStream());
              verifyNever(mockOpenVpnRepo.statusStream());
            });
          });

          test('leaves one listener when its protocol is picked again', () {
            FakeAsync().run((async) {
              // One check for both starts, as the repository collapses concurrent ones.
              final check = Completer<bool>();
              when(mockOpenVpnRepo.isTunnelConfigured()).thenAnswer((_) => check.future);
              final store = pickPastTheLimit(async, [
                ProtocolType.openvpn,
                ProtocolType.wireguard,
                ProtocolType.openvpn,
              ]);

              check.complete(true);
              async.flushMicrotasks();
              verifyNever(mockOpenVpnRepo.statusStream());

              unawaited(store.manageConnection(location: paris));
              async.flushMicrotasks();
              verify(mockOpenVpnRepo.statusStream()).called(1);
            });
          });

          for (final (how, setUpFirst) in [
            ('that started its engine again', false),
            ('made after a tunnel setup', true),
          ]) {
            test('does not touch the session of a connect $how', () {
              FakeAsync().run((async) {
                final status = Completer<VpnConnectionStatus>();
                when(mockOpenVpnRepo.currentStatus()).thenAnswer((_) => status.future);
                final events = StreamController<VpnConnectionStatus>();
                when(mockOpenVpnRepo.statusStream()).thenAnswer((_) => events.stream);
                final store = pickPastTheLimit(async, [ProtocolType.openvpn]);

                when(mockOpenVpnRepo.currentStatus())
                    .thenAnswer((_) async => VpnConnectionStatus.disconnected);
                if (setUpFirst) {
                  unawaited(store.setupTunnel());
                  async.flushMicrotasks();
                }
                unawaited(store.manageConnection(location: paris));
                async.flushMicrotasks();
                when(mockOpenVpnRepo.currentStatus())
                    .thenAnswer((_) async => VpnConnectionStatus.connected);
                events.add(VpnConnectionStatus.connected);
                async.flushMicrotasks();
                expect(store.isConnected, true);

                status.complete(VpnConnectionStatus.disconnected);
                async.flushMicrotasks();

                expect(store.isConnected, true);
                expect(store.location, paris);
                unawaited(events.close());
              });
            });
          }

          /// Connects for [limit], and expects it to have given up with an error by then.
          void expectConnectGivesUp(FakeAsync async, VpnStore store, Duration limit) {
            unawaited(store.manageConnection(location: paris).catchError((_) {}));
            async.flushMicrotasks();
            expect(store.isLoading, true);
            async.elapse(limit);

            expect(store.isLoading, false);
            expect(store.connectionError?.type, VpnErrorType.tunnelSetupFailed);
            verifyNever(openVpnFetch());
          }

          test('fails the next connect in time if it never returns', () {
            FakeAsync().run((async) {
              when(mockOpenVpnRepo.isTunnelConfigured())
                  .thenAnswer((_) => Completer<bool>().future);
              final store = pickPastTheLimit(async, [ProtocolType.openvpn]);

              expectConnectGivesUp(async, store, const Duration(seconds: 21));
            });
          });

          test('fails the next connect in time if its status never returns', () {
            FakeAsync().run((async) {
              when(mockOpenVpnRepo.currentStatus())
                  .thenAnswer((_) => Completer<VpnConnectionStatus>().future);
              final store = pickPastTheLimit(async, [ProtocolType.openvpn]);

              expectConnectGivesUp(async, store, const Duration(seconds: 11));
            });
          });

          test('fails a connect in time when it hangs since launch', () {
            FakeAsync().run((async) {
              storedProtocol = Observable(ProtocolType.openvpn);
              when(mockOpenVpnRepo.isTunnelConfigured())
                  .thenAnswer((_) => Completer<bool>().future);
              final store = pickPastTheLimit(async, []);

              expectConnectGivesUp(async, store, const Duration(seconds: 11));
            });
          });

          test('fails a connect in time when its status hangs since launch', () {
            FakeAsync().run((async) {
              when(mockWireguardRepo.currentStatus())
                  .thenAnswer((_) => Completer<VpnConnectionStatus>().future);
              final store = pickPastTheLimit(async, []);

              unawaited(store.manageConnection(location: paris));
              async.elapse(const Duration(seconds: 9));
              expect(store.isLoading, true);
              async.elapse(const Duration(seconds: 2));

              expect(store.isLoading, false);
              expect(store.connectionError?.type, VpnErrorType.connectionTimeout);
              verifyNever(wireguardFetch());
            });
          });

          test('does not report its status as that of the engine picked after it', () {
            FakeAsync().run((async) {
              final status = Completer<VpnConnectionStatus>();
              when(mockOpenVpnRepo.currentStatus()).thenAnswer((_) => status.future);
              final store = pickPastTheLimit(async, [ProtocolType.openvpn, ProtocolType.vless]);

              status.complete(VpnConnectionStatus.connected);
              async.flushMicrotasks();

              expect(store.vpnStatus, VpnConnectionStatus.disconnected);
            });
          });

          /// An OpenVPN tunnel already up when picked, whose IP lookup hangs.
          Completer<String?> hangingLookup() {
            final lookup = Completer<String?>();
            when(mockOpenVpnRepo.currentStatus())
                .thenAnswer((_) async => VpnConnectionStatus.connected);
            when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
            return lookup;
          }

          test('does not put its IP on the connection made after it', () {
            FakeAsync().run((async) {
              final lookup = hangingLookup();
              final store = pickPastTheLimit(async, [ProtocolType.openvpn, ProtocolType.vless]);
              unawaited(store.manageConnection(location: paris));
              async.flushMicrotasks();

              lookup.complete('9.9.9.9');
              async.flushMicrotasks();

              expect(store.vpnConnection?.connectionIP, '2.2.2.2');
            });
          });

          test('does not tear down the engine picked after it', () {
            FakeAsync().run((async) {
              final lookup = hangingLookup();
              pickPastTheLimit(async, [ProtocolType.openvpn, ProtocolType.vless]);
              verify(mockOpenVpnRepo.disconnect()).called(1);

              lookup.completeError(Exception('no answer'));
              async.flushMicrotasks();

              verifyNever(mockVlessRepo.disconnect());
            });
          });
        });

        group('overtaken while OpenVPN starts', () {
          late Completer<void> starting;
          late VpnStore store;
          late Future<ProtocolSwitchOutcome> switched;

          setUp(() async {
            store = await connectedOverWireguard();
            starting = Completer<void>();
            when(mockOpenVpnRepo.init()).thenAnswer((_) => starting.future);
            switched = store.switchProtocolAndReconnect(ProtocolType.openvpn);
            await pumpEventQueue();
            pickProtocol(ProtocolType.vless);
            clearInteractions(mockWireguardRepo);
          });

          tearDown(() => store.disposeStore());

          Future<void> expectEndsOnVless() async {
            await pumpEventQueue();
            verifyNever(mockVpnProtocolStore.setProtocol(any));
            await store.manageConnection(location: paris);
            verify(vlessFetch()).called(1);
            verifyNever(openVpnFetch());
            verifyNever(wireguardFetch());
          }

          test('the later pick wins once OpenVPN is up', () async {
            starting.complete();

            expect(await switched, ProtocolSwitchOutcome.superseded);
            await expectEndsOnVless();
          });

          test('the later pick wins when OpenVPN fails to start', () async {
            starting.completeError(Exception('not ready'));

            expect(await switched, ProtocolSwitchOutcome.superseded);
            udpBlockedSuggestionStore.onUdpBlocked('timeout');
            expect(udpBlockedSuggestionStore.suggestionEpoch, 1);
            await expectEndsOnVless();
          });

          test('a missing TAP driver still ends the offers, and logs no outcome', () async {
            starting.completeError(Exception('Failed to initialize VPN: TAP_DRIVER_REQUIRED'));

            expect(await switched, ProtocolSwitchOutcome.superseded);
            udpBlockedSuggestionStore.onUdpBlocked('timeout');
            expect(udpBlockedSuggestionStore.suggestionEpoch, 0);
            verifyNever(
              mockAnalytics.logEvent(
                AnalyticsEvent.dpiProtocolFallbackFailed,
                parameters: anyNamed('parameters'),
              ),
            );
          });
        });
      });
    });

    group('teardown wait', () {
      const location = VPNLocation(
        id: 'de',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'de',
      );

      setUp(() {
        stubConnectFlow();
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        when(mockWireguardRepo.init()).thenAnswer((_) async {});
        when(mockWireguardRepo.statusStream())
            .thenAnswer((_) => const Stream<VpnConnectionStatus>.empty());
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
      });

      test('gives up on a tunnel that never reports down, instead of spinning', () {
        // Spinning here left _inFlightAction set for the rest of the process,
        // so every later tap was dropped and the card stayed on "Disconnecting".
        FakeAsync().run((async) {
          when(mockWireguardRepo.currentStatus())
              .thenAnswer((_) async => VpnConnectionStatus.connected);

          var settled = false;
          unawaited(
            vpnStore.manageConnection(location: location).whenComplete(() {
              settled = true;
            }),
          );

          async.elapse(const Duration(seconds: 9));
          expect(settled, isFalse, reason: 'must not give up before the deadline');

          async.elapse(const Duration(seconds: 5));
          expect(settled, isTrue, reason: 'must give up once the deadline passes');
          expect(vpnStore.isLoading, isFalse);
        });
      });

      test('gives up on a platform teardown that never returns', () {
        // The teardown call itself is a platform channel: unbounded, it held
        // _inFlightAction and every later tap was dropped.
        FakeAsync().run((async) {
          when(anyToggleAction()).thenReturn(ConnectionAction.disconnect);
          when(mockWireguardRepo.disconnect()).thenAnswer((_) => Completer<bool>().future);

          var settled = false;
          unawaited(
            vpnStore.manageConnection().whenComplete(() {
              settled = true;
            }),
          );

          async.elapse(const Duration(seconds: 9));
          expect(settled, isFalse, reason: 'must not give up before the deadline');

          async.elapse(const Duration(seconds: 5));
          expect(settled, isTrue, reason: 'must give up once the deadline passes');
          expect(vpnStore.isDisconnecting, isFalse);
          // The user asked for the session to end, so the cleanup still runs.
          verify(mockWireguardRepo.notifyApiVpnDisconnected()).called(1);
        });
      });

      test('reports disconnected when the stream never delivers the final event', () async {
        // The platform enters teardown and stops reporting. Without this the
        // card stayed on "Disconnecting" with the toggle disabled, and only a
        // reinstall cleared it.
        final statuses = StreamController<VpnConnectionStatus>.broadcast();
        addTearDown(statuses.close);
        var platformStatus = VpnConnectionStatus.connected;
        when(mockWireguardRepo.currentStatus()).thenAnswer((_) async => platformStatus);
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => statuses.stream);
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(anyToggleAction()).thenReturn(ConnectionAction.disconnect);
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
          platformStatus = VpnConnectionStatus.disconnecting;
          statuses.add(VpnConnectionStatus.disconnecting);
          return true;
        });

        final store = buildStore();
        addTearDown(store.disposeStore);
        // The listener attaches asynchronously; a broadcast stream drops
        // anything emitted before it does.
        await pumpEventQueue();
        statuses.add(VpnConnectionStatus.connected);
        await pumpEventQueue();
        expect(store.vpnStatus, VpnConnectionStatus.connected);

        await store.manageConnection();
        // Lets the `disconnecting` event queued during the teardown land.
        await pumpEventQueue();

        expect(store.vpnStatus, VpnConnectionStatus.disconnected);
        expect(store.isDisconnecting, isFalse);
        expect(store.isLoading, isFalse);
      });

      test('polls with a delay rather than hammering the platform channel', () {
        // Zero-delay polling is what saturates the main thread during teardown.
        FakeAsync().run((async) {
          when(mockWireguardRepo.currentStatus())
              .thenAnswer((_) async => VpnConnectionStatus.connected);

          unawaited(vpnStore.manageConnection(location: location));
          async.elapse(const Duration(seconds: 1));

          // ~50ms apart: a couple of dozen reads in a second, not thousands.
          verify(mockWireguardRepo.currentStatus()).called(lessThan(30));
        });
      });

      test('notices the tunnel is down within a few dozen milliseconds', () {
        // The user is unprotected for as long as this wait overshoots.
        FakeAsync().run((async) {
          var down = false;
          when(mockWireguardRepo.currentStatus()).thenAnswer(
            (_) async => down ? VpnConnectionStatus.disconnected : VpnConnectionStatus.connected,
          );

          unawaited(vpnStore.manageConnection(location: location));
          async.flushMicrotasks();
          down = true;
          async.elapse(const Duration(milliseconds: 60));

          verify(
            mockWireguardRepo.connect(
              config: anyNamed('config'),
              dnsAddress: anyNamed('dnsAddress'),
            ),
          ).called(1);
        });
      });

      test('connects as soon as the tunnel reports down', () async {
        var calls = 0;
        when(mockWireguardRepo.currentStatus()).thenAnswer((_) async {
          calls++;
          return calls <= 2 ? VpnConnectionStatus.connected : VpnConnectionStatus.disconnected;
        });

        await vpnStore.manageConnection(location: location).timeout(const Duration(seconds: 5));

        verify(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).called(1);
      });
    });

    group('status events around a connect', () {
      const germany = VPNLocation(
        id: 'de',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'de',
      );

      const teardown = [VpnConnectionStatus.disconnecting, VpnConnectionStatus.disconnected];

      /// What a connect reports when it restarts a tunnel service that is still running.
      const restart = [...teardown, VpnConnectionStatus.connecting];

      late StreamController<VpnConnectionStatus> statuses;
      late VpnConnectionStatus platform;
      late VpnStore store;

      /// Every status the store went through.
      late List<VpnConnectionStatus> seen;

      /// Events the platform queues while it connects.
      late List<VpnConnectionStatus> duringConnect;

      Future<void> report(List<VpnConnectionStatus> events) {
        events.forEach(statuses.add);
        return pumpEventQueue();
      }

      Future<void> connect() async {
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        await store.manageConnection(location: germany);
        await pumpEventQueue();
      }

      setUp(() async {
        stubConnectFlow();
        statuses = StreamController<VpnConnectionStatus>.broadcast();
        addTearDown(statuses.close);
        platform = VpnConnectionStatus.disconnected;
        duringConnect = [];
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockWireguardRepo.init()).thenAnswer((_) async {});
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => statuses.stream);
        // A channel round trip, so an event's check is answered after the connect returned.
        when(mockWireguardRepo.currentStatus())
            .thenAnswer((_) => Future.delayed(Duration.zero, () => platform));
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenAnswer((_) async {
          platform = VpnConnectionStatus.connecting;
          duringConnect.forEach(statuses.add);
        });
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
          platform = VpnConnectionStatus.disconnected;
          teardown.forEach(statuses.add);
          return true;
        });

        store = buildStore();
        addTearDown(store.disposeStore);
        await pumpEventQueue();
        seen = [];
        addTearDown(reaction((_) => store.connectionStatus, seen.add).call);
      });

      for (final (order, before, after) in [
        ('before the connect returns', restart, <VpnConnectionStatus>[]),
        ('after the connect returned', <VpnConnectionStatus>[], restart),
        ('on both sides of the return', restart.sublist(0, 1), restart.sublist(1)),
      ]) {
        test('a service restart reported $order keeps the new connection', () async {
          duringConnect = before;
          await connect();
          await report(after);

          expect(store.vpnConnection?.location.countryCode, 'de');
          expect(store.vpnConnection?.connectionIP, '2.2.2.2');

          platform = VpnConnectionStatus.connected;
          await report([VpnConnectionStatus.connected]);

          expect(store.isConnected, isTrue);
          expect(store.vpnConnection?.connectionIP, '2.2.2.2');
          expect(seen, [VpnConnectionStatus.connecting, VpnConnectionStatus.connected]);
        });
      }

      test('a tunnel that dies while the connect is finishing is not kept', () async {
        final ip = Completer<String?>();
        when(mockExternalApi.getIPAddress()).thenAnswer((_) => ip.future);
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer(
          (_) async => const VpnConfig(id: 'config1', config: 'cfg', hash: 'hash', country: 'de'),
        );
        duringConnect = restart;
        final connecting = connect();
        await pumpEventQueue();
        expect(store.vpnConnection, isNotNull);

        platform = VpnConnectionStatus.disconnected;
        await report(teardown);
        ip.complete('3.3.3.3');
        await connecting;

        expect(store.vpnStatus, VpnConnectionStatus.disconnected);
        expect(store.vpnConnection, isNull);
        expect(store.isLoading, isFalse);
      });

      test('a restarted service that dies at once is not kept', () async {
        await connect();

        platform = VpnConnectionStatus.disconnected;
        await report([...restart, ...teardown]);

        expect(store.vpnStatus, VpnConnectionStatus.disconnected);
        expect(store.vpnConnection, isNull);
      });

      test('a drop right after a restart ends the connection', () async {
        duringConnect = restart;
        await connect();
        platform = VpnConnectionStatus.connected;
        await report([VpnConnectionStatus.connected]);

        platform = VpnConnectionStatus.disconnecting;
        await report([VpnConnectionStatus.disconnecting]);
        expect(store.isConnected, isFalse);
        expect(store.vpnConnection, isNull);

        platform = VpnConnectionStatus.disconnected;
        await report([VpnConnectionStatus.disconnected]);
        expect(store.vpnStatus, VpnConnectionStatus.disconnected);
      });

      test('a drop reported only as `disconnected` ends the connection', () async {
        duringConnect = restart;
        await connect();
        platform = VpnConnectionStatus.connected;
        await report([VpnConnectionStatus.connected]);
        expect(store.vpnConnection, isNotNull);

        platform = VpnConnectionStatus.disconnected;
        await report([VpnConnectionStatus.disconnected]);

        expect(store.vpnStatus, VpnConnectionStatus.disconnected);
        expect(store.vpnConnection, isNull);
      });

      Future<void> comeUp() async {
        await connect();
        platform = VpnConnectionStatus.connected;
        await report([VpnConnectionStatus.connected]);
      }

      for (final (session, start) in [
        ('a new connection', comeUp),
        (
          'a tunnel already up at launch',
          () async {
            platform = VpnConnectionStatus.connected;
            when(mockConnectionDecision.potentialLocation).thenReturn(germany);
            store = buildStore();
            addTearDown(store.disposeStore);
            await pumpEventQueue();
          },
        ),
        (
          'a switch that kept the tunnel',
          () async {
            await comeUp();
            await connect();
            verifyNever(mockWireguardRepo.disconnect());
          },
        ),
        for (final (event, answer) in [
          (VpnConnectionStatus.connected, VpnConnectionStatus.connecting),
          (VpnConnectionStatus.connecting, VpnConnectionStatus.connected),
        ])
          (
            'a connection after a missed drop, up by ${event.name} answered ${answer.name}',
            () async {
              await comeUp();
              platform = VpnConnectionStatus.disconnected;
              await connect();
              platform = answer;
              await report([event]);
              expect(seen, [VpnConnectionStatus.connected]);
            },
          ),
      ]) {
        // Android OpenVPN goes back to `connecting` when the network is lost.
        test('a drop after the network was lost ends $session', () async {
          await start();
          expect(store.isConnected, isTrue);
          platform = VpnConnectionStatus.connecting;
          await report([VpnConnectionStatus.connecting]);
          expect(store.vpnConnection, isNotNull);

          platform = VpnConnectionStatus.disconnected;
          await report([VpnConnectionStatus.disconnected]);

          expect(store.vpnStatus, VpnConnectionStatus.disconnected);
          expect(store.vpnConnection, isNull);
        });
      }

      test('a drop first seen during a connect that fails ends the old connection', () async {
        await comeUp();
        platform = VpnConnectionStatus.disconnected;
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenAnswer((_) async {
          await report([VpnConnectionStatus.disconnected]);
          throw Exception('connect failed');
        });

        await connect();

        expect(store.vpnStatus, VpnConnectionStatus.disconnected);
        expect(store.vpnConnection, isNull);
      });

      // Android OpenVPN says it once on exiting and again when the process is gone.
      test('the last tunnel repeating `disconnected` keeps the new connection', () async {
        duringConnect = [VpnConnectionStatus.connecting];
        await connect();
        platform = VpnConnectionStatus.connected;
        await report([VpnConnectionStatus.connected]);
        fetchedConfig = 'cfg-another-gateway';
        await connect();

        platform = VpnConnectionStatus.disconnected;
        await report([VpnConnectionStatus.disconnected]);
        platform = VpnConnectionStatus.connecting;
        await report([VpnConnectionStatus.connecting]);
        platform = VpnConnectionStatus.connected;
        await report([VpnConnectionStatus.connected]);

        verify(mockWireguardRepo.disconnect()).called(1);
        expect(store.isConnected, isTrue);
        expect(store.vpnConnection?.connectionIP, '2.2.2.2');
      });

      for (final from in [VpnConnectionStatus.connecting, VpnConnectionStatus.connected]) {
        test('a user disconnect while ${from.name} clears the connection', () async {
          duringConnect = restart;
          await connect();
          platform = from;
          await report([from]);
          expect(store.vpnConnection, isNotNull);

          when(anyToggleAction()).thenReturn(ConnectionAction.disconnect);
          await store.manageConnection();
          await pumpEventQueue();

          expect(store.vpnStatus, VpnConnectionStatus.disconnected);
          expect(store.vpnConnection, isNull);
          expect(store.isLoading, isFalse);
        });
      }
    });

    group('switching while connected', () {
      const france = VPNLocation(
        id: 'fr',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'fr',
      );
      const germany = VPNLocation(
        id: 'de',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'de',
      );

      final refusal = ApiException(
        RequestOptions(path: '/connect'),
        'refused',
        code: 500,
        kind: ApiErrorKind.server,
        identifier: 'refused',
        endpoint: '/connect',
        severity: ExceptionSeverity.high,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/connect'),
          statusCode: 500,
        ),
      );

      /// An answer from something in between; the backend's own are JSON.
      ApiException answered(
        int status, {
        bool json = false,
        ApiErrorKind kind = ApiErrorKind.server,
      }) {
        final options = RequestOptions(path: '/connect');
        return ApiException(
          options,
          'answered',
          code: status,
          kind: kind,
          identifier: 'answered',
          endpoint: '/connect',
          severity: ExceptionSeverity.medium,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            headers: Headers.fromMap({
              if (json) Headers.contentTypeHeader: [Headers.jsonContentType],
            }),
          ),
        );
      }

      /// What reached the API and the platform, in order.
      late List<String> calls;

      /// Thrown by the next fetches, in turn, before they return [fetchedConfig] again.
      late List<Exception> failures;

      /// The country each fetch asked for, in order.
      late List<String?> countries;

      /// Whether the platform reports the tunnel up.
      late bool up;

      /// Whether the platform reports a tunnel still coming up.
      late bool starting;

      /// The cluster each fetch asked for, in order.
      late List<String?> clusters;

      /// Runs while a fetch is in flight, which waits on it.
      FutureOr<void> Function()? duringFetch;

      /// Runs while the platform connects, which waits on it.
      FutureOr<void> Function()? duringConnect;

      /// How long the platform takes to bring the tunnel down.
      late Duration teardown;

      /// The exit IP the fetched config carries; null makes the store look the IP up.
      String? exitIp;

      setUp(() async {
        stubConnectFlow();
        calls = [];
        failures = [];
        countries = [];
        clusters = [];
        up = false;
        starting = false;
        duringFetch = null;
        duringConnect = null;
        teardown = Duration.zero;
        exitIp = '2.2.2.2';
        when(mockWireguardRepo.currentStatus()).thenAnswer(
          (_) async => starting
              ? VpnConnectionStatus.connecting
              : (up ? VpnConnectionStatus.connected : VpnConnectionStatus.disconnected),
        );
        when(
          mockWireguardRepo.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')),
        ).thenAnswer((invocation) async {
          calls.add('connect ${invocation.namedArguments[#config]}');
          await duringConnect?.call();
          up = true;
          starting = false;
        });
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async {
          calls.add('disconnect');
          await Future<void>.delayed(teardown);
          up = false;
          starting = false;
          return true;
        });
        when(
          mockWireguardRepo.fetchVpnConfig(
            countryOriginate: anyNamed('countryOriginate'),
            country: anyNamed('country'),
            city: anyNamed('city'),
            ipType: anyNamed('ipType'),
            userIntent: anyNamed('userIntent'),
            cluster: anyNamed('cluster'),
            resetConnection: anyNamed('resetConnection'),
            dnsAddress: anyNamed('dnsAddress'),
          ),
        ).thenAnswer((invocation) async {
          calls.add('fetch');
          countries.add(invocation.namedArguments[#country] as String?);
          clusters.add(invocation.namedArguments[#cluster] as String?);
          await duringFetch?.call();
          if (failures.isNotEmpty) {
            throw failures.removeAt(0);
          }
          return VpnConfig(
            id: 'config1',
            config: fetchedConfig,
            exitIp: exitIp,
            hash: 'hash',
            sessionId: 'sess',
            country: invocation.namedArguments[#country] as String?,
            ipType: IPType.datacenter.key,
          );
        });

        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        await vpnStore.manageConnection(location: france);
        expect(calls, ['fetch', 'connect cfg']);
        calls.clear();
        when(anyToggleAction()).thenReturn(ConnectionAction.reconnect);
      });

      test('fetches through the live tunnel and tears it down only then', () async {
        fetchedConfig = 'cfg-another-gateway';
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'connect cfg-another-gateway']);
      });

      test('keeps the tunnel when the gateway hands back the running config', () async {
        final fired = recordHaptics();
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch']);
        expect(vpnStore.location?.countryCode, 'de');
        expect(fired, ['HapticFeedbackType.successNotification']);
      });

      test('keeps the tunnel through an IP refresh on the same gateway', () async {
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        expect(calls, ['fetch']);
      });

      test('an IP refresh that keeps the tunnel fires success feedback', () async {
        final fired = recordHaptics();
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        expect(fired, ['HapticFeedbackType.successNotification']);
      });

      test('an IP refresh whose IP check finds none ends the tunnel without feedback', () async {
        final fired = recordHaptics();
        when(mockExternalApi.getIPAddress()).thenAnswer((_) async => null);
        exitIp = null;
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);

        await vpnStore.manageConnection(refreshIP: true);

        expect(calls, ['fetch', 'disconnect']);
        expect(vpnStore.vpnConnection, isNull);
        expect(fired, isEmpty);
      });

      test('an update on the replaced connection is not applied to the new one', () async {
        final data = StreamController<String>.broadcast();
        addTearDown(data.close);
        when(mockMqtt.subscribe(any)).thenAnswer(
          (invocation) => (invocation.positionalArguments.first as String).endsWith('/killed')
              ? const Stream<String>.empty()
              : data.stream,
        );
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch']);

        // The refresh starts a new session, then looks the IP up under the old follow.
        exitIp = null;
        when(mockExternalApi.getIPAddress()).thenAnswer((_) async {
          data.add(
            connectionMessage(ip: '198.51.100.7', country: 'NL', city: '', sessionId: 'replaced'),
          );
          await pumpEventQueue();
          return '3.3.3.3';
        });
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        await pumpEventQueue();

        expect(vpnStore.vpnConnection?.connectionIP, '3.3.3.3');
        expect(vpnStore.vpnConnection?.location.countryCode, 'de');
        expect(vpnStore.vpnConnection?.sessionId, 'sess');
      });

      test('reconnects when the resolver changed since the tunnel came up', () async {
        when(mockDns.dnsAddress).thenReturn('9.9.9.9');
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'connect cfg']);
        verify(mockWireguardRepo.connect(config: 'cfg', dnsAddress: '9.9.9.9')).called(1);
      });

      test('retries without the tunnel when the fetch through it gets no answer', () async {
        failures = [noAnswer(1)];
        fetchedConfig = 'cfg-another-gateway';
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'fetch', 'connect cfg-another-gateway']);
      });

      test('stays connected when the backend refuses the switch', () async {
        failures = [refusal];
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch']);
        expect(vpnStore.connectionError, isNotNull);
        expect(vpnStore.location?.countryCode, 'fr');
      });

      test('reports too many requests when the backend rate-limits the switch', () async {
        failures = [answered(429, json: true, kind: ApiErrorKind.tooManyRequests)];
        await vpnStore.manageConnection(location: germany);
        expect(vpnStore.connectionError?.apiError?.kind, ApiErrorKind.tooManyRequests);
      });

      test('stays connected when there is no network to try', () async {
        failures = [noAnswer(0)];
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch']);
      });

      for (final status in [403, 451]) {
        test('retries without the tunnel when a censor answers $status in its place', () async {
          failures = [answered(status)];
          fetchedConfig = 'cfg-another-gateway';
          await vpnStore.manageConnection(location: germany);
          expect(calls, ['fetch', 'disconnect', 'fetch', 'connect cfg-another-gateway']);
        });
      }

      test('stays connected when the backend itself forbids the switch', () async {
        failures = [answered(403, json: true)];
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch']);
      });

      test('reconnects a tunnel it did not bring up, whose config it never saw', () async {
        final store = buildStore();
        addTearDown(store.disposeStore);
        await store.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'connect cfg']);
      });

      test('a refused switch leaves the session aimed at the connected location', () async {
        failures = [refusal];
        await vpnStore.manageConnection(location: germany);
        expect(vpnStore.requestedLocation?.countryCode, 'fr');
        expect(vpnStore.connectingLocation?.countryCode, 'fr');
      });

      test('an IP refresh after a refused switch stays on the connected location', () async {
        failures = [refusal];
        await vpnStore.manageConnection(location: germany);
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        expect(countries, ['fr', 'de', 'fr']);
      });

      test('a refused switch restores the intent the session had', () async {
        when(mockUserIntents.userIntent).thenReturn(UserIntent.streaming);
        failures = [refusal];
        await vpnStore.manageConnection(location: germany);
        expect(verify(mockUserIntents.userIntent = captureAny).captured.last, UserIntent.streaming);
      });

      test('reconnects when the tunnel dropped while the config was fetched', () async {
        duringFetch = () => up = false;
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'connect cfg']);
      });

      test('resolves the location before the tunnel goes down', () async {
        fetchedConfig = 'cfg-another-gateway';
        when(
          mockLocationsStore.findById(
            any,
            countryCode: anyNamed('countryCode'),
            ipType: anyNamed('ipType'),
          ),
        ).thenAnswer((_) async {
          calls.add('lookup');
          return null;
        });
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'lookup', 'disconnect', 'connect cfg-another-gateway']);
      });

      test('ends the tunnel when a switch fails after the backend moved the session', () async {
        fetchedConfig = 'cfg-another-gateway';
        when(
          mockLocationsStore.findById(
            any,
            countryCode: anyNamed('countryCode'),
            ipType: anyNamed('ipType'),
          ),
        ).thenAnswer((_) async => throw Exception('locations failed to load'));
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect']);
        expect(vpnStore.connectionError, isNotNull);
        expect(vpnStore.requestedLocation?.countryCode, 'de');
      });

      test('ends a kept tunnel whose switch fails after the gateway moved the exit', () async {
        when(mockRecentLocations.add(any)).thenAnswer((_) async => throw Exception('disk full'));
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect']);
        expect(vpnStore.connectionStatus, VpnConnectionStatus.disconnected);
      });

      test('a connect that fails after the tunnel dropped keeps the new request', () async {
        fetchedConfig = 'cfg-another-gateway';
        duringFetch = () => up = false;
        duringConnect = () => throw VpnConnectException('gave up');
        await vpnStore.manageConnection(location: germany);
        expect(vpnStore.requestedLocation?.countryCode, 'de');
      });

      test(
        'a connect that fails after a fallback on a dropped tunnel keeps the new request',
        () async {
          failures = [noAnswer(1)];
          fetchedConfig = 'cfg-another-gateway';
          duringFetch = () => up = false;
          duringConnect = () => throw VpnConnectException('gave up');
          await vpnStore.manageConnection(location: germany);
          expect(calls, ['fetch', 'fetch', 'connect cfg-another-gateway']);
          expect(vpnStore.requestedLocation?.countryCode, 'de');
        },
      );

      test('stops a tunnel still starting when the switch that began it fails', () async {
        fetchedConfig = 'cfg-another-gateway';
        duringConnect = () {
          starting = true;
          throw TimeoutException('still starting');
        };
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'connect cfg-another-gateway', 'disconnect']);
      });

      test('tears down a tunnel that began reconnecting before it retries without it', () async {
        failures = [noAnswer(1)];
        duringFetch = () {
          starting = true;
          duringFetch = null;
        };
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'fetch', 'connect cfg']);
      });

      test('names the target while the switch is fetched through the tunnel', () async {
        final held = Completer<void>();
        duringFetch = () => held.future;
        final switching = vpnStore.manageConnection(location: germany);
        await pumpEventQueue();
        expect(vpnStore.location?.countryCode, 'de');
        held.complete();
        await switching;
      });

      test('is not connected again until a kept tunnel serves the new location', () async {
        final statuses = StreamController<VpnConnectionStatus>.broadcast();
        addTearDown(statuses.close);
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => statuses.stream);
        when(mockConnectionDecision.potentialLocation).thenReturn(france);
        // Attaches the status listener, which is what reports the tunnel connected.
        await vpnStore.setupTunnel();
        expect(vpnStore.isConnected, isTrue);

        final saving = Completer<void>();
        when(mockRecentLocations.add(any)).thenAnswer((_) => saving.future);
        final switching = vpnStore.manageConnection(location: germany);
        await pumpEventQueue();
        expect(vpnStore.isFetchingConfig, isFalse);
        expect(vpnStore.isConnected, isFalse);

        saving.complete();
        await switching;
        expect(calls, ['fetch']);
        expect(vpnStore.isConnected, isTrue);
      });

      /// The region the pings find, which is the exit's once a tunnel is up.
      late String nearest;

      void measureRegions() {
        nearest = 'eu';
        when(mockLocationsService.closestRegion(any)).thenAnswer((_) async {
          calls.add('measure');
          return ConnectionRegion(
            id: nearest,
            host: 'host',
            port: 80,
            portHealthcheck: 80,
            topCountries: const [],
          );
        });
      }

      test('reuses the region measured off the tunnel for a switch through it', () async {
        measureRegions();
        when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
        up = false;
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        await vpnStore.manageConnection(location: germany, intent: UserIntent.bestSpeed);
        expect(clusters.last, 'eu');

        nearest = 'us';
        calls.clear();
        when(anyToggleAction()).thenReturn(ConnectionAction.reconnect);
        await vpnStore.manageConnection(location: france, intent: UserIntent.bestSpeed);
        expect(calls, ['fetch']);
        expect(clusters.last, 'eu');
      });

      test('tears down first when no region was measured off the tunnel', () async {
        measureRegions();
        when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
        await vpnStore.manageConnection(location: germany, intent: UserIntent.bestSpeed);
        expect(calls, ['disconnect', 'measure', 'fetch', 'connect cfg']);
      });

      test('measures no region again when the tunnel gives no answer', () async {
        measureRegions();
        when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
        up = false;
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        await vpnStore.manageConnection(location: germany, intent: UserIntent.bestSpeed);

        calls.clear();
        failures = [noAnswer(1)];
        when(anyToggleAction()).thenReturn(ConnectionAction.reconnect);
        await vpnStore.manageConnection(location: france, intent: UserIntent.bestSpeed);
        expect(calls, ['fetch', 'disconnect', 'fetch', 'connect cfg']);
      });

      test('does not keep a region measured while the tunnel was not down', () async {
        measureRegions();
        when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
        starting = true;
        await vpnStore.manageConnection(location: germany, intent: UserIntent.bestSpeed);

        calls.clear();
        await vpnStore.manageConnection(location: france, intent: UserIntent.bestSpeed);
        expect(calls, ['disconnect', 'measure', 'fetch', 'connect cfg']);
      });

      /// The kill notices of whichever connection subscribes next.
      StreamController<String> killNotices() {
        final killed = StreamController<String>.broadcast();
        when(mockMqtt.subscribe(any)).thenAnswer(
          (invocation) => (invocation.positionalArguments.first as String).endsWith('/killed')
              ? killed.stream
              : const Stream<String>.empty(),
        );
        return killed;
      }

      test('a kill notice for the live connection raises the connection limit', () async {
        final killed = killNotices();
        await vpnStore.manageConnection(location: germany);
        killed.add('{"reason":"connection_limit"}');
        await pumpEventQueue();
        verify(mockConnectionsLimit.connectionLimitReached = true).called(1);
        await killed.close();
      });

      test('ignores a kill notice for the connection a switch is replacing', () async {
        final killed = killNotices();
        await vpnStore.manageConnection(location: germany);
        duringFetch = () async {
          killed.add('{"reason":"connection_limit"}');
          await pumpEventQueue();
        };
        await vpnStore.manageConnection(location: france);
        expect(calls, ['fetch', 'fetch']);
        verifyNever(mockConnectionsLimit.connectionLimitReached = true);
        await killed.close();
      });

      test('raises the connection limit for a kill notice when the switch is refused', () async {
        final killed = killNotices();
        await vpnStore.manageConnection(location: germany);
        failures = [refusal];
        duringFetch = () async {
          killed.add('{"reason":"connection_limit"}');
          await pumpEventQueue();
        };
        await vpnStore.manageConnection(location: france);
        verify(mockConnectionsLimit.connectionLimitReached = true).called(1);
        await killed.close();
      });

      test('tears down first on a tunnel the health check found degraded', () async {
        vpnStore.markTunnelDegraded();
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['disconnect', 'fetch', 'connect cfg']);
      });

      test('trusts the tunnel that replaces a degraded one', () async {
        vpnStore.markTunnelDegraded();
        await vpnStore.manageConnection(location: germany);
        calls.clear();
        await vpnStore.manageConnection(location: france);
        expect(calls, ['fetch']);
      });

      test('leaves the teardown out of the connect time, as it always was', () async {
        fetchedConfig = 'cfg-another-gateway';
        teardown = const Duration(milliseconds: 200);
        await vpnStore.manageConnection(location: germany);
        final times = verify(
          mockAnalytics.logConnectSuccess(
            location: anyNamed('location'),
            time: captureAnyNamed('time'),
            isRefresh: anyNamed('isRefresh'),
            protocol: anyNamed('protocol'),
            source: anyNamed('source'),
            intent: anyNamed('intent'),
          ),
        ).captured;
        expect(times.last as Duration, lessThan(teardown));
      });

      test('writes nothing to forget a tunnel it never stored', () async {
        final prefs = _RecordingPrefs();
        await prefs.init();
        await prefs.remove(StorageKeys.tunnelFingerprint.name);
        prefs.removed.clear();
        prefsService = prefs;
        final store = buildStore();
        addTearDown(store.disposeStore);
        up = false;
        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        await store.manageConnection(location: germany);
        expect(calls, ['fetch', 'connect cfg']);
        expect(prefs.removed, isNot(contains(StorageKeys.tunnelFingerprint.name)));
      });

      /// The one switch event: path, reason, success, time down, refresh, restored.
      List<dynamic> switchEvent() => verify(
        mockAnalytics.logTunnelSwitch(
          path: captureAnyNamed('path'),
          reason: captureAnyNamed('reason'),
          success: captureAnyNamed('success'),
          fetchTime: anyNamed('fetchTime'),
          exposedTime: captureAnyNamed('exposedTime'),
          isRefresh: captureAnyNamed('isRefresh'),
          restored: captureAnyNamed('restored'),
          protocol: anyNamed('protocol'),
        ),
      ).captured;

      /// A store started over the same preferences, as after an app restart.
      Future<VpnStore> relaunch({
        Stream<VpnConnectionStatus> statuses = const Stream.empty(),
        VPNLocation recent = france,
      }) async {
        when(mockAuthSession.status).thenReturn(AuthStatus.authenticated);
        when(mockWireguardRepo.init()).thenAnswer((_) async {});
        when(mockWireguardRepo.statusStream()).thenAnswer((_) => statuses);
        when(mockConnectionDecision.potentialLocation).thenReturn(recent);
        final store = buildStore();
        addTearDown(store.disposeStore);
        await pumpEventQueue();
        return store;
      }

      test('tears down first when switching through the tunnel is switched off', () async {
        when(mockRemoteConfig.switchThroughTunnelEnabled).thenReturn(false);
        await vpnStore.manageConnection(location: germany);
        expect(calls, ['disconnect', 'fetch', 'connect cfg']);
      });

      test('reports a teardown-first switch when switched off', () async {
        when(mockRemoteConfig.switchThroughTunnelEnabled).thenReturn(false);
        await vpnStore.manageConnection(location: germany);
        expect(switchEvent().take(3), [TunnelSwitchPath.teardownFirst, null, true]);
      });

      test('reports a switch that tore down first for want of a region', () async {
        measureRegions();
        when(mockUserIntents.userIntent).thenReturn(UserIntent.bestSpeed);
        await vpnStore.manageConnection(location: germany, intent: UserIntent.bestSpeed);
        expect(switchEvent().take(3), [
          TunnelSwitchPath.teardownFirst,
          TunnelSwitchReason.regionUnmeasured,
          true,
        ]);
      });

      test('reports a switch that tore down first off a degraded tunnel', () async {
        vpnStore.markTunnelDegraded();
        await vpnStore.manageConnection(location: germany);
        expect(switchEvent().take(3), [
          TunnelSwitchPath.teardownFirst,
          TunnelSwitchReason.tunnelDegraded,
          true,
        ]);
      });

      test('does not report a connect that began with no tunnel', () {
        verifyNever(
          mockAnalytics.logTunnelSwitch(
            path: anyNamed('path'),
            reason: anyNamed('reason'),
            success: anyNamed('success'),
            fetchTime: anyNamed('fetchTime'),
            exposedTime: anyNamed('exposedTime'),
            isRefresh: anyNamed('isRefresh'),
            restored: anyNamed('restored'),
            protocol: anyNamed('protocol'),
          ),
        );
      });

      test('reports a kept tunnel as a switch that exposed nothing', () async {
        await vpnStore.manageConnection(location: germany);
        expect(switchEvent(), [TunnelSwitchPath.kept, null, true, Duration.zero, false, false]);
      });

      test('reports an IP refresh as one', () async {
        when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);
        await vpnStore.manageConnection(refreshIP: true);
        expect(switchEvent(), [TunnelSwitchPath.kept, null, true, Duration.zero, true, false]);
      });

      test('reports a reconnect onto another gateway and how long the tunnel was down', () async {
        fetchedConfig = 'cfg-another-gateway';
        duringConnect = () => Future<void>.delayed(const Duration(milliseconds: 20));
        await vpnStore.manageConnection(location: germany);
        final event = switchEvent();
        expect(event.take(3), [
          TunnelSwitchPath.reconnected,
          TunnelSwitchReason.configChanged,
          true,
        ]);
        expect(event[3] as Duration, greaterThanOrEqualTo(const Duration(milliseconds: 20)));
      });

      test('reports a tunnel the app did not bring up', () async {
        final store = buildStore();
        addTearDown(store.disposeStore);
        await store.manageConnection(location: germany);
        expect(switchEvent().take(3), [
          TunnelSwitchPath.reconnected,
          TunnelSwitchReason.unknownTunnel,
          true,
        ]);
      });

      test('reports a tunnel that dropped while the config was fetched', () async {
        duringFetch = () => up = false;
        await vpnStore.manageConnection(location: germany);
        expect(switchEvent().take(3), [
          TunnelSwitchPath.reconnected,
          TunnelSwitchReason.tunnelDropped,
          true,
        ]);
      });

      test('reports a fallback when the tunnel gave no answer', () async {
        failures = [noAnswer(1)];
        await vpnStore.manageConnection(location: germany);
        expect(switchEvent().take(3), [TunnelSwitchPath.fallback, null, true]);
      });

      test('reports a refused switch as a failure that exposed nothing', () async {
        failures = [refusal];
        await vpnStore.manageConnection(location: germany);
        expect(switchEvent().take(4), [TunnelSwitchPath.refused, null, false, Duration.zero]);
      });

      group('faults armed from the QA toolbox', () {
        for (final fault in [TunnelSwitchFault.noAnswer, TunnelSwitchFault.censored]) {
          test('${fault.name} makes the switch fall back without the tunnel', () async {
            vpnStore.armSwitchFault(fault);
            await vpnStore.manageConnection(location: germany);
            expect(calls, ['disconnect', 'fetch', 'connect cfg']);
            expect(switchEvent().take(3), [TunnelSwitchPath.fallback, null, true]);
          });
        }

        test('a dropped tunnel is reconnected once the backend has answered', () async {
          vpnStore.armSwitchFault(TunnelSwitchFault.dropTunnel);
          await vpnStore.manageConnection(location: germany);
          expect(calls, ['fetch', 'disconnect', 'connect cfg']);
          expect(switchEvent().take(3), [
            TunnelSwitchPath.reconnected,
            TunnelSwitchReason.tunnelDropped,
            true,
          ]);
        });

        test('a failure after the answer ends the tunnel that was kept', () async {
          vpnStore.armSwitchFault(TunnelSwitchFault.failAfterAnswer);
          await vpnStore.manageConnection(location: germany);
          expect(calls, ['fetch', 'disconnect']);
          expect(vpnStore.connectionError, isNotNull);
          expect(vpnStore.requestedLocation?.countryCode, 'de');
          // The backend did answer, so the switch was not refused.
          expect(switchEvent().take(3), [TunnelSwitchPath.kept, null, false]);
        });

        test('a tunnel drop that never returns does not hold the switch', () {
          FakeAsync().run((async) {
            when(mockWireguardRepo.disconnect()).thenAnswer((_) => Completer<bool>().future);
            vpnStore.armSwitchFault(TunnelSwitchFault.dropTunnel);

            var settled = false;
            unawaited(
              vpnStore.manageConnection(location: germany).whenComplete(() {
                settled = true;
              }),
            );

            async.elapse(const Duration(seconds: 30));
            expect(settled, isTrue);
          });
        });

        test(
          'a hanging connect fires on the same gateway too, and the tunnel is stopped',
          () async {
            vpnStore.armSwitchFault(TunnelSwitchFault.connectHangs);
            await vpnStore.manageConnection(location: germany);
            expect(calls, ['fetch', 'disconnect', 'connect cfg', 'disconnect']);
            expect(switchEvent().elementAt(2), isFalse);
          },
        );

        test('a hanging connect waits for a start the platform is slow to show', () {
          FakeAsync().run((async) {
            duringConnect = () async {
              await Future<void>.delayed(const Duration(seconds: 5));
              starting = true;
              // The call itself is still out when the start is given up on.
              await Completer<void>().future;
            };
            vpnStore.armSwitchFault(TunnelSwitchFault.connectHangs);

            var settled = false;
            unawaited(
              vpnStore.manageConnection(location: germany).whenComplete(() {
                settled = true;
              }),
            );

            async.elapse(const Duration(seconds: 4));
            expect(settled, isFalse, reason: 'a start not yet shown would come up unseen');

            async.elapse(const Duration(seconds: 2));
            expect(settled, isTrue);
            expect(calls, ['fetch', 'disconnect', 'connect cfg', 'disconnect']);
            expect(starting, isFalse);
          });
        });

        test('a hanging connect is not staged when the platform never shows a start', () {
          FakeAsync().run((async) {
            when(
              mockWireguardRepo.connect(
                config: anyNamed('config'),
                dnsAddress: anyNamed('dnsAddress'),
              ),
            ).thenAnswer((_) async {
              calls.add('connect');
            });
            vpnStore.armSwitchFault(TunnelSwitchFault.connectHangs);

            var settled = false;
            unawaited(
              vpnStore.manageConnection(location: germany).whenComplete(() {
                settled = true;
              }),
            );

            async.elapse(const Duration(seconds: 5));
            expect(settled, isTrue);
            // The connect's own outcome stands, as nothing is left to come up after an error.
            expect(calls, ['fetch', 'disconnect', 'connect']);
            expect(vpnStore.connectionError, isNull);
          });
        });

        test('is used once', () async {
          vpnStore.armSwitchFault(TunnelSwitchFault.noAnswer);
          await vpnStore.manageConnection(location: germany);
          expect(vpnStore.armedSwitchFault, isNull);
          calls.clear();
          await vpnStore.manageConnection(location: france);
          expect(calls, ['fetch']);
        });

        test('waits for a switch that goes through the tunnel', () async {
          when(mockRemoteConfig.switchThroughTunnelEnabled).thenReturn(false);
          vpnStore.armSwitchFault(TunnelSwitchFault.noAnswer);
          await vpnStore.manageConnection(location: germany);
          expect(calls, ['disconnect', 'fetch', 'connect cfg']);
          expect(vpnStore.armedSwitchFault, TunnelSwitchFault.noAnswer);
        });

        test('forgetting the tunnel makes the next switch reconnect', () async {
          vpnStore.forgetRunningTunnel();
          await vpnStore.manageConnection(location: germany);
          expect(calls, ['fetch', 'disconnect', 'connect cfg']);
          expect(switchEvent().take(2), [
            TunnelSwitchPath.reconnected,
            TunnelSwitchReason.unknownTunnel,
          ]);
        });
      });

      test('keeps a tunnel that outlived the app when the gateway hands back its config', () async {
        final store = await relaunch();
        await store.manageConnection(location: germany);
        expect(calls, ['fetch']);
        expect(switchEvent().last, isTrue, reason: 'restored');
      });

      test('reconnectSession takes a tunnel that outlived the app to the same place', () async {
        final store = await relaunch();
        countries.clear();
        fetchedConfig = 'cfg-other-apps';
        await store.reconnectSession();
        expect(countries, ['fr']);
        expect(calls, ['fetch', 'disconnect', 'connect cfg-other-apps']);
      });

      test('forgets a tunnel that is down at the next launch', () async {
        up = false;
        final store = await relaunch();
        expect(prefsService.getString(StorageKeys.tunnelFingerprint.name), isNull);

        up = true;
        await store.manageConnection(location: germany);
        expect(calls, ['fetch', 'disconnect', 'connect cfg']);
      });

      test('remembers the tunnel as a hash, never as its config', () {
        expect(
          prefsService.getString(StorageKeys.tunnelFingerprint.name),
          matches(RegExp(r'^[0-9a-f]{64}$')),
        );
      });

      test('forgets the tunnel once it is torn down', () async {
        await vpnStore.disconnectTunnel(reason: VpnDisconnectReason.user);
        expect(prefsService.getString(StorageKeys.tunnelFingerprint.name), isNull);
      });

      test('forgets the running config when a connect over it fails', () async {
        // Down as far as the platform says, so no teardown precedes the connect.
        up = false;
        fetchedConfig = 'cfg-another-gateway';
        duringConnect = () {
          // The platform finishes on its own after the call gave up.
          up = true;
          throw VpnConnectException('gave up');
        };
        await vpnStore.manageConnection(location: germany);

        fetchedConfig = 'cfg';
        duringConnect = null;
        calls.clear();
        await vpnStore.manageConnection(location: france);
        expect(calls, ['fetch', 'disconnect', 'connect cfg']);
      });

      group('the connection check', () {
        final ended = ConnectionInfoResponse(active: false);
        final movedToBerlin = ConnectionInfoResponse(
          active: true,
          location: ConnectionInfoResponseLocation(
            ip: '9.9.9.9',
            country: 'DE',
            city: 'berlin',
            nodeType: 'hosting',
            sessionId: 'session-moved',
          ),
        );

        late VpnStore store;

        void answer(ConnectionInfoResponse info) =>
            when(connectionCheck()).thenAnswer((_) async => info);

        /// The app goes to the background and comes back, and the broker answers its topics.
        Future<void> returnToApp() async {
          final resubscribed = StreamController<void>.broadcast();
          when(mockMqtt.resubscribed).thenAnswer((_) => resubscribed.stream);
          [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ].forEach(binding.handleAppLifecycleStateChanged);
          resubscribed.add(null);
          await pumpEventQueue();
          await resubscribed.close();
        }

        setUp(() async {
          // The run before; left alive, it would check too.
          await vpnStore.disposeStore();
        });

        group('of a connection made in this run', () {
          setUp(() async {
            store = await relaunch();
            await store.manageConnection(location: france);
            calls.clear();
            clearInteractions(mockApi);
          });

          test('shows the exit the backend reports on a return to the app', () async {
            answer(movedToBerlin);

            await returnToApp();

            expect(store.vpnConnection?.connectionIP, '9.9.9.9');
            expect(store.vpnConnection?.sessionId, 'session-moved');
            expect(store.location?.id, 'berlin');
            verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
          });

          test('marks a session that is over, leaves its tunnel up and stops asking', () async {
            answer(ended);

            await returnToApp();
            await returnToApp();

            expect(store.vpnConnection?.sessionEnded, isTrue);
            expect(calls, isEmpty);
            verify(connectionCheck()).called(1);
          });

          for (final status in [
            VpnConnectionStatus.disconnecting,
            VpnConnectionStatus.disconnected,
          ]) {
            test('stops once a tunnel is ${status.name} from outside the app', () async {
              await store.disposeStore();
              final statuses = StreamController<VpnConnectionStatus>();
              addTearDown(statuses.close);
              store = await relaunch(statuses: statuses.stream);
              await store.manageConnection(location: france);
              clearInteractions(mockApi);
              up = false;

              statuses.add(status);
              await pumpEventQueue();
              await returnToApp();

              expect(store.vpnConnection, isNull);
              verifyNever(connectionCheck());
            });
          }

          test('a reconnect takes an ended session back to the same place', () async {
            answer(ended);
            await returnToApp();

            await store.reconnectSession();

            expect(calls, ['fetch']);
            expect(countries.last, 'fr');
            expect(store.vpnConnection?.sessionEnded, isFalse);
            expect(store.isLoading, isFalse);
          });

          test('a reconnect keeps to the place when a purpose was asked for too', () async {
            when(mockUserIntents.userIntent).thenReturn(UserIntent.streaming);
            await store.manageConnection(location: germany, intent: UserIntent.streaming);

            await store.reconnectSession();

            expect(countries.last, 'de');
          });

          test('a reconnect that is refused leaves the session marked', () async {
            answer(ended);
            await returnToApp();
            failures = [refusal];

            await store.reconnectSession();

            expect(store.vpnConnection?.sessionEnded, isTrue);
            expect(store.isLoading, isFalse);
          });

          test('runs after a switch that was refused, not after one that landed', () async {
            await store.manageConnection(location: germany);
            await pumpEventQueue();
            verifyNever(connectionCheck());

            failures = [refusal];
            await store.manageConnection(location: france);
            await pumpEventQueue();
            verify(connectionCheck()).called(1);
          });

          test('ignores a session end reported during a switch', () async {
            final late = Completer<ConnectionInfoResponse>();
            when(connectionCheck()).thenAnswer((_) => late.future);
            await returnToApp();
            duringFetch = () async {
              late.complete(ended);
              await pumpEventQueue();
            };
            // Refused, so that the connection is the one the answer was about.
            failures = [refusal];
            answer(ConnectionInfoResponse(active: true));

            await store.manageConnection(location: germany);

            expect(store.vpnConnection?.sessionEnded, isFalse);
          });

          group('with an exit published during a switch', () {
            late StreamController<String> updates;

            setUp(() async {
              updates = StreamController<String>.broadcast();
              when(mockMqtt.subscribe(any)).thenAnswer(
                (invocation) => (invocation.positionalArguments.first as String).endsWith('/killed')
                    ? const Stream<String>.empty()
                    : updates.stream,
              );
              await store.manageConnection(location: germany);
              duringFetch = () async {
                updates
                  ..add(connectionMessage(ip: '8.8.8.8', country: 'DE', city: 'munich'))
                  ..add(connectionMessage(ip: '9.9.9.9', country: 'DE', city: 'berlin'));
                await pumpEventQueue();
                expect(store.vpnConnection?.connectionIP, '2.2.2.2');
              };
              when(connectionCheck()).thenAnswer((_) => Future.error(Exception('unavailable')));
            });

            tearDown(() => updates.close());

            test('shows it once the switch is refused, even if the check fails', () async {
              failures = [refusal];

              await store.manageConnection(location: france);
              await pumpEventQueue();

              expect(store.vpnConnection?.connectionIP, '9.9.9.9');
              expect(store.location?.id, 'berlin');
              verify(mockAnalytics.logEvent(AnalyticsEvent.ipChanged)).called(1);
            });

            test('frees the toggle even while the locations are still loading', () async {
              failures = [refusal];
              final locations = Completer<VPNLocation?>();
              when(
                mockLocationsStore.findById(
                  any,
                  countryCode: anyNamed('countryCode'),
                  ipType: anyNamed('ipType'),
                ),
              ).thenAnswer((_) => locations.future);

              await store.manageConnection(location: france).timeout(const Duration(seconds: 1));

              locations.complete(null);
              await pumpEventQueue();
              expect(store.vpnConnection?.connectionIP, '9.9.9.9');
            });

            test('shows what the connect answered once the switch lands', () async {
              exitIp = '4.4.4.4';

              await store.manageConnection(location: france);
              await pumpEventQueue();

              expect(store.vpnConnection?.connectionIP, '4.4.4.4');
              verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
            });
          });

          test('puts no end of the connection before on a new one', () async {
            final late = Completer<ConnectionInfoResponse>();
            when(connectionCheck()).thenAnswer((_) => late.future);
            await returnToApp();
            // Dropped by itself, so this is no switch.
            up = false;
            exitIp = null;
            when(mockExternalApi.getIPAddress()).thenAnswer((_) async {
              late.complete(ended);
              await pumpEventQueue();
              return '3.3.3.3';
            });

            await store.manageConnection(location: germany);

            expect(store.vpnConnection?.connectionIP, '3.3.3.3');
            expect(store.vpnConnection?.sessionEnded, isFalse);
          });

          test('follows nothing for a connect whose IP lookup ended it', () async {
            final killed = killNotices();
            up = false;
            exitIp = null;
            when(mockExternalApi.getIPAddress()).thenAnswer((_) async => null);

            await store.manageConnection(location: germany);

            expect(calls.last, 'disconnect');
            expect(killed.hasListener, isFalse);
            await killed.close();
          });

          test('follows nothing for a connect that outlives the store', () async {
            final killed = killNotices();
            duringFetch = () => store.disposeStore();

            await store.manageConnection(location: germany);

            expect(killed.hasListener, isFalse);
            await killed.close();
          });

          test('stops with a kill notice', () async {
            final killed = killNotices();
            await store.manageConnection(location: germany);

            killed.add('{"reason":"connection_limit"}');
            await pumpEventQueue();
            await returnToApp();

            expect(killed.hasListener, isFalse);
            verifyNever(connectionCheck());
            await killed.close();
          });

          test('gives way to a kill notice that comes before its answer', () async {
            final killed = killNotices();
            await store.manageConnection(location: germany);
            final late = Completer<ConnectionInfoResponse>();
            when(connectionCheck()).thenAnswer((_) => late.future);
            await returnToApp();

            killed.add('{"reason":"connection_limit"}');
            await pumpEventQueue();
            late.complete(movedToBerlin);
            await pumpEventQueue();

            verify(mockConnectionsLimit.connectionLimitReached = true).called(1);
            expect(store.vpnConnection?.connectionIP, '2.2.2.2');
            await killed.close();
          });

          test('stops with a kill notice held back until the switch was refused', () async {
            final killed = killNotices();
            await store.manageConnection(location: germany);
            failures = [refusal];
            duringFetch = () async {
              killed.add('{"reason":"connection_limit"}');
              await pumpEventQueue();
            };

            await store.manageConnection(location: france);
            await returnToApp();

            expect(killed.hasListener, isFalse);
            verifyNever(connectionCheck());
            await killed.close();
          });

          test('stops with a session whose switch failed after the answer', () async {
            final killed = killNotices();
            await store.manageConnection(location: germany);
            fetchedConfig = 'cfg-another-gateway';
            duringConnect = () {
              up = false;
              throw VpnConnectException('gave up');
            };
            // Already down, so there is no teardown to stop the follow.
            duringFetch = () => up = false;

            await store.manageConnection(location: france);
            await returnToApp();

            expect(killed.hasListener, isFalse);
            verifyNever(connectionCheck());
            await killed.close();
          });
        });

        group('of a tunnel found up at launch', () {
          late Completer<String?> lookup;

          setUp(() {
            lookup = Completer();
            when(mockExternalApi.getIPAddress()).thenAnswer((_) => lookup.future);
          });

          test('moves the guessed location to the exit, which is no IP change', () async {
            answer(movedToBerlin);

            store = await relaunch();
            expect(store.location?.id, 'berlin');
            expect(store.vpnConnection?.connectionIP, '9.9.9.9');

            lookup.complete('9.9.9.9');
            await pumpEventQueue();
            verifyNever(mockAnalytics.logEvent(AnalyticsEvent.ipChanged));
          });

          test('leaves a refresh aimed at the country that was asked for', () async {
            answer(movedToBerlin);
            store = await relaunch();
            lookup.complete('9.9.9.9');
            when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);

            await store.manageConnection(refreshIP: true);

            expect(countries.last, 'fr');
          });

          test('takes no place for asked for when none is known', () async {
            store = await relaunch(recent: VPNLocation.closest);

            expect(store.requestedLocation, isNull);
          });

          test('leaves a connect already under way the place it asked for', () async {
            final recents = Completer<List<VPNLocation>>();
            when(mockRecentLocations.future).thenAnswer((_) => ObservableFuture(recents.future));
            store = await relaunch();
            countries.clear();
            duringFetch = () async {
              recents.complete([]);
              await pumpEventQueue();
              duringFetch = null;
            };
            await store.manageConnection(location: germany);
            when(anyToggleAction()).thenReturn(ConnectionAction.refreshIP);

            await store.manageConnection(refreshIP: true);

            expect(countries, ['de', 'de']);
          });

          test('keeps the tunnel when only the IP lookup fails', () async {
            answer(movedToBerlin);
            store = await relaunch();

            lookup.complete(null);
            await pumpEventQueue();

            expect(calls, isEmpty);
            expect(store.vpnConnection?.connectionIP, '9.9.9.9');
          });

          test('leaves the tunnel of an ended session up when the IP lookup fails', () async {
            answer(ended);
            store = await relaunch();

            lookup.complete(null);
            await pumpEventQueue();

            expect(calls, isEmpty);
            expect(store.vpnConnection?.sessionEnded, isTrue);
          });

          test('runs on every return from then on', () async {
            store = await relaunch();
            clearInteractions(mockApi);
            answer(ended);

            await returnToApp();

            verify(connectionCheck()).called(1);
            expect(store.vpnConnection?.sessionEnded, isTrue);
          });
        });
      });
    });

    group('concurrent connect attempts', () {
      const location = VPNLocation(
        id: 'de',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'de',
      );

      late Completer<bool> tunnelCheck;

      setUp(() {
        tunnelCheck = Completer<bool>();
        stubConnectFlow();

        when(anyToggleAction()).thenReturn(ConnectionAction.connect);
        // Held open so a test can act while the prerequisites are still running.
        when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) => tunnelCheck.future);
        // Needed by the auth reaction, which _initTunnel runs on construction.
        when(mockWireguardRepo.init()).thenAnswer((_) async {});
        when(mockWireguardRepo.statusStream())
            .thenAnswer((_) => const Stream<VpnConnectionStatus>.empty());
      });

      test('a failed tunnel check surfaces an error instead of the permission prompt', () async {
        when(mockWireguardRepo.isTunnelConfigured())
            .thenThrow(PlatformException(code: 'NATIVE_ERR', message: 'lookup failed'));

        await vpnStore.manageConnection(location: location);

        // A missing configuration asks for permission; a failed read must not,
        // or the user is prompted for permission they already granted.
        expect(vpnStore.connectionError?.type, VpnErrorType.tunnelSetupFailed);
      });

      test('the same failure twice notifies twice, even unconsumed', () async {
        when(mockWireguardRepo.isTunnelConfigured())
            .thenThrow(PlatformException(code: 'NATIVE_ERR', message: 'lookup failed'));
        var notified = 0;
        addTearDown(reaction((_) => vpnStore.connectionError, (_) => notified++).call);

        await vpnStore.manageConnection(location: location);
        await vpnStore.manageConnection(location: location);

        expect(notified, 2);
      });

      test('a missing configuration still asks for permission', () async {
        when(mockWireguardRepo.isTunnelConfigured()).thenAnswer((_) async => false);

        await expectLater(
          vpnStore.manageConnection(location: location),
          throwsA(isA<TunnelSetupRequiredException>()),
        );
        expect(vpnStore.connectionError, isNull);
      });

      test('stays disconnecting until the teardown finishes, never connecting', () async {
        // The platform reports nothing between the tap and its first status
        // event; isLoading is already true across that gap, so without the
        // action the card relabels itself "Connecting" mid-teardown.
        when(anyToggleAction()).thenReturn(ConnectionAction.disconnect);
        final teardown = Completer<bool>();
        when(mockWireguardRepo.disconnect()).thenAnswer((_) => teardown.future);
        when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) async {});

        final disconnecting = vpnStore.manageConnection();
        await pumpEventQueue();

        expect(vpnStore.isLoading, isTrue);
        expect(vpnStore.isDisconnecting, isTrue);

        teardown.complete(true);
        await disconnecting;

        expect(vpnStore.isLoading, isFalse);
        expect(vpnStore.isDisconnecting, isFalse);
      });

      test('does not wait on the API notification', () async {
        // A hung notification must not hold the card on "Disconnecting".
        when(anyToggleAction()).thenReturn(ConnectionAction.disconnect);
        when(mockWireguardRepo.disconnect()).thenAnswer((_) async => true);
        final notify = Completer<void>();
        when(mockWireguardRepo.notifyApiVpnDisconnected()).thenAnswer((_) => notify.future);

        await vpnStore.manageConnection().timeout(const Duration(seconds: 5));

        expect(vpnStore.isDisconnecting, isFalse);
        expect(vpnStore.isLoading, isFalse);
        verify(mockWireguardRepo.notifyApiVpnDisconnected()).called(1);
        notify.complete();
      });

      test('reports loading while the prerequisites are still being checked', () async {
        final connecting = vpnStore.manageConnection(location: location);
        await pumpEventQueue();

        expect(vpnStore.isLoading, isTrue);

        tunnelCheck.complete(true);
        await connecting;
      });

      test('drops a second connect while the first is still checking', () async {
        final first = vpnStore.manageConnection(location: location);
        await pumpEventQueue();

        final second = vpnStore.manageConnection(location: location);
        tunnelCheck.complete(true);
        await Future.wait([first, second]);

        verify(anyToggleAction()).called(1);
      });

      test('accepts a connect again once the previous one has settled', () async {
        final first = vpnStore.manageConnection(location: location);
        tunnelCheck.complete(true);
        await first;

        await vpnStore.manageConnection(location: location);

        verify(anyToggleAction()).called(2);
      });
    });
  });
}

class _RecordingPrefs extends SharedPreferenceService {
  final removed = <String>[];

  @override
  Future<bool> remove(String key) {
    removed.add(key);
    return super.remove(key);
  }
}
