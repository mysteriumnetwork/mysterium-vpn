import 'package:mobx/mobx.dart';

part 'ip_refresh_cooldown_store.g.dart';

// ignore: library_private_types_in_public_api
class IpRefreshCooldownStore = _IpRefreshCooldownStore with _$IpRefreshCooldownStore;

final _stopwatch = Stopwatch()..start();

Duration _stopwatchUptime() => _stopwatch.elapsed;

/// How long until the backend lets a refresh get a new IP again.
abstract class _IpRefreshCooldownStore with Store {
  _IpRefreshCooldownStore({
    DateTime Function() now = DateTime.now,
    Duration Function() uptime = _stopwatchUptime,
  }) : _now = now,
       _uptime = uptime;

  final DateTime Function() _now;
  final Duration Function() _uptime;
  Duration _ttl = Duration.zero;
  Duration _startedAt = Duration.zero;

  /// When another unique IP can be requested; null without a cooldown.
  @observable
  DateTime? cooldownUntil;

  /// Bumped when the backend suppressed a refresh; drives the snackbar.
  @observable
  int limitNoticeEpoch = 0;

  /// Time left, by whichever clock has seen more of the cooldown pass.
  Duration get remaining {
    final until = cooldownUntil;
    if (until == null) {
      return Duration.zero;
    }
    // The wall clock can be set back; the uptime clock stops while the device sleeps.
    final byWallClock = until.difference(_now());
    final byUptime = _ttl - (_uptime() - _startedAt);
    final left = byWallClock < byUptime ? byWallClock : byUptime;
    return left.isNegative ? Duration.zero : left;
  }

  /// Takes `unique_ips_ttl` from a connect response.
  @action
  void onConnectResponse(int? ttlSeconds, {required bool askedForNewIp, required bool isRefresh}) {
    if (ttlSeconds == null || ttlSeconds <= 0) {
      // A connect that keeps its IP says nothing about the limit.
      if (askedForNewIp) {
        cooldownUntil = null;
      }
      return;
    }
    _ttl = Duration(seconds: ttlSeconds);
    _startedAt = _uptime();
    cooldownUntil = _now().add(_ttl);
    if (isRefresh) {
      limitNoticeEpoch++;
    }
  }

  /// Called once it has run out, so a clock set back cannot bring it back.
  @action
  void clear() => cooldownUntil = null;
}
