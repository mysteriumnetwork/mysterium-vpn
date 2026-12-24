import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:mysterium_vpn/providers/session_teardown.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/smart_refresh_store.dart';
import 'package:mysterium_vpn/stores/stores.dart';

class _FakeLocationsStore extends Fake implements LocationsStore {}

class _FakeSmartRefreshStore extends Fake implements SmartRefreshStore {}

class _FakeNewsCenterRefreshStore extends Fake implements NewsCenterRefreshStore {}

class _FakeTunnelHealthStore extends Fake implements TunnelHealthStore {}

class _FakeVpnStore extends Fake implements VpnStore {
  int disposed = 0;

  @override
  Future<void> disposeStore() async => disposed++;
}

void main() {
  ProviderContainer makeContainer(List<Override> overrides) {
    final container = ProviderContainer(
      overrides: [
        // Read on every run; the real ones pull in the whole store graph.
        smartRefreshStorePOD.overrideWithValue(_FakeSmartRefreshStore()),
        newsCenterRefreshStorePOD.overrideWithValue(_FakeNewsCenterRefreshStore()),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('replaces a live session store', () async {
    final container = makeContainer([
      locationsStorePOD.overrideWith((ref) => _FakeLocationsStore()),
    ]);
    final before = container.read(locationsStorePOD);

    await container.read(sessionTeardownPOD).run();

    expect(container.read(locationsStorePOD), isNot(same(before)));
  });

  test('builds no session store that was not live', () async {
    final container = makeContainer([
      locationsStorePOD.overrideWith((ref) => _FakeLocationsStore()),
      tunnelHealthStorePOD.overrideWith((ref) => _FakeTunnelHealthStore()),
    ]);

    await container.read(sessionTeardownPOD).run();

    expect(container.exists(locationsStorePOD), isFalse);
    expect(container.exists(tunnelHealthStorePOD), isFalse);
  });

  test('disposes the VPN store before replacing it', () async {
    final container = makeContainer([
      vpnStorePOD.overrideWith((ref) => _FakeVpnStore()),
      tunnelHealthStorePOD.overrideWith((ref) => _FakeTunnelHealthStore()),
    ]);
    final before = container.read(vpnStorePOD) as _FakeVpnStore;

    await container.read(sessionTeardownPOD).run();

    expect(before.disposed, 1);
    expect(container.read(vpnStorePOD), isNot(same(before)));
  });
}
