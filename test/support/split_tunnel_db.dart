import 'package:mockito/mockito.dart';

import 'mocks.dart';

/// A [MockLocalDBService] that keeps the split tunneling settings of one account.
MockLocalDBService splitTunnelDb() {
  final db = MockLocalDBService();
  var enabled = false;
  var apps = const <String>[];
  when(db.getSplitTunnelEnabled()).thenAnswer((_) async => enabled);
  when(db.setSplitTunnelEnabled(value: anyNamed('value')))
      .thenAnswer((call) async => enabled = call.namedArguments[#value] as bool);
  when(db.getSplitTunnelApps()).thenAnswer((_) async => apps);
  when(db.setSplitTunnelApps(any))
      .thenAnswer((call) async => apps = call.positionalArguments.single as List<String>);
  return db;
}
