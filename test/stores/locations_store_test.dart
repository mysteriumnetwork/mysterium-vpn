import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/models/models.dart' hide Response;
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:talker/talker.dart';

import 'locations_store_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<LocationsRepository>(),
  MockSpec<FilterService>(),
  MockSpec<LocationsService>(),
  MockSpec<Talker>(unsupportedMembers: {#configure}),
  MockSpec<RemoteConfigStore>(),
  MockSpec<LocationsQueryStore>(),
  MockSpec<LocaleStore>(),
  MockSpec<AuthSessionStore>(),
])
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
}
