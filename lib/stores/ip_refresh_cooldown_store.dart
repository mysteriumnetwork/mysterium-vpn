import 'package:mobx/mobx.dart';

part 'ip_refresh_cooldown_store.g.dart';

// ignore: library_private_types_in_public_api
class IpRefreshCooldownStore = _IpRefreshCooldownStore with _$IpRefreshCooldownStore;

/// How long until the backend lets a refresh get a new IP again.
abstract class _IpRefreshCooldownStore with Store {
  _IpRefreshCooldownStore({DateTime Function() now = DateTime.now}) : _now = now;

  final DateTime Function() _now;
  Duration _ttl = Duration.zero;

  /// When another unique IP can be requested; null without a cooldown.
  @observable
  DateTime? cooldownUntil;

  /// Bumped when the backend suppressed a refresh; drives the snackbar.
  @observable
  int limitNoticeEpoch = 0;

  /// Time left, capped at the TTL so a clock set backwards cannot extend it.
  Duration get remaining {
    final until = cooldownUntil;
    if (until == null) {
      return Duration.zero;
    }
    final left = until.difference(_now());
    if (left.isNegative) {
      return Duration.zero;
    }
    return left > _ttl ? _ttl : left;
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
    cooldownUntil = _now().add(_ttl);
    if (isRefresh) {
      limitNoticeEpoch++;
    }
  }

  /// Called once it has run out, so a clock set back cannot bring it back.
  @action
  void clear() => cooldownUntil = null;
}
