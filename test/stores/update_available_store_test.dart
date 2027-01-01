import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

void main() async {
  late UpdateAvailableStore store;
  late MockRemoteConfigStore mockRemoteConfigStore;

  setUp(() {
    mockRemoteConfigStore = MockRemoteConfigStore();

    when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('0.0.0');

    store = UpdateAvailableStore(
      mockRemoteConfigStore,
      BuildInfo(buildNumber: 0, buildVersion: '0.0.0'),
    );
  });

  test('appUpdateAvailable returns false if current version >= latest stable', () {
    final store = UpdateAvailableStore(
      mockRemoteConfigStore,
      BuildInfo(buildNumber: 0, buildVersion: '3.0.0'),
    );
    when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(true);
    when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('2.0.0');

    store.updateAvailabilityFuture = ObservableFuture.value(null);

    expect(store.appUpdateAvailable, false);
  });

  test('appUpdateAvailable returns true if current version < latest stable', () {
    final store = UpdateAvailableStore(
      mockRemoteConfigStore,
      BuildInfo(buildNumber: 0, buildVersion: '1.0.0'),
    );

    when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(true);
    when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('2.0.0');

    store.updateAvailabilityFuture = ObservableFuture.value(null);

    expect(store.appUpdateAvailable, true);
  });

  test('appUpdateAvailable returns false if useStoreVersionChecker is false', () {
    final store = UpdateAvailableStore(
      mockRemoteConfigStore,
      BuildInfo(buildNumber: 0, buildVersion: '3.0.0'),
    );

    when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(false);
    when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('2.0.0');

    store.updateAvailabilityFuture = ObservableFuture.value(null);

    expect(store.appUpdateAvailable, false);
  });

  test('appUpdateAvailable returns false if useStoreVersionChecker is false', () {
    when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(false);
    when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('2.0.0');

    store.updateAvailabilityFuture = ObservableFuture.value(null);

    expect(store.appUpdateAvailable, true);
  });

  test(
    'appUpdateAvailable returns true if newVersionFuture is used and store version is bigger',
    () {
      final store = UpdateAvailableStore(
        mockRemoteConfigStore,
        BuildInfo(buildNumber: 0, buildVersion: '3.0.0'),
      );

      when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(true);
      when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('0.0.0');

      store.updateAvailabilityFuture = ObservableFuture.value(UpdateAvailability.updateAvailable);

      expect(store.appUpdateAvailable, true);
    },
  );

  test(
    'appUpdateAvailable returns false if newVersionFuture is used and store version is smaller',
    () {
      final store = UpdateAvailableStore(
        mockRemoteConfigStore,
        BuildInfo(buildNumber: 0, buildVersion: '3.0.0'),
      );

      when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(true);
      when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('0.0.0');

      store.updateAvailabilityFuture = ObservableFuture.value(
        UpdateAvailability.updateNotAvailable,
      );

      expect(store.appUpdateAvailable, false);
    },
  );

  test('appUpdateAvailable returns true if newVersionFuture is used and store version is smaller but CC version is bigger', () {
    final store = UpdateAvailableStore(
      mockRemoteConfigStore,
      BuildInfo(buildNumber: 0, buildVersion: '3.0.0'),
    );
    when(mockRemoteConfigStore.useStoreVersionChecker).thenReturn(true);
    when(mockRemoteConfigStore.latestStableAppVersion).thenReturn('6.0.0');

    store.updateAvailabilityFuture = ObservableFuture.value(UpdateAvailability.updateAvailable);

    expect(store.appUpdateAvailable, true);
  });

  for (final (configured, play, known) in [
    (true, null, true),
    (false, null, false),
    (false, UpdateAvailability.unknown, false),
    (false, UpdateAvailability.updateNotAvailable, true),
  ]) {
    test('the latest version is ${known ? 'known' : 'unknown'} with it '
        '${configured ? 'configured' : 'missing'} and ${play?.name ?? 'nothing'} from Play', () {
      when(mockRemoteConfigStore.hasLatestStableAppVersion).thenReturn(configured);
      store.updateAvailabilityFuture = ObservableFuture.value(play);

      expect(store.isLatestVersionKnown, known);
    });
  }
}
