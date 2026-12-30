import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';

import 'mocks.dart';

/// A [MockLocalDBService] that keeps the split tunneling settings of one account.
MockLocalDBService splitTunnelDb() {
  final db = MockLocalDBService();
  var enabled = false;
  var mode = SplitTunnelMode.exclude;
  final apps = <SplitTunnelMode, List<String>>{};
  when(db.getSplitTunnelEnabled()).thenAnswer((_) async => enabled);
  when(db.setSplitTunnelEnabled(value: anyNamed('value')))
      .thenAnswer((call) async => enabled = call.namedArguments[#value] as bool);
  when(db.getSplitTunnelMode()).thenAnswer((_) async => mode);
  when(db.setSplitTunnelMode(any))
      .thenAnswer((call) async => mode = call.positionalArguments.single as SplitTunnelMode);
  when(db.getSplitTunnelApps(any))
      .thenAnswer((call) async => apps[call.positionalArguments.single] ?? const []);
  when(db.setSplitTunnelApps(any, any)).thenAnswer((call) async {
    final [mode as SplitTunnelMode, ids as List<String>] = call.positionalArguments;
    apps[mode] = ids;
  });
  return db;
}
