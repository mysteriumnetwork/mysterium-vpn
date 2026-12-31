import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/discovery/domain_discovery.dart';

import 'discovery_fakes.dart';

// Hosts that answer, only later than the 3 seconds a user would wait.
void main() {
  late String config;
  setUp(() async => config = await discoveryJson());

  // The verdict and how long it took, on a fake clock. The primaries answer after
  // [delay], the fallbacks after [fallbackDelay].
  ({bool degraded, Duration took}) run(
    Duration delay,
    Future<void> Function(DomainDiscovery) check, {
    Duration fallbackDelay = Duration.zero,
    DiscoveryTuning tuning = const DiscoveryTuning(),
  }) => fakeAsync((async) {
    final service = testDiscovery(
      DiscoveryTestAdapter((options, _) async {
        if (options.uri.path.endsWith('config.json')) {
          return jsonResponse(config);
        }
        final primary = {appHost, apiHost}.contains(options.uri.host);
        await Future<void>.delayed(primary ? delay : fallbackDelay);
        return jsonResponse('{"status":"OK"}');
      }),
      now: () => DateTime.utc(2026, 12).add(async.elapsed),
      tuning: () => tuning,
    );
    Duration? took;
    unawaited(check(service).then((_) => took = async.elapsed));
    async.elapse(const Duration(hours: 1));
    expect(took, isNotNull, reason: 'the check never ended');
    return (degraded: service.degraded, took: took!);
  });

  test('is not blocked when a background check gets its answer', () {
    expect(run(const Duration(seconds: 5), (service) => service.warmBrowserHosts()), (
      degraded: false,
      took: const Duration(seconds: 5),
    ));
  });

  test('is blocked once two background checks go unanswered', () {
    expect(run(const Duration(seconds: 9), (service) => service.warmBrowserHosts()), (
      degraded: true,
      // The second is short: until the verdict, links open the primary.
      took: const Duration(seconds: 11),
    ));
  });

  test('is blocked when the fallback is slow to answer too', () {
    expect(
      run(
        const Duration(seconds: 9),
        (service) => service.warmBrowserHosts(),
        fallbackDelay: const Duration(seconds: 5),
      ),
      (degraded: true, took: const Duration(seconds: 16)),
    );
  });

  final api = Uri.https(apiHost);
  final fallbackApi = Uri.https(alternativeApiHost);

  test('an API that failed a request is not blocked when its check gets an answer', () {
    Future<void> confirm(DomainDiscovery service) =>
        service.confirmBlock(api, fallbackApi, reason: 'timeout');

    expect(run(const Duration(seconds: 5), confirm), (
      degraded: false,
      took: const Duration(seconds: 5),
    ));
    expect(run(const Duration(seconds: 9), confirm), (
      degraded: true,
      took: const Duration(seconds: 8),
    ));
  });

  test('a blocked API is won back when the check after its cooldown gets an answer', () {
    Future<void> recheck(DomainDiscovery service) async {
      await service.record(api, api, success: false);
      await service.record(api, fallbackApi, success: true);
      await Future<void>.delayed(const Duration(minutes: 31));
      await service.cachedCandidates(api);
      await Future<void>.delayed(const Duration(seconds: 10));
    }

    expect(run(const Duration(seconds: 5), recheck).degraded, isFalse);
    expect(run(const Duration(seconds: 9), recheck).degraded, isTrue);
  });

  test('gets the time remote config allows', () {
    expect(
      run(
        const Duration(seconds: 9),
        (service) => service.warmBrowserHosts(),
        tuning: const DiscoveryTuning(checkTimeout: Duration(seconds: 10)),
      ),
      (degraded: false, took: const Duration(seconds: 9)),
    );
  });

  test('does not hold up the retry of a page that failed to load', () {
    final page = Uri.https(appHost, '/account');

    expect(run(const Duration(seconds: 5), (service) => service.recordBrowserFailure(page, page)), (
      degraded: true,
      took: const Duration(seconds: 3),
    ));
  });
}
