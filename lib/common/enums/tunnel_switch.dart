/// What a switch that began on a live tunnel did with that tunnel.
enum TunnelSwitchPath {
  /// The gateway stayed: the exit moved under the tunnel, which was not touched.
  kept,

  /// Another gateway: the tunnel stayed up while its server was replaced.
  swapped,

  /// The config was fetched through the tunnel, which was then replaced.
  reconnected,

  /// The fetch through the tunnel got no answer, so the tunnel came down first.
  fallback,

  /// Teardown, then fetch: switched off, or the tunnel was not fit to fetch through.
  teardownFirst,

  /// The fetch failed and the tunnel stayed: a refusal, no network or a local error.
  refused,
}

/// Why a switch did not keep the tunnel it began on.
enum TunnelSwitchReason {
  /// Another gateway, or another resolver.
  configChanged,

  /// The tunnel was not brought up by the app, so its config is not known.
  unknownTunnel,

  /// The tunnel went down while the config was fetched.
  tunnelDropped,

  /// The request needs the user's closest region, and none was measured off a tunnel.
  regionUnmeasured,

  /// The health check found the tunnel degraded, so it was not trusted with the fetch.
  tunnelDegraded,

  /// The tunnel's server could not be replaced in place, so the tunnel was.
  swapFailed,
}
