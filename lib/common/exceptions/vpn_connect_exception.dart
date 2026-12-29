class VpnConnectException implements Exception {
  VpnConnectException(this.message);
  final String message;
  final int code = 1111;
  @override
  String toString() => '$message!';
}

/// The tunnel cannot treat the picked apps as asked, so trying again does not help.
class SplitTunnelRefusedException extends VpnConnectException {
  SplitTunnelRefusedException(super.message);
}
