import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/stores/ip_refresh_cooldown_store.dart';

void main() {
  late DateTime now;
  late Duration uptime;
  late IpRefreshCooldownStore store;

  setUp(() {
    now = DateTime(2026, 12, 9, 12);
    uptime = const Duration(minutes: 7);
    store = IpRefreshCooldownStore(now: () => now, uptime: () => uptime);
  });

  // Awake, both clocks move together.
  void pass(Duration time) {
    now = now.add(time);
    uptime += time;
  }

  void hitLimit() => store.onConnectResponse(137, askedForNewIp: true, isRefresh: true);

  test('starts without a cooldown', () {
    expect(store.cooldownUntil, isNull);
    expect(store.remaining, Duration.zero);
    expect(store.limitNoticeEpoch, 0);
  });

  test('a positive TTL starts a cooldown ending that many seconds from now', () {
    hitLimit();

    expect(store.cooldownUntil, now.add(const Duration(seconds: 137)));
    expect(store.remaining, const Duration(seconds: 137));
  });

  test('remaining follows the clock instead of counting ticks', () {
    hitLimit();

    // As after a background/resume: the device slept, only the wall clock moved on.
    now = now.add(const Duration(seconds: 100));

    expect(store.remaining, const Duration(seconds: 37));
  });

  test('remaining is zero once the cooldown has passed', () {
    hitLimit();
    now = now.add(const Duration(seconds: 500));

    expect(store.remaining, Duration.zero);
  });

  test('remaining never exceeds the TTL when the clock moves backwards', () {
    hitLimit();
    now = now.subtract(const Duration(hours: 2));

    expect(store.remaining, const Duration(seconds: 137));
  });

  test('a clock set back does not extend the cooldown', () {
    hitLimit();
    now = now.subtract(const Duration(hours: 2));

    pass(const Duration(seconds: 100));
    expect(store.remaining, const Duration(seconds: 37));

    pass(const Duration(seconds: 37));
    expect(store.remaining, Duration.zero);
  });

  test('a later TTL replaces the running cooldown', () {
    hitLimit();
    pass(const Duration(seconds: 30));

    store.onConnectResponse(600, askedForNewIp: false, isRefresh: false);

    expect(store.remaining, const Duration(seconds: 600));
  });

  for (final ttl in [0, null, -5]) {
    test('TTL $ttl does not start a cooldown', () {
      store.onConnectResponse(ttl, askedForNewIp: true, isRefresh: true);

      expect(store.cooldownUntil, isNull);
      expect(store.limitNoticeEpoch, 0);
    });

    test('TTL $ttl clears a running cooldown when a new IP was asked for', () {
      hitLimit();
      store.onConnectResponse(ttl, askedForNewIp: true, isRefresh: false);

      expect(store.cooldownUntil, isNull);
      expect(store.remaining, Duration.zero);
    });

    // A reconnect that keeps its IP says nothing about the limit.
    test('TTL $ttl keeps a running cooldown when no new IP was asked for', () {
      hitLimit();
      store.onConnectResponse(ttl, askedForNewIp: false, isRefresh: false);

      expect(store.remaining, const Duration(seconds: 137));
    });
  }

  // Otherwise a clock set back after the cooldown ended would bring it back.
  test('a cleared cooldown stays gone when the clock moves back', () {
    hitLimit();
    now = now.add(const Duration(seconds: 200));

    store.clear();
    now = now.subtract(const Duration(hours: 1));

    expect(store.cooldownUntil, isNull);
    expect(store.remaining, Duration.zero);
  });

  test('a suppressed refresh raises the limit notice', () {
    hitLimit();

    expect(store.limitNoticeEpoch, 1);
  });

  test('a plain connect at the limit starts the cooldown without a notice', () {
    store.onConnectResponse(137, askedForNewIp: false, isRefresh: false);

    expect(store.cooldownUntil, isNotNull);
    expect(store.limitNoticeEpoch, 0);
  });
}
