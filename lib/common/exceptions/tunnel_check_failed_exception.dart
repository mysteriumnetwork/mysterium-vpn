/// A tunnel check or engine start failed; already shown via `connectionError`, so just stop.
class TunnelCheckFailedException implements Exception {
  const TunnelCheckFailedException();
}
