import 'dart:async';

import 'package:beamer/beamer.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/hooks/connection_tile_state_hook.dart';
import 'package:mysterium_vpn/common/hooks/home_autorun_hook.dart';
import 'package:mysterium_vpn/models/models.dart' hide Response;
import 'package:mysterium_vpn/providers/repository_providers.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/home/home_map.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';
import 'package:vpn_api/vpn_api.dart' show ConnectionInfoResponse;

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';
import '../../support/test_prefs.dart';

/// The parts of Home that share the selection, with the state of the card.
class _Host extends StatelessWidget {
  const _Host({required this.onTile});

  final ValueChanged<ConnectionTileState> onTile;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      HookBuilder(
        builder: (_) {
          useHomeAutorun();
          return const SizedBox.shrink();
        },
      ),
      HookConsumer(
        builder: (_, ref, _) {
          onTile(useConnectionTileState(ref));
          return const SizedBox.shrink();
        },
      ),
      const Expanded(child: HomeMap()),
    ],
  );
}

VPNLocation _city(
  String id,
  String countryCode,
  double lat,
  double lng, [
  IPType ipType = IPType.datacenter,
]) => VPNLocation(
  id: id,
  ipType: ipType,
  translations: {'en': id},
  countryCode: countryCode,
  coordinates: LatLng(lat, lng),
);

VPNLocation _country(String code, List<VPNLocation> cities, [IPType ipType = IPType.datacenter]) =>
    VPNLocation(
      id: code,
      ipType: ipType,
      translations: {'en': code},
      countryCode: code,
      children: cities,
    );

ApiException gone(String reason) => ApiException(
  RequestOptions(path: '/connect'),
  'gone',
  code: 2332,
  kind: ApiErrorKind.server,
  identifier: 'gone',
  endpoint: '/connect',
  severity: ExceptionSeverity.medium,
  reason: reason,
  response: Response<dynamic>(requestOptions: RequestOptions(path: '/connect'), statusCode: 500),
);

/// A connect refused while a session is up, seen on Home with the real VPN store.
void main() {
  final berlin = _city('berlin', 'DE', 52.5, 13.4);
  final hamburg = _city('hamburg', 'DE', 53.6, 10);
  final paris = _city('paris', 'FR', 48.9, 2.4);
  final germany = _country('DE', [berlin, hamburg]);
  final residentialBerlin = _city('berlin', 'DE', 52.5, 13.4, IPType.residential);
  final datacenter = VPNLocations(
    locations: [
      germany,
      _country('FR', [paris]),
    ],
  );
  final residential = VPNLocations(
    locations: [
      _country('DE', [
        residentialBerlin,
        _city('munich', 'DE', 48.1, 11.6, IPType.residential),
      ], IPType.residential),
    ],
  );
  VPNLocations listOf(IPType ipType) => ipType == IPType.residential ? residential : datacenter;

  late ProviderContainer container;
  late VpnStore vpn;
  late ConnectionTileState tile;

  /// What the tunnel was asked to do.
  late List<String> calls;

  /// The next config requests to refuse, in turn.
  late List<Exception> refusals;

  /// Holds the answer to the config requests until it completes.
  Completer<void>? answer;
  late SharedPreferenceService prefs;

  setUp(() async => prefs = await initTestPrefs());

  Future<void> start(WidgetTester tester) async {
    calls = [];
    refusals = [];
    answer = null;
    var up = false;
    final wg = MockWireguardRepository();
    final locations = MockLocationsStore();
    when(locations.dcLocationsFuture).thenAnswer((_) => ObservableFuture.value(datacenter));
    when(locations.residentialLocationsFuture)
        .thenAnswer((_) => ObservableFuture.value(residential));
    when(locations.findParent(any)).thenAnswer((i) {
      final city = i.positionalArguments.single as VPNLocation;
      return city.isCountry
          ? null
          : listOf(city.ipType).locations
                .where((it) => it.countryCode == city.countryCode)
                .firstOrNull;
    });
    when(locations.findById(any, countryCode: anyNamed('countryCode'), ipType: anyNamed('ipType')))
        .thenAnswer(
          (i) async =>
              listOf(i.namedArguments[#ipType] as IPType).allLocationsFlattened
                  .where((it) => it.id == i.positionalArguments.first)
                  .firstOrNull,
        );
    when(locations.refresh(any)).thenAnswer((_) async => true);

    final auth = MockAuthSessionStore();
    when(auth.accessTokenFuture).thenAnswer((_) => ObservableFuture.value(null));
    when(auth.isAuthenticated).thenReturn(true);
    when(auth.status).thenReturn(AuthStatus.authenticated);
    final subscription = MockSubscriptionStore();
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: true)));
    when(subscription.residentialIPsAllowed).thenReturn(true);
    when(subscription.cityLevelAllowed).thenReturn(true);
    when(subscription.hasResolvedPlan).thenReturn(true);
    when(wg.isTunnelConfigured()).thenAnswer((_) async => true);
    when(wg.currentStatus()).thenAnswer(
      (_) async => up ? VpnConnectionStatus.connected : VpnConnectionStatus.disconnected,
    );
    final status = StreamController<VpnConnectionStatus>.broadcast();
    addTearDown(status.close);
    when(wg.statusStream()).thenAnswer((_) => status.stream);
    when(wg.connect(config: anyNamed('config'), dnsAddress: anyNamed('dnsAddress')))
        .thenAnswer((_) async {
          calls.add('connect');
          up = true;
          status.add(VpnConnectionStatus.connected);
        });
    when(wg.disconnect()).thenAnswer((_) async {
      calls.add('disconnect');
      up = false;
      status.add(VpnConnectionStatus.disconnected);
      return true;
    });
    when(wg.notifyApiVpnDisconnected()).thenAnswer((_) async {});
    when(
      wg.fetchVpnConfig(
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
    ).thenAnswer((i) async {
      final country = i.namedArguments[#country] as String?;
      final city = i.namedArguments[#city] as String?;
      await answer?.future;
      if (refusals.isNotEmpty) {
        throw refusals.removeAt(0);
      }
      return VpnConfig(
        id: 'c',
        config: 'cfg',
        exitIp: '2.2.2.2',
        hash: 'h',
        sessionId: 's',
        country: country ?? 'FR',
        city: city ?? (country == 'DE' ? 'berlin' : 'paris'),
        ipType: (i.namedArguments[#ipType] as String?) ?? IPType.datacenter.key,
      );
    });
    final realIp = MockRealIPInfoStore();
    when(realIp.infoFuture).thenAnswer(
      (_) => ObservableFuture.value(const IPInfo(country: 'us', city: 'ny', ip: '1.1.1.1')),
    );
    final recents = MockRecentLocationsStore();
    when(recents.future).thenAnswer((_) => ObservableFuture.value(<VPNLocation>[]));
    when(recents.add(any)).thenAnswer((_) async {});
    final query = MockLocationsQueryStore();
    when(query.ipType).thenReturn(IPType.datacenter);
    final refreshIp = MockRefreshIPStore();
    when(refreshIp.refreshIPConnection).thenReturn(false);
    final dns = MockDNSStore();
    when(dns.dnsAddress).thenReturn('1.1.1.1');
    final protocol = MockVpnProtocolStore();
    when(protocol.protocol).thenReturn(ProtocolType.wireguard);
    final remoteConfig = MockRemoteConfigStore();
    when(remoteConfig.switchThroughTunnelEnabled).thenReturn(true);
    when(remoteConfig.mapConfig).thenReturn(const MapConfig());
    final intents = MockUserIntentsStore();
    final intent = Observable<UserIntent?>(null);
    when(intents.userIntent).thenAnswer((_) => intent.value);
    when(intents.userIntent = any).thenAnswer((i) {
      runInAction(() => intent.value = i.positionalArguments.single as UserIntent?);
      return null;
    });
    final locationsService = MockLocationsService();
    final analytics = MockAnalyticsStore();
    final api = MockApiService();
    when(api.connectionInfo(cancelToken: anyNamed('cancelToken')))
        .thenAnswer((_) async => ConnectionInfoResponse(active: true));
    final preferences = MockUserPreferencesStore();
    when(preferences.nextPromptToShow).thenReturn(UserPromptType.none);
    final assets = MockAssetsService();
    when(assets.getCoordinates()).thenAnswer((_) async => {});

    container = ProviderContainer(
      overrides: [
        connectionSettingsRepositoryPOD.overrideWithValue(
          LocalConnectionSettingsRepository(db: MockLocalDBService(), prefs: prefs),
        ),
        externalApiServicePOD.overrideWithValue(MockExternalApiService()),
        apiServicePOD.overrideWithValue(api),
        vpnApiMQTTPOD.overrideWithValue(MockMQTTService()),
        locationsStorePOD.overrideWithValue(locations),
        locationsServicePOD.overrideWithValue(locationsService),
        subscriptionStorePOD.overrideWithValue(subscription),
        loggerPOD.overrideWithValue(MockTalker()),
        analyticsStorePOD.overrideWithValue(analytics),
        authSessionStorePOD.overrideWithValue(auth),
        realIPInfoStorePOD.overrideWithValue(realIp),
        dnsStorePOD.overrideWithValue(dns),
        refreshIPStorePOD.overrideWithValue(refreshIp),
        recentLocationsStorePOD.overrideWithValue(recents),
        locationsQueryStorePOD.overrideWithValue(query),
        userIntentsStorePOD.overrideWithValue(intents),
        connectionsLimitStorePOD.overrideWithValue(MockConnectionsLimitStore()),
        wireguardRepositoryPOD.overrideWithValue(wg),
        openVpnRepositoryPOD.overrideWithValue(MockOpenVpnRepository()),
        vlessRepositoryPOD.overrideWithValue(MockVlessRepository()),
        vpnProtocolStorePOD.overrideWithValue(protocol),
        ipRefreshExhaustionStorePOD.overrideWithValue(IpRefreshExhaustionStore(analytics)),
        ipRefreshCooldownStorePOD.overrideWithValue(
          IpRefreshCooldownStore(uptime: () => Duration.zero),
        ),
        udpBlockedSuggestionStorePOD.overrideWithValue(MockUdpBlockedSuggestionStore()),
        remoteConfigStorePOD.overrideWithValue(remoteConfig),
        userPreferencesStorePOD.overrideWithValue(preferences),
        pushNotificationsStorePOD.overrideWithValue(MockPushNotificationsStore()),
        reviewPromptStorePOD.overrideWithValue(MockReviewPromptStore()),
        subscriptionOnboardingStorePOD.overrideWithValue(MockSubscriptionOnboardingStore()),
        tunnelHealthStorePOD.overrideWithValue(MockTunnelHealthStore()),
        latLngStorePOD.overrideWithValue(LatLngStore(assets)),
      ],
    );
    vpn = container.read(vpnStorePOD);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: BeamerProvider(
          routerDelegate: BeamerDelegate(
            locationBuilder: RoutesLocationBuilder(
              routes: {'/': (_, _, _) => const SizedBox.shrink()},
            ).call,
          ),
          child: MaterialApp(
            scaffoldMessengerKey: snackbarKey,
            theme: DesignSystem.lightTheme,
            locale: testLocale,
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(body: _Host(onTile: (it) => tile = it)),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// Runs [body] while connected through [connect], and takes Home down again.
  void testConnected(
    String description,
    Future<void> Function() connect,
    Future<void> Function(WidgetTester tester) body,
  ) => testWidgets(description, (tester) async {
    await start(tester);
    unawaited(connect());
    await settle(tester);
    expect(vpn.isConnected, isTrue);
    calls.clear();

    await body(tester);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(vpn.disposeStore());
    container.read(unavailableLocationsStorePOD).dispose();
    await tester.pump(const Duration(seconds: 30));
  });

  Future<void> refuse(WidgetTester tester, VPNLocation location, String reason) async {
    refusals = [gone(reason)];
    unawaited(vpn.manageConnection(location: location));
    await settle(tester);
    expect(refusals, isEmpty);
    expect(vpn.isConnected, isTrue, reason: 'the refused switch leaves the tunnel up');
    calls.clear();
  }

  testConnected(
    'the card offers another city, and the tap goes there',
    () => vpn.manageConnection(location: paris),
    (tester) async {
      await refuse(tester, berlin, 'city_unavailable');

      expect(vpn.location, paris);
      final card = tile.status as MainIpCardNewIpPreview;
      expect(card.previewCountry, 'Berlin');
      expect(card.switchLabel, 'Switch to Hamburg');
      expect(find.widgetWithText(MapLocationTooltip, 'Berlin is not available'), findsOneWidget);

      tile.onToggle!();
      await settle(tester);
      expect(vpn.location, hamburg);
      expect(tile.status, isA<MainIpCardConnected>());
    },
  );

  testConnected(
    'a reconnect of the live session takes the card back',
    () => vpn.manageConnection(location: paris),
    (tester) async {
      await refuse(tester, berlin, 'city_unavailable');

      answer = Completer<void>();
      unawaited(vpn.reconnectSession());
      await settle(tester);
      expect((tile.status as MainIpCardConnecting).country, 'Paris');

      answer!.complete();
      await settle(tester);
      expect(vpn.location, paris);
      expect(tile.status, isA<MainIpCardConnected>());
    },
  );

  testConnected(
    'the same city with the other IP type is another place than the live one',
    () => vpn.manageConnection(location: berlin),
    (tester) async {
      await refuse(tester, residentialBerlin, 'city_unavailable');

      expect((tile.status as MainIpCardNewIpPreview).switchLabel, 'Switch to Munich');
    },
  );

  testConnected(
    'a tap for the best server keeps a session that is on it',
    () => vpn.manageConnection(intent: UserIntent.bestSpeed),
    (tester) async {
      await refuse(tester, germany, 'no_instance');
      expect((tile.status as MainIpCardNewIpPreview).switchLabel, 'Connect to nearest IP');

      tile.onToggle!();
      await settle(tester);
      expect(calls, isEmpty);
      expect(vpn.isConnected, isTrue);
      expect(tile.status, isA<MainIpCardConnected>());
    },
  );

  testConnected(
    'a refresh in a city marked as gone still reads as connecting',
    () => vpn.manageConnection(location: berlin),
    (tester) async {
      refusals = [gone('city_unavailable')];
      unawaited(vpn.manageConnection(refreshIP: true));
      await settle(tester);
      expect(container.read(unavailableLocationsStorePOD).unavailableLocations, {berlin});
      expect(tile.status, isA<MainIpCardConnected>());

      answer = Completer<void>();
      unawaited(vpn.manageConnection(refreshIP: true));
      await settle(tester);
      expect(tile.status, isA<MainIpCardConnecting>());

      answer!.complete();
      await settle(tester);
      expect(tile.status, isA<MainIpCardConnected>());
    },
  );
}
