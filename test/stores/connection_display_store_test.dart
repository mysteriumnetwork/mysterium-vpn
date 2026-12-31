import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

void main() {
  late ConnectionDisplayStore store;
  late MockVpnStore mockVpnStore;
  late MockLocationsStore mockLocationsStore;
  late MockSelectedLocationStore mockSelectedLocationStore;
  late MockUnavailableLocationsStore mockUnavailableLocationsStore;

  setUp(() {
    mockVpnStore = MockVpnStore();
    mockLocationsStore = MockLocationsStore();
    mockSelectedLocationStore = MockSelectedLocationStore();
    mockUnavailableLocationsStore = MockUnavailableLocationsStore();
    store = ConnectionDisplayStore(
      mockVpnStore,
      mockLocationsStore,
      mockSelectedLocationStore,
      mockUnavailableLocationsStore,
    );
  });

  group('ConnectionDisplayStore', () {
    group('hasDifferentSelection', () {
      const locationDE = VPNLocation(
        id: 'DE',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'DE',
      );

      const locationFR = VPNLocation(
        id: 'FR',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'FR',
      );

      const cityDE = VPNLocation(
        id: 'DE-HH',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'DE',
      );

      test('returns false when not connected', () {
        when(mockVpnStore.isConnected).thenReturn(false);
        when(mockSelectedLocationStore.value).thenReturn(locationFR);
        when(mockVpnStore.location).thenReturn(locationDE);

        expect(store.hasDifferentSelection, isFalse);
      });

      test('returns false when selected is null', () {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockSelectedLocationStore.value).thenReturn(null);
        when(mockVpnStore.location).thenReturn(locationDE);

        expect(store.hasDifferentSelection, isFalse);
      });

      test('returns false when connected is null', () {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockSelectedLocationStore.value).thenReturn(locationFR);
        when(mockVpnStore.location).thenReturn(null);

        expect(store.hasDifferentSelection, isFalse);
      });

      test('returns false when connected == VPNLocation.closest', () {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockSelectedLocationStore.value).thenReturn(locationDE);
        when(mockVpnStore.location).thenReturn(VPNLocation.closest);

        expect(store.hasDifferentSelection, isFalse);
      });

      test('returns false when selected.id == connected.id', () {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockSelectedLocationStore.value).thenReturn(locationDE);
        when(mockVpnStore.location).thenReturn(locationDE);

        expect(store.hasDifferentSelection, isFalse);
      });

      test('returns false when selected is a country matching connected countryCode', () {
        // locationDE has id == countryCode == 'DE', so isCountry is true.
        // cityDE has countryCode 'DE' but a different id.
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockSelectedLocationStore.value).thenReturn(locationDE);
        when(mockVpnStore.location).thenReturn(cityDE);

        expect(store.hasDifferentSelection, isFalse);
      });

      test('returns true for the same place with the other IP type', () {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockVpnStore.location).thenReturn(cityDE);

        for (final place in [cityDE, locationDE]) {
          when(mockSelectedLocationStore.value)
              .thenReturn(place.copyWith(ipType: IPType.residential));
          expect(store.hasDifferentSelection, isTrue, reason: place.id);
        }
      });

      test('returns true when selected differs from connected', () {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockSelectedLocationStore.value).thenReturn(locationFR);
        when(mockVpnStore.location).thenReturn(locationDE);

        expect(store.hasDifferentSelection, isTrue);
      });
    });

    group('connectedOrDisplayLocation', () {
      const germany = VPNLocation(
        id: 'DE',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'DE',
      );

      const france = VPNLocation(
        id: 'FR',
        ipType: IPType.datacenter,
        translations: {},
        countryCode: 'FR',
      );

      test('the connection wins over a pending selection', () {
        when(mockVpnStore.location).thenReturn(germany);
        when(mockSelectedLocationStore.value).thenReturn(france);

        expect(store.connectedOrDisplayLocation, germany);
      });

      test('falls back to displayLocation when there is no connection', () {
        when(mockVpnStore.location).thenReturn(null);
        when(mockSelectedLocationStore.value).thenReturn(france);

        expect(store.connectedOrDisplayLocation, france);
      });

      test('normalizes the closest sentinel to null', () {
        when(mockVpnStore.location).thenReturn(VPNLocation.closest);

        expect(store.connectedOrDisplayLocation, isNull);
      });

      test('connectedParentLocation resolves via LocationsStore', () {
        when(mockVpnStore.location).thenReturn(germany);
        when(mockSelectedLocationStore.value).thenReturn(france);
        when(mockLocationsStore.findParent(germany)).thenReturn(france);

        expect(store.connectedParentLocation, france);
      });
    });

    group('an unavailable pick', () {
      VPNLocation city(
        String id,
        double lat,
        double lng, {
        bool isAvailable = true,
        String countryCode = 'DE',
      }) => VPNLocation(
        id: id,
        ipType: IPType.datacenter,
        translations: const {},
        countryCode: countryCode,
        coordinates: LatLng(lat, lng),
        isAvailable: isAvailable,
      );
      final berlin = city('berlin', 52.5, 13.4);
      final hamburg = city('hamburg', 53.6, 10);
      final munich = city('munich', 48.1, 11.6);
      final leipzig = city('leipzig', 51.3, 12.4, isAvailable: false);

      late UnavailableLocationsStore unavailable;
      late VPNLocation germany;

      /// The country as the list has it; the refused city is usually gone from it.
      void listCities(List<VPNLocation> cities) {
        germany = VPNLocation(
          id: 'DE',
          ipType: IPType.datacenter,
          translations: const {},
          countryCode: 'DE',
          children: cities,
        );
        when(mockLocationsStore.findParent(any)).thenAnswer(
          (invocation) =>
              (invocation.positionalArguments.single as VPNLocation).isCountry ? null : germany,
        );
      }

      void refuse(VPNLocation location, {bool onlyCity = false}) =>
          unavailable.toggleAvailability(location, availability: false, onlyCity: onlyCity);

      void connectedTo(VPNLocation location) {
        when(mockVpnStore.isConnected).thenReturn(true);
        when(mockVpnStore.location).thenReturn(location);
      }

      setUp(() {
        final empty = VPNLocations();
        when(mockLocationsStore.dcLocationsFuture).thenAnswer((_) => ObservableFuture.value(empty));
        when(mockLocationsStore.residentialLocationsFuture)
            .thenAnswer((_) => ObservableFuture.value(empty));
        unavailable = UnavailableLocationsStore(mockLocationsStore);
        addTearDown(unavailable.dispose);
        when(mockVpnStore.isConnected).thenReturn(false);
        when(mockVpnStore.location).thenReturn(null);
        when(mockSelectedLocationStore.value).thenReturn(berlin);
        listCities([munich, leipzig, hamburg]);
        store = ConnectionDisplayStore(
          mockVpnStore,
          mockLocationsStore,
          mockSelectedLocationStore,
          unavailable,
        );
      });

      test('that is a city offers the closest other one of its country', () {
        expect(store.targetLocation, berlin);
        expect(store.offeredLocation, isNull);

        refuse(berlin, onlyCity: true);

        expect(store.isLocationAvailable, isFalse);
        expect(store.displayLocation, berlin, reason: 'the pick itself does not change');
        expect(store.offeredLocation, hamburg);
        expect(store.targetLocation, hamburg);
        expect(store.connectionIntent, isNull);
      });

      test('still in the list is not offered in place of itself', () {
        listCities([berlin, munich]);
        refuse(berlin, onlyCity: true);

        expect(store.offeredLocation, munich);
      });

      test('offers the next city once the closest is refused too', () {
        refuse(berlin, onlyCity: true);
        refuse(hamburg, onlyCity: true);

        expect(store.offeredLocation, munich);
      });

      test('offers the country by name when it lists no other city', () {
        listCities([leipzig]);
        refuse(berlin, onlyCity: true);

        expect(store.offeredLocation, germany);
        expect(store.targetLocation, germany);
      });

      test('offers nothing by name when the whole country is gone', () {
        refuse(berlin, onlyCity: true);
        refuse(germany);

        expect(store.offeredLocation, isNull);
        expect(store.targetLocation, isNull);
        expect(store.connectionIntent, UserIntent.bestSpeed);
      });

      test('without a word on the city falls back to the country as before', () {
        refuse(berlin);

        expect(store.offeredLocation, isNull);
        expect(store.targetLocation, germany);
      });

      test('without a word on the city falls back to the best server after the country', () {
        refuse(berlin);
        refuse(germany);

        expect(store.targetLocation, isNull);
        expect(store.connectionIntent, UserIntent.bestSpeed);
      });

      test('does not offer the city we are connected in, which would disconnect', () {
        connectedTo(hamburg);
        refuse(berlin, onlyCity: true);

        expect(store.offeredLocation, munich);
      });

      test('does not offer the country we are connected in either', () {
        connectedTo(hamburg);
        listCities([hamburg]);
        refuse(berlin, onlyCity: true);

        expect(store.offeredLocation, isNull);
        expect(store.targetLocation, isNull);
      });

      test('is offered a city of the latest list, also while the card shows the country', () {
        final list = Observable([hamburg, munich]);
        listCities([]);
        when(mockLocationsStore.findParent(any))
            .thenAnswer((_) => germany.copyWith(children: list.value));
        addTearDown(autorun((_) => store.parentLocation).call);
        refuse(berlin, onlyCity: true);
        expect(store.offeredLocation, hamburg);

        runInAction(() => list.value = [munich]);

        expect(store.offeredLocation, munich);
      });

      test('that a connect or refresh works on is no other place to go', () {
        when(mockSelectedLocationStore.value).thenReturn(null);
        when(mockVpnStore.isLoading).thenReturn(true);
        when(mockVpnStore.location).thenReturn(berlin);
        refuse(berlin, onlyCity: true);

        expect(store.isLocationAvailable, isTrue);
        expect(store.offeredLocation, isNull);
      });

      for (final onlyCity in [true, false]) {
        test('that is the live session keeps its disconnect (only city: $onlyCity)', () {
          when(mockSelectedLocationStore.value).thenReturn(null);
          connectedTo(berlin);
          refuse(berlin, onlyCity: onlyCity);

          expect(store.targetLocation, berlin);
          expect(store.isLocationAvailable, isTrue);
          expect(store.offeredLocation, isNull);
        });
      }
    });
  });
}
