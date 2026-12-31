/// Tunables for domain discovery, from the ConfigCat JSON `domainDiscoveryConfig`.
class DiscoveryTuning {
  const DiscoveryTuning({
    this.enabled = true,
    this.checkInterval = const Duration(minutes: 30),
    this.checkTimeout = const Duration(seconds: 8),
    this.cooldown = const Duration(minutes: 30),
    this.refreshInterval = const Duration(hours: 1),
  });

  factory DiscoveryTuning.fromJson(Map<String, dynamic> json) {
    const defaults = DiscoveryTuning();

    // Anything over a day is a typo that would strand the feature that long.
    const ceilingMinutes = 24 * 60;

    Duration minutes(String key, Duration fallback, {int min = 1}) {
      final value = json[key];
      final inRange = value is int && value >= min && value <= ceilingMinutes;
      return inRange ? Duration(minutes: value) : fallback;
    }

    final enabled = json['enabled'];
    final checkSeconds = json['checkTimeoutSeconds'];

    return DiscoveryTuning(
      enabled: enabled is bool ? enabled : defaults.enabled,
      // Zero turns the background check off and leaves failover on.
      checkInterval: minutes('checkIntervalMinutes', defaults.checkInterval, min: 0),
      // Under three seconds cuts slow links off; over thirty is a typo.
      checkTimeout: checkSeconds is int && checkSeconds >= 3 && checkSeconds <= 30
          ? Duration(seconds: checkSeconds)
          : defaults.checkTimeout,
      cooldown: minutes('cooldownMinutes', defaults.cooldown),
      refreshInterval: minutes('refreshIntervalMinutes', defaults.refreshInterval),
    );
  }

  /// Master switch for the whole feature.
  final bool enabled;

  /// How often the browser hosts are health-checked in the background.
  final Duration checkInterval;

  /// How long a background health check waits for an answer.
  final Duration checkTimeout;

  /// How long a failed host is deprioritised.
  final Duration cooldown;

  /// How long a verified configuration is reused before refetching.
  final Duration refreshInterval;
}
