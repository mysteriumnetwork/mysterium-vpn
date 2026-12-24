/// How a protocol switch the app made for the user ended, unless it threw.
enum ProtocolSwitchOutcome {
  /// On the new protocol, connected again if the tunnel was up before.
  switched,

  /// On the new protocol, but the connect over it failed.
  notReconnected,

  /// On another protocol: a later pick overtook it, or the store turned it down.
  superseded,
}
