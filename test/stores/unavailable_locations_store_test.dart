import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

void main() {
  late MockLocationsStore locationsStore;

  const us = VPNLocation(id: 'us', ipType: IPType.residential, countryCode: 'US', translations: {});
  const de = VPNLocation(id: 'de', ipType: IPType.residential, countryCode: 'DE', translations: {});

  setUp(() {
    locationsStore = MockLocationsStore();
    final empty = VPNLocations();
    when(locationsStore.dcLocationsFuture).thenAnswer((_) => ObservableFuture.value(empty));
    when(locationsStore.residentialLocationsFuture)
        .thenAnswer((_) => ObservableFuture.value(empty));
  });

  test('toggleAvailability(availability: false) marks a location unavailable', () {
    final store = UnavailableLocationsStore(locationsStore)
      ..toggleAvailability(us, availability: false);

    expect(store.unavailableLocations, contains(us));
  });

  test('toggleAvailability(availability: true) restores availability', () {
    final store = UnavailableLocationsStore(locationsStore)
      ..toggleAvailability(us, availability: false)
      ..toggleAvailability(us, availability: true);

    expect(store.unavailableLocations, isNot(contains(us)));
  });

  test('toggleAvailability(no arg) is a no-op (current behaviour)', () {
    // The default branch resolves availability to the opposite of "is in
    // unavailable set" — which leaves state unchanged in both cases.
    final store = UnavailableLocationsStore(locationsStore)..toggleAvailability(us);

    expect(store.unavailableLocations, isEmpty);
  });

  test('toggleAvailability honours an explicit availability override', () {
    final store = UnavailableLocationsStore(locationsStore)
      ..toggleAvailability(us, availability: false)
      ..toggleAvailability(de, availability: false);

    expect(store.unavailableLocations, {us, de});

    store.toggleAvailability(us, availability: true);
    expect(store.unavailableLocations, {de});
  });

  test('clear empties the unavailable set', () {
    final store = UnavailableLocationsStore(locationsStore)
      ..toggleAvailability(us, availability: false)
      ..toggleAvailability(de, availability: false)
      ..clear();

    expect(store.unavailableLocations, isEmpty);
  });

  group('a new list', () {
    const germany = VPNLocation(
      id: 'DE',
      ipType: IPType.datacenter,
      countryCode: 'DE',
      translations: {},
    );
    const berlin = VPNLocation(
      id: 'berlin',
      ipType: IPType.datacenter,
      countryCode: 'DE',
      translations: {},
    );

    late Observable<ObservableFuture<VPNLocations>> datacenter;

    /// Runs [body] with a store whose minutes pass on demand.
    void testStore(
      String description,
      void Function(UnavailableLocationsStore store, FakeAsync async) body,
    ) => test(
      description,
      () => fakeAsync((async) {
        final store = UnavailableLocationsStore(locationsStore);
        body(store, async);
        store.dispose();
        expect(async.pendingTimers, isEmpty);
      }),
    );

    void load(List<VPNLocation> cities) => runInAction(
      () => datacenter.value = ObservableFuture.value(
        VPNLocations(locations: [germany.copyWith(children: cities)]),
      ),
    );

    setUp(() {
      datacenter = Observable(ObservableFuture.value(VPNLocations()));
      when(locationsStore.dcLocationsFuture).thenAnswer((_) => datacenter.value);
    });

    testStore('fetched right after the refusal brings the location back a minute later', (
      store,
      async,
    ) {
      store.toggleAvailability(berlin, availability: false);
      async.elapse(const Duration(seconds: 1));
      load([berlin]);
      async.elapse(const Duration(seconds: 58));
      expect(store.unavailableLocations, {berlin});

      async.elapse(const Duration(seconds: 1));
      expect(store.unavailableLocations, isEmpty);
    });

    testStore('that has it again after the minute brings it back at once', (store, async) {
      load([]);
      store.toggleAvailability(berlin, availability: false);
      async.elapse(const Duration(minutes: 1));
      expect(store.unavailableLocations, {berlin});

      load([berlin]);
      expect(store.unavailableLocations, isEmpty);
    });

    testStore('has to come before the refused location does, after a failed refresh', (
      store,
      async,
    ) {
      load([berlin]);
      store.toggleAvailability(berlin, availability: false);
      async.elapse(const Duration(minutes: 5));
      expect(store.unavailableLocations, {berlin}, reason: 'the list is older than the refusal');

      load([berlin]);
      expect(store.unavailableLocations, isEmpty);
    });

    testStore('does not cut the minute of a second refusal short', (store, async) {
      store.toggleAvailability(berlin, availability: false);
      async.elapse(const Duration(seconds: 40));
      store.toggleAvailability(berlin, availability: false);
      load([berlin]);
      async.elapse(const Duration(seconds: 40));

      expect(store.unavailableLocations, {berlin});
    });

    testStore('without it, or with it switched off, leaves it unavailable', (store, async) {
      store.toggleAvailability(berlin, availability: false);
      async.elapse(const Duration(minutes: 5));
      load([]);
      expect(store.unavailableLocations, {berlin});

      load([berlin.copyWith(isAvailable: false)]);
      expect(store.unavailableLocations, {berlin});
    });

    testStore('a city gone alone is told apart from a country without servers', (store, _) {
      store
        ..toggleAvailability(berlin, availability: false, onlyCity: true)
        ..toggleAvailability(germany, availability: false, onlyCity: true);

      expect(store.isOnlyCityUnavailable(berlin), isTrue);
      expect(store.isOnlyCityUnavailable(germany), isFalse, reason: 'a country is no city');

      store.toggleAvailability(berlin, availability: false);
      expect(store.isOnlyCityUnavailable(berlin), isFalse);

      store
        ..toggleAvailability(berlin, availability: false, onlyCity: true)
        ..toggleAvailability(berlin, availability: true);
      expect(store.isOnlyCityUnavailable(berlin), isFalse);
    });
  });

  test('dispose tears down the reaction', () {
    UnavailableLocationsStore(locationsStore).dispose();
  });
}
