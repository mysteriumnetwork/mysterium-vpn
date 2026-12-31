import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/locations/components/components.dart';
import 'package:mysterium_vpn/views/locations/locations_view.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';
import '../../support/vpn_store_stubs.dart';

const _germany = VPNLocation(
  id: 'de',
  ipType: IPType.datacenter,
  translations: {'en': 'Germany'},
  countryCode: 'de',
);
const _france = VPNLocation(
  id: 'fr',
  ipType: IPType.datacenter,
  translations: {'en': 'France'},
  countryCode: 'fr',
);

void main() {
  late MockVpnStore vpnStore;

  Future<void> pumpView(WidgetTester tester) async {
    vpnStore = MockVpnStore();
    when(vpnStore.isConnected).thenReturn(false);
    when(vpnStore.isLoading).thenReturn(false);
    vpnStore.stubToggleAction(ConnectionAction.connect);
    when(vpnStore.connectionStatus).thenReturn(VpnConnectionStatus.disconnected);

    final locationsStore = MockLocationsStore();
    final loaded = VPNLocations(locations: const [_france]);
    when(locationsStore.locationsFuture).thenAnswer((_) => ObservableFuture.value(loaded));
    when(locationsStore.dcLocationsFuture).thenAnswer((_) => ObservableFuture.value(loaded));
    when(locationsStore.residentialLocationsFuture)
        .thenAnswer((_) => ObservableFuture.value(VPNLocations()));
    when(locationsStore.locations).thenReturn(const [_france]);
    when(locationsStore.topLocations).thenReturn(const []);
    when(locationsStore.locationTypes).thenReturn(const [IPType.datacenter]);
    when(locationsStore.hasNoServers).thenReturn(false);
    when(locationsStore.isEmpty).thenReturn(false);

    final recents = MockRecentLocationsStore();
    when(recents.value).thenReturn(const [_germany]);
    when(recents.future).thenAnswer((_) => ObservableFuture.value(const [_germany]));

    final query = MockLocationsQueryStore();
    when(query.ipType).thenReturn(IPType.datacenter);
    when(query.tab).thenReturn(LocationsTab.fromIPType(IPType.datacenter));
    when(query.searchTrimmed).thenReturn('');

    final remoteConfig = MockRemoteConfigStore();
    when(remoteConfig.showUserIntents).thenReturn(true);
    when(remoteConfig.favoriteLocationsEnabled).thenReturn(false);
    when(remoteConfig.locationsRefreshButtonEnabled).thenReturn(false);

    final intents = MockUserIntentsStore();
    when(intents.intents).thenReturn(const {UserIntent.streaming});
    when(intents.intentsFuture)
        .thenAnswer((_) => ObservableFuture.value(const {UserIntent.streaming}));

    final auth = MockAuthSessionStore();
    when(auth.status).thenReturn(AuthStatus.authenticated);
    when(auth.isAuthenticated).thenReturn(true);

    final subscription = MockSubscriptionStore();
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: true)));
    when(subscription.residentialIPsAllowed).thenReturn(true);
    when(subscription.cityLevelAllowed).thenReturn(true);
    when(subscription.hasResolvedPlan).thenReturn(true);

    final unavailable = MockUnavailableLocationsStore();
    when(unavailable.unavailableLocations).thenReturn(const {});

    final banners = MockBannersStore();
    when(banners.canShow(any)).thenReturn(false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
          locationsStorePOD.overrideWithValue(locationsStore),
          recentLocationsStorePOD.overrideWithValue(recents),
          locationsQueryStorePOD.overrideWithValue(query),
          remoteConfigStorePOD.overrideWithValue(remoteConfig),
          userIntentsStorePOD.overrideWithValue(intents),
          authSessionStorePOD.overrideWithValue(auth),
          subscriptionStorePOD.overrideWithValue(subscription),
          unavailableLocationsStorePOD.overrideWithValue(unavailable),
          bannersStorePOD.overrideWithValue(banners),
          favoriteIpsStorePOD.overrideWithValue(MockFavoriteIpsStore()),
          connectionDisplayStorePOD.overrideWithValue(MockConnectionDisplayStore()),
          selectedLocationStorePOD.overrideWithValue(SelectedLocationStore()),
        ],
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: const ModalMessengerScope(
            child: Scaffold(body: CustomScrollView(slivers: [LocationsSliverView()])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a recent location connects as recents', (tester) async {
    await pumpView(tester);

    await tester.tap(find.text('Germany'));
    await tester.pump();

    verify(vpnStore.manageConnection(location: _germany, source: ConnectSource.recents)).called(1);
  });

  testWidgets('a specialty server connects as specialty_server', (tester) async {
    await pumpView(tester);

    await tester.tap(find.text(S.current.userIntentStreaming));
    await tester.pump();

    verify(
      vpnStore.manageConnection(
        intent: UserIntent.streaming,
        source: ConnectSource.specialtyServer,
      ),
    ).called(1);
  });

  testWidgets('the main list connects as locations_list', (tester) async {
    await pumpView(tester);

    tester
        .widget<ScrollableLocationsSliverList>(find.byType(ScrollableLocationsSliverList))
        .onItemPressed(_france);
    await tester.pump();

    verify(vpnStore.manageConnection(location: _france, source: ConnectSource.locationsList))
        .called(1);
  });
}
