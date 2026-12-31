import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';

import 'mocks.dart';

extension VpnStoreStubs on MockVpnStore {
  /// What a tap does; null is a store busy with another action.
  void stubToggleAction(ConnectionAction? action) => when(
    toggleActionFor(
      location: anyNamed('location'),
      intent: anyNamed('intent'),
      targetIp: anyNamed('targetIp'),
    ),
  ).thenReturn(action);
}
