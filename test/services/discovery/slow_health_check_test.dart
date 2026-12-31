import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/discovery/domain_discovery.dart';

import 'discovery_fakes.dart';

// A web host that answers, only later than the 3 seconds a user would wait.
void main() {
  late String config;
  setUp(() async => config = await discoveryJson());

  // The verdict and how long it took, on a fake clock. The primary answers after
  // [delay], the fallback at once.
  ({bool degraded, Duration took}) run(
    Duration delay,
    Future<void> Function(DomainDiscovery) check, {
    DiscoveryTuning tuning = const DiscoveryTuning(),
  }) => fakeAsync((async) {
    final service = testDiscovery(
      DiscoveryTestAdapter((options, _) async {
        if (options.uri.path.endsWith('config.json')) {
          return jsonResponse(config);
        }
        if (options.uri.host == appHost) {
          await Future<void>.delayed(delay);
        }
        return jsonResponse('{"status":"OK"}');
      }),
      tuning: () => tuning,
    );
    Duration? took;
    unawaited(check(service).then((_) => took = async.elapsed));
    async.elapse(const Duration(minutes: 2));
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
      took: const Duration(seconds: 16),
    ));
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
