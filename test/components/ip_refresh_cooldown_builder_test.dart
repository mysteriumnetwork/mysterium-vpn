import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/components/ip_refresh_cooldown_builder.dart';
import 'package:mysterium_vpn/stores/ip_refresh_cooldown_store.dart';

void main() {
  late DateTime now;
  late Duration uptime;

  setUp(() {
    now = DateTime(2026, 12, 10, 12);
    uptime = Duration.zero;
  });

  IpRefreshCooldownStore newStore() => IpRefreshCooldownStore(now: () => now, uptime: () => uptime);

  void startCooldown(IpRefreshCooldownStore store, int seconds) =>
      store.onConnectResponse(seconds, askedForNewIp: true, isRefresh: false);

  Future<void> pumpBuilder(WidgetTester tester, IpRefreshCooldownStore store) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: IpRefreshCooldownBuilder(
        store: store,
        builder: (_, remaining) => Text('${remaining.inSeconds}s left'),
      ),
    ),
  );

  Future<void> elapse(WidgetTester tester, Duration duration) async {
    now = now.add(duration);
    uptime += duration;
    await tester.pump(duration);
  }

  testWidgets('builds with the time left and follows the clock', (tester) async {
    final store = newStore();
    startCooldown(store, 137);
    await pumpBuilder(tester, store);
    expect(find.text('137s left'), findsOneWidget);

    await elapse(tester, const Duration(seconds: 1));

    expect(find.text('136s left'), findsOneWidget);
  });

  testWidgets('rebuilds when a cooldown starts', (tester) async {
    final store = newStore();
    await pumpBuilder(tester, store);
    expect(find.text('0s left'), findsOneWidget);

    startCooldown(store, 60);
    await tester.pump();

    expect(find.text('60s left'), findsOneWidget);
  });

  testWidgets('clears the cooldown once it has run out', (tester) async {
    final store = newStore();
    startCooldown(store, 2);
    await pumpBuilder(tester, store);

    await elapse(tester, const Duration(seconds: 2));

    expect(find.text('0s left'), findsOneWidget);
    expect(store.cooldownUntil, isNull);
  });

  testWidgets('keeps counting down after the clock is set back', (tester) async {
    final store = newStore();
    startCooldown(store, 3);
    await pumpBuilder(tester, store);
    await elapse(tester, const Duration(seconds: 1));
    expect(find.text('2s left'), findsOneWidget);

    now = now.subtract(const Duration(hours: 2));
    await elapse(tester, const Duration(seconds: 1));
    expect(find.text('1s left'), findsOneWidget);

    await elapse(tester, const Duration(seconds: 1));
    expect(find.text('0s left'), findsOneWidget);
    expect(store.cooldownUntil, isNull);
  });

  // As after a sign-out, when the provider hands out a new store.
  testWidgets('follows a replaced store', (tester) async {
    final first = newStore();
    startCooldown(first, 137);
    await pumpBuilder(tester, first);

    final second = newStore();
    await pumpBuilder(tester, second);
    expect(find.text('0s left'), findsOneWidget);

    startCooldown(second, 60);
    await tester.pump();
    expect(find.text('60s left'), findsOneWidget);

    await elapse(tester, const Duration(seconds: 1));
    expect(find.text('59s left'), findsOneWidget);
  });
}
