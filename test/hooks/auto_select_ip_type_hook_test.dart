import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';

import '../support/mocks.dart';

void main() {
  VPNLocation place(String id) =>
      VPNLocation(id: id, ipType: IPType.datacenter, translations: const {}, countryCode: 'fr');

  /// Where the tunnel exits, and whether a connect is under way.
  late Observable<VPNLocation?> exit;
  late bool connecting;
  late MockLocationsQueryStore query;

  /// The hook as it is after launch, with the user on the residential tab.
  Future<void> pumpHook(WidgetTester tester) async {
    exit = Observable(place('fr'));
    connecting = false;
    final vpnStore = MockVpnStore();
    when(vpnStore.location).thenAnswer((_) => exit.value);
    when(vpnStore.isLoading).thenAnswer((_) => connecting);
    final locationsStore = MockLocationsStore();
    when(locationsStore.locationTypes).thenReturn([IPType.datacenter, IPType.residential]);
    query = MockLocationsQueryStore();
    when(query.ipType).thenReturn(IPType.residential);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          locationsStorePOD.overrideWithValue(locationsStore),
          locationsQueryStorePOD.overrideWithValue(query),
        ],
        child: HookBuilder(
          builder: (_) {
            useAutoSelectIPType();
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    clearInteractions(query);
  }

  testWidgets('leaves the tab alone when the exit moves without a connect', (tester) async {
    await pumpHook(tester);

    runInAction(() => exit.value = place('paris'));

    verifyNever(query.syncIPType(any));
  });

  testWidgets('follows a tunnel that was up at launch', (tester) async {
    await pumpHook(tester);
    runInAction(() => exit.value = null);
    clearInteractions(query);

    runInAction(() => exit.value = place('paris'));

    verify(query.syncIPType(IPType.datacenter)).called(1);
  });

  testWidgets('follows a connect to the type it got', (tester) async {
    await pumpHook(tester);

    connecting = true;
    runInAction(() => exit.value = place('paris'));

    verify(query.syncIPType(IPType.datacenter)).called(1);
  });
}
