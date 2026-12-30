import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';

import '../support/mocks.dart';

void main() {
  test('the API and web app have backups before any list was ever downloaded', () async {
    final config = MockRemoteConfigStore();
    when(config.domainDiscoveryConfig).thenReturn(const DiscoveryTuning());
    final container = ProviderContainer(
      overrides: [
        sharedPreferenceServicePOD.overrideWithValue(MockSharedPreferenceService()),
        remoteConfigStorePOD.overrideWithValue(config),
        analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
      ],
    );
    addTearDown(container.dispose);
    final discovery = container.read(domainDiscoveryPOD);

    // The test binding answers every real request with a 400, so no list can be fetched.
    for (final original in [Uri.parse(Env.baseUrl), Env.webAppUri]) {
      final candidates = await discovery.candidatesAfterFailure(original);

      expect(candidates.first.host, original.host);
      expect(candidates.length, greaterThan(1), reason: '${original.host} has no backup');
    }
  });
}
