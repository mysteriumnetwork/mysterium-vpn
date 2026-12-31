import 'dart:async';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

void main() {
  late LocationsStore store;
  late MockLocationsRepository mockRepository;
  late MockFilterService mockFilterService;
  late MockLocationsService mockLocationsService;
  late MockTalker mockLogger;
  late MockRemoteConfigStore mockRemoteConfigStore;
  late MockLocationsQueryStore mockQuery;
  late MockLocaleStore mockLocaleStore;
  late MockAuthSessionStore mockAuthSessionStore;

  late List<VPNLocation> mockResidential;
  late List<VPNLocation> mockDatacenter;

  void stubFetchSucceeds() {
    when(mockRepository.fetch(IPType.datacenter))
        .thenAnswer((_) async => VPNLocations(locations: mockDatacenter));
    when(mockRepository.fetch(IPType.residential))
        .thenAnswer((_) async => VPNLocations(locations: mockResidential));
  }

  LocationsStore newStore() => LocationsStore(
    mockRepository,
    mockFilterService,
    mockLocationsService,
    mockLogger,
    mockRemoteConfigStore,
    mockQuery,
    mockLocaleStore,
    mockAuthSessionStore,
  );

  setUp(() async {
    mockRepository = MockLocationsRepository();
    mockFilterService = MockFilterService();
    mockLocationsService = MockLocationsService();
    mockLogger = MockTalker();
    mockRemoteConfigStore = MockRemoteConfigStore();
    mockQuery = MockLocationsQueryStore();
    mockLocaleStore = MockLocaleStore();
    mockAuthSessionStore = MockAuthSessionStore();
    when(mockAuthSessionStore.accessTokenFuture)
        .thenAnswer((_) => ObservableFuture.value('test-token'));
    when(mockAuthSessionStore.accessToken).thenReturn('test-token');

    mockResidential = const [
      Mocks.locationResidentialUS,
      Mocks.locationResidentialDE,
      Mocks.locationResidentialGB,
      Mocks.locationResidentialNL,
    ];
    mockDatacenter = const [
      Mocks.locationDatacenterUS,
      Mocks.locationDatacenterDE,
      Mocks.locationDatacenterGB,
      Mocks.locationDatacenterNL,
    ];

    when(mockLocaleStore.currentLocale).thenReturn(const Locale('en'));
    when(mockQuery.ipType).thenReturn(IPType.residential);
    when(mockQuery.search).thenReturn('');
    when(mockQuery.searchTrimmed).thenReturn('');
    when(mockRemoteConfigStore.locationsRefreshInterval).thenReturn(const Duration(hours: 1));
    stubFetchSucceeds();
    when(mockRepository.watch(any)).thenAnswer((_) => const Stream.empty());
    when(
      mockFilterService.filterLocations(
        any,
        locale: anyNamed('locale'),
        keyword: anyNamed('keyword'),
        shouldSortList: anyNamed('shouldSortList'),
      ),
    ).thenAnswer((invocation) => invocation.positionalArguments[0] as List<VPNLocation>);

    store = newStore();
  });

  group('computed properties', () {
    setUp(() async {
      await store.dcLocationsFuture;
      await store.residentialLocationsFuture;
    });

    test('dcLocationFuture.value and residentialLocationsFuture.value', () async {
      expect(store.dcLocationsFuture.value, VPNLocations(locations: mockDatacenter));
      expect(store.residentialLocationsFuture.value, VPNLocations(locations: mockResidential));
    });
    test('locations(residential)', () {
      when(mockQuery.ipType).thenReturn(IPType.residential);
      expect(store.locations, mockResidential);
    });
    test('locations(datacenter)', () {
      when(mockQuery.ipType).thenReturn(IPType.datacenter);
      expect(store.locations, mockDatacenter);
    });
    test('countryCodes', () {
      final countries = {...mockDatacenter, ...mockResidential}.map((it) => it.countryCode).toSet();
      expect(store.countryCodes, countries);
    });
    test('isEmpty', () {
      expect(store.isEmpty, isFalse);
    });
    test('findById', () async {
      const residential = Mocks.locationResidentialGB;
      expect(await store.findById(residential.id, ipType: IPType.residential), residential);

      const datacenter = Mocks.locationDatacenterDE;
      expect(await store.findById(datacenter.id), datacenter);
    });
    test('findById returns null if not found', () async {
      expect(await store.findById('unknown_city', ipType: IPType.residential), isNull);
      expect(await store.findById('unknown_city'), isNull);
    });
    test('findParent', () async {
      expect(
        store.findParent(
          const VPNLocation(
            id: 'new_york',
            ipType: IPType.residential,
            translations: <String, String>{},
            countryCode: 'US',
          ),
        ),
        Mocks.locationResidentialUS,
      );
    });
    test('findParent returns null if not found', () async {
      expect(
        store.findParent(
          const VPNLocation(
            id: 'unknown_city',
            ipType: IPType.residential,
            translations: <String, String>{},
            countryCode: 'N/A',
          ),
        ),
        isNull,
      );
    });
  });

  group('insertInvalidLocations', () {
    test('prepends an invalid country to both residential and datacenter lists', () async {
      await store.dcLocationsFuture;
      await store.residentialLocationsFuture;
      final beforeRes = store.residentialLocationsFuture.value!.locations.length;
      final beforeDc = store.dcLocationsFuture.value!.locations.length;

      store.insertInvalidLocations();

      expect(store.residentialLocationsFuture.value!.locations.length, beforeRes + 1);
      expect(store.dcLocationsFuture.value!.locations.length, greaterThanOrEqualTo(beforeDc + 1));
    });
  });

  group('refresh after a first load that failed', () {
    // Nothing cached and both first fetches rejected: the state behind "no servers".
    Future<LocationsStore> storeWithFailedFirstLoad() async {
      when(mockRepository.fetch(any)).thenAnswer((_) => Future.error(Exception('offline')));
      final failed = newStore();
      addTearDown(failed.dispose);
      await expectLater(failed.dcLocationsFuture, throwsException);
      await expectLater(failed.residentialLocationsFuture, throwsException);
      expect(failed.hasNoServers, isTrue);
      clearInteractions(mockRepository);
      return failed;
    }

    test('refresh fetches again instead of stopping at the rejected list', () async {
      final failed = await storeWithFailedFirstLoad();
      stubFetchSucceeds();

      expect(await failed.refresh(IPType.datacenter), isTrue);

      verify(mockRepository.fetch(IPType.datacenter)).called(1);
      expect(failed.dcLocationsFuture.value, VPNLocations(locations: mockDatacenter));
    });

    test('refreshAll brings both lists back', () async {
      final failed = await storeWithFailedFirstLoad();
      stubFetchSucceeds();

      await failed.refreshAll();

      expect(failed.hasNoServers, isFalse);
      expect(failed.residentialLocationsFuture.value, VPNLocations(locations: mockResidential));
    });

    test('a retry that fails too reports it and leaves the list failed', () async {
      final failed = await storeWithFailedFirstLoad();

      expect(await failed.refresh(IPType.datacenter), isFalse);

      verify(mockRepository.fetch(IPType.datacenter)).called(1);
      expect(failed.dcLocationsFuture.status, FutureStatus.rejected);
    });
  });

  group('keeping the lists fresh', () {
    late DateTime now;
    late StreamController<VPNLocations> cache;

    /// The fetches asked for, each left open until the test answers it.
    late List<({IPType type, Completer<VPNLocations> answer})> fetches;

    final cached = VPNLocations(locations: const [Mocks.locationDatacenterUS]);
    final fresh = VPNLocations(locations: const [Mocks.locationDatacenterDE]);
    final fresher = VPNLocations(locations: const [Mocks.locationDatacenterGB]);

    setUp(() {
      now = DateTime(2026, 12, 30, 12);
      cache = StreamController<VPNLocations>.broadcast();
      addTearDown(cache.close);
      fetches = [];
      when(mockRepository.watch(IPType.datacenter)).thenAnswer((_) => cache.stream);
      when(mockRepository.fetch(any)).thenAnswer((invocation) {
        final fetch = (
          type: invocation.positionalArguments.single as IPType,
          answer: Completer<VPNLocations>(),
        );
        fetches.add(fetch);
        return fetch.answer.future;
      });
    });

    LocationsStore build() {
      final store = LocationsStore(
        mockRepository,
        mockFilterService,
        mockLocationsService,
        mockLogger,
        mockRemoteConfigStore,
        mockQuery,
        mockLocaleStore,
        mockAuthSessionStore,
        clock: () => now,
      );
      addTearDown(store.dispose);
      return store;
    }

    /// The datacenter fetches so far; every refresh of both lists adds one.
    List<Completer<VPNLocations>> datacenter() => [
      for (final fetch in fetches)
        if (fetch.type == IPType.datacenter) fetch.answer,
    ];

    /// A store whose launch fetches were answered with [fresh].
    Future<LocationsStore> launched() async {
      final store = build();
      await pumpEventQueue();
      for (final fetch in fetches) {
        fetch.answer.complete(fresh);
      }
      await pumpEventQueue();
      expect(store.dcLocationsFuture.value, fresh);
      return store;
    }

    test('launch shows the cached list while both lists are fetched', () async {
      final store = build();
      // Before anything reads the store, as when no view is up yet.
      cache.add(cached);
      await pumpEventQueue();

      expect(store.dcLocationsFuture.value, cached);
      expect(fetches.map((it) => it.type), [IPType.datacenter, IPType.residential]);
    });

    test('the launch fetch replaces the cached list that came first', () async {
      final store = build();
      cache.add(cached);
      await pumpEventQueue();
      // A signed-out answer is not saved, so no database event follows.
      datacenter().single.complete(fresh);
      await pumpEventQueue();

      expect(store.dcLocationsFuture.value, fresh);
    });

    test('a launch fetch that ends after a sign-in is dropped', () async {
      final store = build();
      await pumpEventQueue();
      store.refreshAll(invalidate: true).ignore();
      await pumpEventQueue();
      datacenter().last.complete(fresher);
      await pumpEventQueue();
      datacenter().first.complete(fresh);
      await pumpEventQueue();

      expect(store.dcLocationsFuture.value, fresher);
    });

    test('a failed launch fetch keeps the cached list', () async {
      final store = build();
      cache.add(cached);
      await pumpEventQueue();
      datacenter().single.completeError(Exception('offline'));
      await pumpEventQueue();

      expect(store.dcLocationsFuture.value, cached);
      expect(store.dcLocationsFuture.status, FutureStatus.fulfilled);
    });

    for (final error in [
      Exception('broken'),
      ApiException(
        RequestOptions(),
        'offline',
        code: 0,
        kind: ApiErrorKind.offline,
        identifier: 'x',
        endpoint: '/x',
        severity: ExceptionSeverity.low,
      ),
    ]) {
      test('a refresh failing with ${error.runtimeType} keeps the last list', () async {
        final store = await launched();
        final refreshed = store.refresh(IPType.datacenter);
        await pumpEventQueue();
        datacenter().last.completeError(error);

        expect(await refreshed, isFalse);
        expect(store.dcLocationsFuture.value, fresh);
      });
    }

    test('coming back within a minute fetches nothing', () async {
      final store = await launched();
      now = now.add(const Duration(seconds: 59));
      await store.refreshStale();

      expect(fetches, hasLength(2));
    });

    test('coming back after a minute fetches both lists once', () async {
      final store = await launched();
      now = now.add(const Duration(minutes: 1));
      store
        ..refreshStale().ignore()
        ..refreshStale().ignore();
      await pumpEventQueue();
      expect(fetches, hasLength(4));

      datacenter().last.complete(fresher);
      await pumpEventQueue();
      expect(store.dcLocationsFuture.value, fresher);
    });

    test(
      'the periodic refresh skips a list fetched on the way back to the app',
      () => fakeAsync((async) {
        void pass(Duration time) {
          now = now.add(time);
          async.elapse(time);
        }

        when(mockQuery.ipType).thenReturn(IPType.datacenter);
        when(mockRemoteConfigStore.locationsRefreshInterval)
            .thenReturn(const Duration(minutes: 10));
        when(mockRepository.fetch(any)).thenAnswer((invocation) async {
          fetches.add((type: invocation.positionalArguments.single as IPType, answer: Completer()));
          return fresh;
        });
        final store = build();
        pass(const Duration(minutes: 9, seconds: 59));
        store.refreshStale().ignore();
        pass(const Duration(seconds: 2));
        expect(datacenter(), hasLength(2));

        pass(const Duration(minutes: 10));
        expect(datacenter(), hasLength(3));
      }),
    );

    test('a failed refresh counts for the minute as well', () async {
      final store = await launched();
      now = now.add(const Duration(minutes: 1));
      store.refreshStale().ignore();
      await pumpEventQueue();
      for (final fetch in fetches.skip(2)) {
        fetch.answer.completeError(Exception('offline'));
      }
      await pumpEventQueue();
      await store.refreshStale();

      expect(fetches, hasLength(4));
    });

    test('coming back while the launch fetch runs does not repeat it', () async {
      final store = build();
      await pumpEventQueue();
      now = now.add(const Duration(seconds: 5));
      await store.refreshStale();

      expect(fetches, hasLength(2));
    });

    test('a clock set back does not hold the refresh', () async {
      final store = await launched();
      now = now.subtract(const Duration(days: 1));
      store.refreshStale().ignore();
      await pumpEventQueue();

      expect(fetches, hasLength(4));
    });

    test('a forced refresh ignores how fresh the list is', () async {
      final store = await launched();
      final refreshed = store.refresh(IPType.datacenter);
      await pumpEventQueue();
      datacenter().last.complete(fresher);

      expect(await refreshed, isTrue);
      expect(store.dcLocationsFuture.value, fresher);
    });

    test('forced refreshes made during a fetch share the one that follows it', () async {
      final store = await launched();
      final first = store.refresh(IPType.datacenter);
      await pumpEventQueue();
      final second = store.refresh(IPType.datacenter);
      final third = store.refresh(IPType.datacenter);
      await pumpEventQueue();
      expect(datacenter(), hasLength(2));

      datacenter().last.complete(fresh);
      await pumpEventQueue();
      expect(datacenter(), hasLength(3));

      datacenter().last.complete(fresher);
      expect(await Future.wait([first, second, third]), [true, true, true]);
      expect(datacenter(), hasLength(3));
      expect(store.dcLocationsFuture.value, fresher);
    });

    test('a refresh started before a sign-in does not undo what the sign-in fetched', () async {
      final store = await launched();
      store.refresh(IPType.datacenter).ignore();
      await pumpEventQueue();
      store.refreshAll(invalidate: true).ignore();
      await pumpEventQueue();
      final [_, signedOut, signedIn] = datacenter();

      signedIn.complete(fresher);
      await pumpEventQueue();
      signedOut.complete(cached);
      await pumpEventQueue();

      expect(store.dcLocationsFuture.value, fresher);
    });

    test('of two sign-ins in a row the later one counts', () async {
      final store = await launched();
      store.refreshAll(invalidate: true).ignore();
      store.refreshAll(invalidate: true).ignore();
      await pumpEventQueue();
      final [_, first, second] = datacenter();

      second.complete(fresher);
      await pumpEventQueue();
      first.complete(cached);
      await pumpEventQueue();

      expect(store.dcLocationsFuture.value, fresher);
    });

    test('a refresh asked for during a sign-in waits for its lists', () async {
      final store = await launched();
      store.refresh(IPType.datacenter).ignore();
      await pumpEventQueue();
      final waiting = store.refresh(IPType.datacenter);
      store.refreshAll(invalidate: true).ignore();
      await pumpEventQueue();
      datacenter()[1].complete(cached);
      await pumpEventQueue();
      expect(datacenter(), hasLength(3), reason: 'the sign-in fetch is still running');

      datacenter()[2].completeError(Exception('offline'));
      await pumpEventQueue();
      expect(store.dcLocationsFuture.value, fresh);
      datacenter()[3].completeError(Exception('offline'));

      expect(await waiting, isFalse);
      expect(store.dcLocationsFuture.value, fresh);
    });
  });
}
