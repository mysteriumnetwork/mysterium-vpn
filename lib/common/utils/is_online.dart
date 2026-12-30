import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

final _tunnel = RegExp(r'^tun\d+$');

/// Whether there is a network to send a request over.
///
/// Android 8 reports none while a VPN without a default route is up, such as our WireGuard
/// tunnel. There, a tunnel next to another interface with an address counts as online.
///
/// Never throws: that would leave the request hanging in the interceptor.
Future<bool> isOnline({
  bool? isAndroid,
  Future<List<NetworkInterface>> Function() interfaces = NetworkInterface.list,
}) async {
  final List<ConnectivityResult> connectivity;
  try {
    connectivity = await Connectivity().checkConnectivity();
  } catch (_) {
    // Android 11 can throw here. Unknown is not offline.
    return true;
  }
  if (connectivity.hasConnectivity || !(isAndroid ?? Platform.isAndroid)) {
    return connectivity.hasConnectivity;
  }
  try {
    final names = [for (final interface in await interfaces()) interface.name];
    return names.any(_tunnel.hasMatch) && !names.every(_tunnel.hasMatch);
  } catch (_) {
    return false;
  }
}
