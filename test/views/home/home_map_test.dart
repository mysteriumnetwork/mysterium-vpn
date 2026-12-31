import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/home/home_map.dart';
import 'package:mysterium_vpn/views/home/locations_map.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';
import '../../support/vpn_store_stubs.dart';

void main() {
  VPNLocation place(String id, String countryCode, [LatLng? coordinates]) => VPNLocation(
    id: id,
    ipType: IPType.datacenter,
    translations: const {},
    countryCode: countryCode,
    coordinates: coordinates,
  );
  final paris = place('paris', 'fr', const LatLng(48.9, 2.4));
  final berlin = place('berlin', 'de', const LatLng(52.5, 13.4));

  /// Where the tunnel exits, and whether a connect is under way.
  late Observable<VPNLocation?> exit;
  late bool connecting;
  late SelectedLocationStore picked;
  late MockVpnStore vpnStore;

  Future<void> pumpMap(WidgetTester tester) async {
    exit = Observable(place('fr', 'fr'));
    connecting = false;
    picked = SelectedLocationStore();

    vpnStore = MockVpnStore()..stubToggleAction(ConnectionAction.connect);
    when(vpnStore.location).thenAnswer((_) => exit.value);
    when(vpnStore.isConnected).thenAnswer((_) => !connecting);
    when(vpnStore.isLoading).thenAnswer((_) => connecting);
    when(vpnStore.connectionStatus).thenReturn(VpnConnectionStatus.connected);

    final locationsStore = MockLocationsStore();
    when(locationsStore.dcLocationsFuture)
        .thenAnswer((_) => ObservableFuture.value(VPNLocations()));
    when(locationsStore.residentialLocationsFuture)
        .thenAnswer((_) => ObservableFuture.value(VPNLocations()));
    final assets = MockAssetsService();
    when(assets.getCoordinates()).thenAnswer((_) async => {'FR': const LatLng(46.2, 2.2)});
    final remoteConfig = MockRemoteConfigStore();
    when(remoteConfig.mapConfig).thenReturn(const MapConfig());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          selectedLocationStorePOD.overrideWithValue(picked),
          locationsStorePOD.overrideWithValue(locationsStore),
          latLngStorePOD.overrideWithValue(LatLngStore(assets)),
          remoteConfigStorePOD.overrideWithValue(remoteConfig),
          subscriptionStorePOD.overrideWithValue(MockSubscriptionStore()),
          authSessionStorePOD.overrideWithValue(MockAuthSessionStore()),
          connectionDisplayStorePOD.overrideWithValue(MockConnectionDisplayStore()),
          realIPInfoStorePOD.overrideWithValue(MockRealIPInfoStore()),
          analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
          loggerPOD.overrideWithValue(MockTalker()),
        ],
        child: BeamerProvider(
          routerDelegate: BeamerDelegate(
            locationBuilder: RoutesLocationBuilder(
              routes: {'/': (_, _, _) => const SizedBox.shrink()},
            ).call,
          ),
          child: MaterialApp(
            theme: DesignSystem.lightTheme,
            locale: testLocale,
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: const HomeMap(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  LatLng center(WidgetTester tester) =>
      tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera.center;

  testWidgets('keeps the picked location in view when the exit moves by itself', (tester) async {
    await pumpMap(tester);
    final germany = place('de', 'de');
    picked.value = germany;
    final view = center(tester);

    runInAction(() => exit.value = paris);
    await tester.pump();

    expect(picked.value, germany);
    expect(center(tester), view);
  });

  testWidgets('goes to an exit that moves by itself when nothing is picked', (tester) async {
    await pumpMap(tester);
    final view = center(tester);

    runInAction(() => exit.value = paris);
    await tester.pump();

    expect(center(tester), isNot(view));
  });

  testWidgets('a double tap connects as started from the map', (tester) async {
    await pumpMap(tester);

    // Wired on desktop only, which is where the tests run.
    tester.widget<LocationsMap>(find.byType(LocationsMap)).onLocationDoubleTapped!(berlin);
    await tester.pump();

    verify(vpnStore.manageConnection(location: berlin, source: ConnectSource.map)).called(1);
  });

  testWidgets('drops the picked location once a connect moves the exit', (tester) async {
    await pumpMap(tester);
    picked.value = place('de', 'de');
    final view = center(tester);

    connecting = true;
    runInAction(() => exit.value = berlin);
    await tester.pump();

    expect(picked.value, isNull);
    expect(center(tester), isNot(view));
  });
}
