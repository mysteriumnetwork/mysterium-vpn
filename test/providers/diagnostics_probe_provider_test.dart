import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/services/discovery/domain_discovery.dart';
import 'package:mysterium_vpn/services/services.dart';

import '../support/mocks.dart';

class _FakeDiscovery extends Fake implements DomainDiscovery {
  @override
  Future<List<Uri>> cachedCandidates(Uri original) async => [
    original.replace(host: 'backup.example'),
    original,
  ];
}

void main() {
  test('the DNS check follows the API to a backup domain', () async {
    final api = MockVpnApi();
    when(api.getInfrastructure()).thenReturn(MockInfrastructure());
    final container = ProviderContainer(
      overrides: [
        vpnApiPOD.overrideWithValue(api),
        domainDiscoveryPOD.overrideWithValue(_FakeDiscovery()),
      ],
    );
    addTearDown(container.dispose);

    final probe = container.read(diagnosticsProbePOD) as NetworkDiagnosticsProbe;

    expect(Uri.parse(Env.baseUrl).host, isNot('backup.example'));
    expect(await probe.apiHost(), 'backup.example');
  });
}
