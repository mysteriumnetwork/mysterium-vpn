import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/discovery/domain_discovery.dart';
import 'package:talker/talker.dart';

import 'discovery_fakes.dart';

void main() {
  test('validates schema only after authenticating the payload', () async {
    final valid = await discoveryJson();
    for (final source in ['{}', 'null', '$valid{}']) {
      await expectLater(parseTestConfig(source), throwsFormatException);
    }
    for (final change in <void Function(Map<String, dynamic>)>[
      (signed) {
        signed['schema_version'] = 2;
      },
      (signed) {
        signed['version'] = null;
      },
      (signed) {
        signed['expires_at'] = '2020-01-01T00:00:00Z';
      },
      (signed) {
        signed['mappings'] = {
          apiHost: ['https://$alternativeApiHost'],
        };
      },
      (signed) {
        signed['mappings'] = {
          apiHost: ['127.0.0.1'],
        };
      },
      (signed) {
        signed['mappings'] = {apiHost: <String>[]};
      },
    ]) {
      final envelope = jsonDecode(valid) as Map<String, dynamic>;
      change(envelope['signed'] as Map<String, dynamic>);
      await expectLater(parseTestConfig(await signTestEnvelope(envelope)), throwsFormatException);
    }
    expect((await parseTestConfig(valid)).mappings[apiHost], [alternativeApiHost]);
  });

  test('authenticated discovery can introduce new domain replacements', () async {
    final config = await parseTestConfig(
      await discoveryJson(
        mappings: {
          apiHost: ['new-mirror.example'],
          'new-api.example': ['new-alternative.example'],
        },
      ),
    );
    expect(config.mappings[apiHost], ['new-mirror.example']);
    expect(config.mappings['new-api.example'], ['new-alternative.example']);
  });

  test('uses Raw on invalid Pages config, coalesces refresh and persists state', () async {
    final adapter = DiscoveryTestAdapter(
      (options, _) async => jsonResponse(
        options.uri.host == 'static-resources-hub.github.io' ? '{}' : await discoveryJson(),
      ),
    );
    final storage = <String, String>{};
    var now = DateTime.utc(2026, 11, 16);
    final service = testDiscovery(adapter, storage: storage, now: () => now);
    final original = Uri.https(apiHost, '/api/v1/test', {'secret': 'never-cache'});
    expect(await service.cachedCandidates(original), [original]);
    expect(adapter.calls, isEmpty);
    await Future.wait(List.generate(10, (_) => service.candidatesAfterFailure(original)));
    expect(adapter.calls.length, 2);
    expect(adapter.calls.every((it) => it.headers['Authorization'] == null), isTrue);
    await service.record(original, original, success: false);
    final alternative = original.replace(host: alternativeApiHost);
    await service.record(original, alternative, success: true);
    expect(storage.values.single, isNot(contains('never-cache')));
    final restarted = testDiscovery(adapter, storage: storage, now: () => now);
    expect((await restarted.cachedCandidates(original)).first, alternative);
    await restarted.candidatesAfterFailure(original);
    expect(adapter.calls.length, 2);
    now = now.add(const Duration(minutes: 31));
    // A lapsed cooldown alone does not put requests back on the primary.
    expect((await restarted.cachedCandidates(original)).first, alternative);
  });

  test('failed refresh retains expired cache and retries on demand each hour', () async {
    final storage = <String, String>{};
    var now = DateTime.utc(2026, 11, 16);
    var offline = false;
    final adapter = DiscoveryTestAdapter(
      (_, _) async => offline ? jsonResponse('{}', 503) : jsonResponse(await discoveryJson()),
    );
    final service = testDiscovery(adapter, storage: storage, now: () => now);
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);
    offline = true;
    now = now.add(const Duration(hours: 2));
    expect((await service.candidatesAfterFailure(original)).length, 2);
    expect(adapter.calls.length, 3);
    await service.candidatesAfterFailure(original);
    expect(adapter.calls.length, 3);
    final state = jsonDecode(storage.values.single) as Map<String, dynamic>;
    final config = state['config'] as Map<String, dynamic>;
    final signed = config['signed'] as Map<String, dynamic>;
    signed['expires_at'] = '2026-02-01T00:00:00Z';
    state['config'] = jsonDecode(await signTestEnvelope(config));
    storage[DomainDiscovery.cacheKey] = jsonEncode(state);
    final restarted = testDiscovery(adapter, storage: storage, now: () => now);
    expect((await restarted.candidatesAfterFailure(original)).length, 2);
    expect(adapter.calls.length, 5);
  });

  test('corrupt cache and failed persistence do not break requests', () async {
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = DomainDiscovery(
      read: (_) => 'broken',
      write: (_, _) async => throw Exception('read only'),
      client: adapterClient(adapter),
      verifier: testVerifier,
      apiHosts: {apiHost},
    );
    addTearDown(service.close);
    expect((await service.candidatesAfterFailure(Uri.https(apiHost))).length, 2);
  });

  test('browser probes exclude URL credentials, path and query', () async {
    final logger = Talker(settings: TalkerSettings(useConsoleLogs: false));
    final adapter = DiscoveryTestAdapter((options, _) async {
      expect(options.headers['Authorization'], isNull);
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      expect(options.uri.path, '/api/v1/healthcheck');
      expect(options.uri.query, isEmpty);
      expect(options.uri.userInfo, isEmpty);
      return options.uri.host == alternativeAppHost
          ? jsonResponse('{}', 403)
          : jsonResponse('{"status":"OK"}');
    });
    // No re-check due, so the fallback is probed before the primary.
    final service = testDiscovery(
      adapter,
      logger: logger,
      tuning: () => const DiscoveryTuning(checkInterval: Duration.zero),
    );
    // Only a degraded service probes at all, so give it something to go on.
    final apiOrigin = Uri.https(apiHost);
    await service.candidatesAfterFailure(apiOrigin);
    await service.record(apiOrigin, apiOrigin.replace(host: alternativeApiHost), success: true);

    final original = Uri.parse('https://$appHost/oauth/authorize?code_challenge=secret#fragment');
    final resolved = await service.resolveBrowserUrl(original);

    // The fallback is tried first and fails, so the primary wins it back.
    expect(resolved, original);
    final logs = logger.history.map((it) => it.message).join('\n');
    expect(logs, contains('Browser endpoint failed health check: https://$alternativeAppHost'));
    expect(logs, contains('Verified configuration from https://static-resources-hub.github.io'));
    expect(logs, isNot(contains('code_challenge')));
    expect(logs, isNot(contains('secret')));
    expect(logs, isNot(contains('fragment')));
    final calls = adapter.calls.length;
    expect(
      await service.resolveBrowserUrl(Uri.https('accounts.google.com')),
      Uri.https('accounts.google.com'),
    );
    expect(adapter.calls.length, calls);
  });

  test('a healthy origin is never written to storage', () async {
    final storage = <String, String>{};
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, storage: storage);
    final original = Uri.https(apiHost);
    // Load a verified config so the "no alternatives" short-circuit cannot be
    // what keeps storage empty.
    await service.candidatesAfterFailure(original);
    storage.clear();

    await service.record(original, original, success: true);
    await service.record(original, original, success: true);

    expect(storage, isEmpty);
    expect(service.degraded, isFalse);
  });

  test('a browser URL is handed back untouched while nothing is known to fail', () async {
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter);
    final original = Uri.https(appHost, '/login');

    expect(await service.resolveBrowserUrl(original), original);

    // No health check, no config fetch: a user who is not blocked pays nothing.
    expect(adapter.calls, isEmpty);
  });

  test('once degraded, a browser URL resolves through a probed fallback', () async {
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      return options.uri.host == appHost
          ? htmlResponse('<html>blocked</html>')
          : jsonResponse('{"status":"OK"}');
    });
    final logger = Talker(settings: TalkerSettings(useConsoleLogs: false));
    final service = testDiscovery(
      adapter,
      logger: logger,
      tuning: () => const DiscoveryTuning(checkInterval: Duration.zero),
    );
    final apiOrigin = Uri.https(apiHost);
    // The API failing over is the evidence that makes the browser path engage.
    await service.candidatesAfterFailure(apiOrigin);
    await service.record(apiOrigin, apiOrigin.replace(host: alternativeApiHost), success: true);
    expect(service.degraded, isTrue);

    final resolved = await service.resolveBrowserUrl(Uri.https(appHost, '/login'));

    expect(resolved.host, alternativeAppHost);
    // The fallback is probed before the user is sent to it, and the blocked
    // primary is never tried.
    expect(adapter.calls.map((it) => it.uri.host), isNot(contains(appHost)));
    expect(
      logger.history.map((it) => it.message).join('\n'),
      contains('Browser fallback selected: https://$appHost -> https://$alternativeAppHost'),
    );
  });

  test('the warm-up detects a blocked web host while the API is healthy', () async {
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      // An HTML block page: a JSON 403 would be the backend talking.
      return options.uri.host == appHost
          ? htmlResponse('<html>blocked</html>')
          : jsonResponse('{"status":"OK"}');
    });
    final service = testDiscovery(adapter);

    await service.warmBrowserHosts();

    // Nothing else would ever fetch a config on a device with a healthy API.
    expect(adapter.calls.map((it) => it.uri.path), contains('/config.json'));
    expect(service.degraded, isTrue);
    expect((await service.resolveBrowserUrl(Uri.https(appHost))).host, alternativeAppHost);
  });

  test('health checks carry the app user agent, the list download does not', () async {
    const agent = 'Mysterium VPN ios 2.4.17 (231)';
    final source = discoverySource(down: {appHost});
    final service = testDiscovery(source, userAgent: () => agent);

    await service.warmBrowserHosts();
    // Opening a page is what checks the fallback.
    await service.resolveBrowserUrl(Uri.https(appHost));

    final checks = source.calls.where((it) => it.uri.path == '/api/v1/healthcheck');
    expect(checks.map((it) => it.uri.host), containsAll([appHost, alternativeAppHost]));
    expect(checks.map((it) => it.headers['User-Agent']), everyElement(agent));
    final downloads = source.calls.where((it) => it.uri.path.endsWith('config.json'));
    expect(downloads, isNotEmpty);
    expect(downloads.map((it) => it.headers['User-Agent']), everyElement(isNull));
  });

  test('a warm-up success clears a stale fallback preference', () async {
    final adapter = DiscoveryTestAdapter(
      (options, _) async => options.uri.path.endsWith('config.json')
          ? jsonResponse(await discoveryJson())
          : jsonResponse('{"status":"OK"}'),
    );
    final service = testDiscovery(adapter);
    final original = Uri.https(appHost);
    await service.candidatesAfterFailure(original);
    await service.record(original, original.replace(host: alternativeAppHost), success: true);
    expect(service.degraded, isTrue);

    await service.warmBrowserHosts();

    // Without this the browser path stays on fallback domains for good.
    expect(service.degraded, isFalse);
  });

  test('an offline warm-up records nothing and does not probe', () async {
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, online: () async => false);

    await service.warmBrowserHosts();

    expect(adapter.calls, isEmpty);
    expect(service.degraded, isFalse);
  });

  test('a failed refresh backs off in seconds, not for the full hour', () async {
    var now = DateTime.utc(2026, 11, 16);
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse('{}', 503));
    final service = testDiscovery(adapter, now: () => now);
    final original = Uri.https(apiHost);

    await service.candidatesAfterFailure(original);
    expect(adapter.calls.length, 2);

    now = now.add(const Duration(seconds: 31));
    await service.candidatesAfterFailure(original);

    // A blocked network is also where GitHub is likely blocked, so waiting an
    // hour to try again strands exactly the users this exists for.
    expect(adapter.calls.length, 4);
  });

  test('the kill switch stops every entry point, not just requests', () async {
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, tuning: () => const DiscoveryTuning(enabled: false));
    final original = Uri.https(appHost, '/login');

    expect(await service.cachedCandidates(original), [original]);
    expect(await service.candidatesAfterFailure(original), [original]);
    await service.record(original, original.replace(host: alternativeAppHost), success: true);
    await service.warmBrowserHosts();
    await service.recordBrowserFailure(original, original);

    expect(service.degraded, isFalse);
    expect(await service.resolveBrowserUrl(original), original);
    expect(adapter.calls, isEmpty);
  });

  test('tuning drives the cooldown that ranks a failed host last', () async {
    var now = DateTime.utc(2026, 11, 16);
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(
      adapter,
      now: () => now,
      tuning: () => const DiscoveryTuning(cooldown: Duration(minutes: 5)),
    );
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);
    await service.record(original, original, success: false);

    expect((await service.cachedCandidates(original)).first.host, alternativeApiHost);

    now = now.add(const Duration(minutes: 6));

    expect((await service.cachedCandidates(original)).first.host, apiHost);
  });

  test('a blocked origin is reported once, not once per request', () async {
    final events = <(AnalyticsEvent, Map<String, dynamic>)>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(
      adapter,
      report: (event, parameters) {
        events.add((event, parameters));
      },
    );
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);

    await service.record(original, original, success: false, reason: 'http_403');
    await service.record(original, original, success: false, reason: 'http_403');

    expect(events.map((it) => it.$1), [AnalyticsEvent.domainBlockDetected]);
    expect(events.single.$2, {'kind': 'api', 'host': apiHost, 'reason': 'http_403'});
  });

  test('failing over and recovering bracket an episode', () async {
    var now = DateTime.utc(2026, 11, 16);
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, now: () => now, report: (event, _) => events.add(event));
    final original = Uri.https(apiHost);
    final fallback = original.replace(host: alternativeApiHost);
    await service.candidatesAfterFailure(original);

    await service.record(original, original, success: false, reason: 'connection_error');
    await service.record(original, fallback, success: true);
    now = now.add(const Duration(minutes: 31));
    await service.record(original, original, success: true);

    expect(events, [
      AnalyticsEvent.domainBlockDetected,
      AnalyticsEvent.domainFailoverSucceeded,
      AnalyticsEvent.domainDiscoveryRecovered,
    ]);
  });

  test('a sweep that re-blocks in the same call reports neither', () async {
    var now = DateTime.utc(2026, 11, 16);
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, now: () => now, report: (event, _) => events.add(event));
    final original = Uri.https(appHost);
    await service.candidatesAfterFailure(original);
    await service.record(original, original, success: false, reason: 'http_403');
    events.clear();

    // The cooldown lapses and the host fails again in the same call, which is
    // one continuous block — not an episode ending and another beginning.
    now = now.add(const Duration(minutes: 31));
    await service.record(original, original, success: false, reason: 'http_403');

    expect(events, isEmpty);
  });

  test('a bootstrap failure is reported when no config can be had', () async {
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse('{}', 503));
    final service = testDiscovery(adapter, report: (event, _) => events.add(event));

    await service.candidatesAfterFailure(Uri.https(apiHost));

    expect(events, contains(AnalyticsEvent.domainDiscoveryUnavailable));
  });

  group('the bundled list', () {
    // A network that blocks us and both places the list is published.
    DiscoveryTestAdapter unreachable() => DiscoveryTestAdapter(
      (request, _) async =>
          throw DioException.connectionError(requestOptions: request, reason: 'refused'),
    );
    final original = Uri.https(apiHost);
    Future<List<String>> hosts(DomainDiscovery service) async => [
      for (final uri in await service.candidatesAfterFailure(original)) uri.host,
    ];

    test('serves a device that never reached the published one', () async {
      final events = <AnalyticsEvent>[];
      final service = testDiscovery(
        unreachable(),
        bundled: discoveryJson,
        report: (event, _) => events.add(event),
      );

      expect(await hosts(service), [apiHost, alternativeApiHost]);
      expect(events, isEmpty);
    });

    test('is not read until something fails', () async {
      var reads = 0;
      final service = testDiscovery(
        unreachable(),
        bundled: () {
          reads++;
          return discoveryJson();
        },
      );

      await service.cachedCandidates(original);
      await service.record(original, original, success: true);
      expect(reads, 0);

      await hosts(service);
      await hosts(service);
      expect(reads, 1);
    });

    test('gives way to a newer published one', () async {
      final service = testDiscovery(
        DiscoveryTestAdapter(
          (_, _) async => jsonResponse(
            await discoveryJson(
              version: 3,
              mappings: {
                apiHost: ['published.example'],
              },
            ),
          ),
        ),
        bundled: () => discoveryJson(version: 2),
      );

      expect(await hosts(service), [apiHost, 'published.example']);
    });

    for (final (cached, expected) in [(1, alternativeApiHost), (2, 'cached.example')]) {
      test('v2 against a cached v$cached: the newer wins, a tie keeps the cache', () async {
        final config = await discoveryJson(
          version: cached,
          mappings: {
            apiHost: ['cached.example'],
          },
        );
        final service = testDiscovery(
          unreachable(),
          storage: {
            DomainDiscovery.cacheKey: jsonEncode({'config': jsonDecode(config)}),
          },
          bundled: () => discoveryJson(version: 2),
        );

        expect(await hosts(service), [apiHost, expected]);
      });
    }

    test('still works after it expires', () async {
      final service = testDiscovery(
        unreachable(),
        bundled: () => discoveryJson(expiresAt: '2026-02-01T00:00:00Z'),
      );

      expect(await hosts(service), [apiHost, alternativeApiHost]);
    });

    test('is ignored when unreadable or not signed by us', () async {
      final forged = (await discoveryJson()).replaceFirst(alternativeApiHost, 'attacker.example');
      for (final bundled in <Future<String> Function()>[
        () async => forged,
        () async => throw FlutterError('Unable to load asset'),
      ]) {
        expect(await hosts(testDiscovery(unreachable(), bundled: bundled)), [apiHost]);
      }
    });
  });

  test('a browser probe timeout is a weak link, not a block', () async {
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: options,
      );
    });
    final service = testDiscovery(adapter);

    await service.warmBrowserHosts();

    // Latching here would put every later link tap on the probe path for the
    // whole cooldown, on nothing more than one slow request.
    expect(service.degraded, isFalse);
    expect(await service.resolveBrowserUrl(Uri.https(appHost)), Uri.https(appHost));
  });

  test('the check interval survives a restart, so relaunching does not re-probe', () async {
    var now = DateTime.utc(2026, 11, 16);
    final storage = <String, String>{};
    final adapter = DiscoveryTestAdapter(
      (options, _) async => options.uri.path.endsWith('config.json')
          ? jsonResponse(await discoveryJson())
          : jsonResponse('{"status":"OK"}'),
    );
    final first = testDiscovery(adapter, storage: storage, now: () => now);
    await first.warmBrowserHosts();
    final probes = adapter.calls.length;
    expect(probes, 1);

    now = now.add(const Duration(minutes: 5));
    final restarted = testDiscovery(adapter, storage: storage, now: () => now);
    await restarted.warmBrowserHosts();

    // Ten launches in half an hour must cost one check, not ten.
    expect(adapter.calls.length, probes);

    now = now.add(const Duration(minutes: 31));
    final later = testDiscovery(adapter, storage: storage, now: () => now);
    await later.warmBrowserHosts();

    expect(adapter.calls.length, probes + 1);
  });

  test('the kill switch is honoured on the very next read', () async {
    var enabled = true;
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, tuning: () => DiscoveryTuning(enabled: enabled));
    final original = Uri.https(apiHost);
    expect((await service.candidatesAfterFailure(original)).length, 2);

    enabled = false;

    expect(await service.cachedCandidates(original), [original]);
  });

  test('giving up never sends a link to a host the signed config does not list', () async {
    final adapter = DiscoveryTestAdapter(
      (options, _) async => options.uri.path.endsWith('config.json')
          ? jsonResponse(await discoveryJson())
          : htmlResponse('<html>down</html>', 503),
    );
    final service = testDiscovery(adapter);
    final original = Uri.https(appHost, '/account', {'access_token': 'secret'});
    await service.candidatesAfterFailure(original);
    await service.record(original, original.replace(host: 'dropped.example'), success: true);

    final resolved = await service.resolveBrowserUrl(original);

    expect(resolved.host, appHost);
  });

  test('an older signed config does not replace a newer one', () async {
    var now = DateTime.utc(2026, 11, 16);
    var served = await discoveryJson(version: 2);
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(served));
    final service = testDiscovery(adapter, now: () => now);
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);

    served = await discoveryJson(
      mappings: {
        apiHost: ['rolled-back.example'],
      },
    );
    now = now.add(const Duration(hours: 2));

    expect((await service.candidatesAfterFailure(original)).last.host, alternativeApiHost);
  });

  test('a silent web host counts as blocked once a fallback answers', () async {
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      if (options.uri.host == appHost) {
        throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 1),
          requestOptions: options,
        );
      }
      return jsonResponse('{"status":"OK"}');
    });
    final service = testDiscovery(adapter);

    await service.warmBrowserHosts();

    expect(service.degraded, isTrue);
    expect((await service.resolveBrowserUrl(Uri.https(appHost))).host, alternativeAppHost);
  });

  test('a web host that only missed the first check is not blocked', () async {
    final events = <AnalyticsEvent>[];
    var checks = 0;
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      if (options.uri.host == appHost && ++checks == 1) {
        throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 1),
          requestOptions: options,
        );
      }
      return jsonResponse('{"status":"OK"}');
    });
    final service = testDiscovery(adapter, report: (event, _) => events.add(event));

    await service.warmBrowserHosts();

    expect(checks, 2);
    expect(service.degraded, isFalse);
    expect(events, isEmpty);
  });

  test('a link tap re-checks the primary once the interval has passed', () async {
    var now = DateTime.utc(2026, 11, 16);
    var primaryUp = false;
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      return options.uri.host == appHost && !primaryUp
          ? htmlResponse('<html>blocked</html>')
          : jsonResponse('{"status":"OK"}');
    });
    final service = testDiscovery(adapter, now: () => now);
    final original = Uri.https(appHost);
    await service.warmBrowserHosts();
    expect((await service.resolveBrowserUrl(original)).host, alternativeAppHost);

    primaryUp = true;
    expect((await service.resolveBrowserUrl(original)).host, alternativeAppHost);

    now = now.add(const Duration(minutes: 31));

    expect(await service.resolveBrowserUrl(original), original);
    expect(service.degraded, isFalse);
  });

  test('a resolution never outlasts its cap', () async {
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return htmlResponse('<html>blocked</html>');
    });
    final service = testDiscovery(adapter, resolveTimeout: const Duration(milliseconds: 100));
    final apiOrigin = Uri.https(apiHost);
    await service.candidatesAfterFailure(apiOrigin);
    await service.record(apiOrigin, apiOrigin.replace(host: alternativeApiHost), success: true);
    final original = Uri.https(appHost);

    final clock = Stopwatch()..start();
    final resolved = await service.resolveBrowserUrl(original);

    expect(clock.elapsed, lessThan(const Duration(milliseconds: 300)));
    expect(resolved, original);
  });

  test('cooldowns are persisted as UTC instants', () async {
    final storage = <String, String>{};
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, storage: storage, now: () => DateTime(2026, 11, 16, 12));
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);
    await service.record(original, original, success: false);

    final state = jsonDecode(storage[DomainDiscovery.cacheKey]!) as Map<String, dynamic>;
    final records = state['records'] as Map<String, dynamic>;
    final failed = (records[original.origin] as Map<String, dynamic>)['failed'];

    expect(((failed as Map<String, dynamic>)[apiHost] as String).endsWith('Z'), isTrue);
    expect((state['fetched_at'] as String).endsWith('Z'), isTrue);
  });

  test('a web host failing with its own 5xx still fails over, without a block event', () async {
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      return options.uri.host == appHost
          ? htmlResponse('<html>525 SSL handshake failed</html>', 525)
          : jsonResponse('{"status":"OK"}');
    });
    final service = testDiscovery(adapter, report: (event, _) => events.add(event));

    await service.warmBrowserHosts();

    expect(service.degraded, isTrue);
    expect((await service.resolveBrowserUrl(Uri.https(appHost))).host, alternativeAppHost);
    expect(events, isNot(contains(AnalyticsEvent.domainBlockDetected)));
  });

  test('a due re-check probes the primary first even while it cools down', () async {
    var now = DateTime.utc(2026, 11, 16);
    var primaryUp = false;
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(await discoveryJson());
      }
      return options.uri.host == appHost && !primaryUp
          ? htmlResponse('<html>blocked</html>')
          : jsonResponse('{"status":"OK"}');
    });
    final service = testDiscovery(
      adapter,
      now: () => now,
      tuning: () => const DiscoveryTuning(cooldown: Duration(minutes: 60)),
    );
    final original = Uri.https(appHost);
    await service.warmBrowserHosts();

    primaryUp = true;
    now = now.add(const Duration(minutes: 31));

    expect(await service.resolveBrowserUrl(original), original);
  });

  test('a probe never returns a host the config dropped while it was in flight', () async {
    var now = DateTime.utc(2026, 11, 16);
    var served = await discoveryJson();
    late DomainDiscovery service;
    final adapter = DiscoveryTestAdapter((options, _) async {
      if (options.uri.path.endsWith('config.json')) {
        return jsonResponse(served);
      }
      if (options.uri.host == alternativeAppHost) {
        served = await discoveryJson(
          version: 2,
          mappings: {
            apiHost: [alternativeApiHost],
            appHost: ['other-app.example'],
          },
        );
        now = now.add(const Duration(hours: 2));
        await service.candidatesAfterFailure(Uri.https(appHost));
        return jsonResponse('{"status":"OK"}');
      }
      return htmlResponse('<html>blocked</html>');
    });
    service = testDiscovery(
      adapter,
      now: () => now,
      tuning: () => const DiscoveryTuning(checkInterval: Duration.zero),
    );
    final apiOrigin = Uri.https(apiHost);
    await service.candidatesAfterFailure(apiOrigin);
    await service.record(apiOrigin, apiOrigin.replace(host: alternativeApiHost), success: true);

    final resolved = await service.resolveBrowserUrl(Uri.https(appHost, '/account'));

    expect(resolved.host, isNot(alternativeAppHost));
  });

  test('concurrent exhaustion reports collapse to one event', () async {
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, report: (event, _) => events.add(event));
    final original = Uri.https(apiHost);

    await Future.wait([service.reportExhausted(original, 2), service.reportExhausted(original, 2)]);

    expect(events, [AnalyticsEvent.domainFailoverExhausted]);
  });

  test('the primary answering again ends the episode and leaves nothing behind', () async {
    final storage = <String, String>{};
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, storage: storage);
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);
    // A dead link: every domain fails, then the network comes back.
    await service.record(original, original, success: false);
    await service.record(original, original.replace(host: alternativeApiHost), success: false);
    expect(service.degraded, isTrue);

    await service.record(original, original, success: true);

    // A fallback still cooling down must not keep link taps on the probe path.
    expect(service.degraded, isFalse);
    final state = jsonDecode(storage[DomainDiscovery.cacheKey]!) as Map<String, dynamic>;
    expect(state['records'], isEmpty);
  });

  test('a failed refresh is not persisted as a fetch', () async {
    final storage = <String, String>{};
    var now = DateTime.utc(2026, 11, 16);
    var down = false;
    final adapter = DiscoveryTestAdapter(
      (_, _) async => down ? jsonResponse('{}', 503) : jsonResponse(await discoveryJson()),
    );
    final service = testDiscovery(adapter, storage: storage, now: () => now);
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);
    down = true;
    now = now.add(const Duration(hours: 2));
    await service.candidatesAfterFailure(original);
    // Any later save writes the whole state out again.
    await service.record(original, original, success: false);
    final calls = adapter.calls.length;

    now = now.add(const Duration(minutes: 1));
    final restarted = testDiscovery(adapter, storage: storage, now: () => now);
    await restarted.candidatesAfterFailure(original);

    // The last real fetch is two hours old, so a restart must try again.
    expect(adapter.calls.length, greaterThan(calls));
  });

  test('recovering through the primary re-arms the exhaustion report', () async {
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, report: (event, _) => events.add(event));
    final original = Uri.https(apiHost);
    await service.reportExhausted(original, 2);

    // No record exists, so this takes the path that remembers nothing.
    await service.record(original, original, success: true);
    await service.reportExhausted(original, 2);

    expect(events.length, 2);
  });

  test('a cached config is not verified until something fails', () async {
    final storage = <String, String>{};
    final adapter = DiscoveryTestAdapter(
      (options, _) async => options.uri.path.endsWith('config.json')
          ? jsonResponse(await discoveryJson())
          : jsonResponse('{"status":"OK"}'),
    );
    final original = Uri.https(apiHost);
    await testDiscovery(adapter, storage: storage).candidatesAfterFailure(original);
    final logger = Talker(settings: TalkerSettings(useConsoleLogs: false));
    final restarted = testDiscovery(adapter, storage: storage, logger: logger);
    String logs() => logger.history.map((it) => it.message).join('\n');

    // Everything an unblocked launch does.
    await restarted.cachedCandidates(original);
    await restarted.record(original, original, success: true);
    await restarted.resolveBrowserUrl(Uri.https(appHost));
    await restarted.warmBrowserHosts();

    expect(logs(), isNot(contains('Loaded verified configuration from cache')));

    await restarted.candidatesAfterFailure(original);

    expect(logs(), contains('Loaded verified configuration from cache'));
  });

  test('a host that is not ours is never recorded, even before a config is known', () async {
    final events = <AnalyticsEvent>[];
    final adapter = DiscoveryTestAdapter((_, _) async => jsonResponse(await discoveryJson()));
    final service = testDiscovery(adapter, report: (event, _) => events.add(event));
    final other = Uri.https('ipinfo.io', '/json');

    await service.record(other, other, success: false, reason: 'connection_error');

    expect(await service.candidatesAfterFailure(other), [other]);
    expect(service.degraded, isFalse);
    expect(events, isEmpty);
    expect(adapter.calls, isEmpty);
  });

  test('a fallback failing opens no episode by itself', () async {
    final events = <AnalyticsEvent>[];
    final service = testDiscovery(discoverySource(), report: (event, _) => events.add(event));
    final original = Uri.https(apiHost);
    await service.candidatesAfterFailure(original);

    await service.record(original, original.replace(host: alternativeApiHost), success: false);

    expect(service.degraded, isFalse);
    expect(events, isEmpty);
  });

  test('a failed page load only counts once the host fails a health check too', () async {
    final down = <String>{};
    final service = testDiscovery(discoverySource(down: down));
    final original = Uri.https(appHost, '/account');

    await service.recordBrowserFailure(original, original);
    expect(service.degraded, isFalse);

    down.add(appHost);
    await service.recordBrowserFailure(original, original);

    expect(service.degraded, isTrue);
    expect((await service.resolveBrowserUrl(original)).host, alternativeAppHost);
  });

  test('a lapsed cooldown re-tests the primary with a health check, not a request', () async {
    var now = DateTime.utc(2026, 11, 16);
    final down = {apiHost};
    final source = discoverySource(down: down);
    final service = testDiscovery(source, now: () => now);
    final original = Uri.https(apiHost, '/api/v1/test');
    final fallback = original.replace(host: alternativeApiHost);
    int checks() => source.calls.where((it) => it.uri.path == '/api/v1/healthcheck').length;
    await service.candidatesAfterFailure(original);
    await service.record(original, original, success: false);
    await service.record(original, fallback, success: true);

    now = now.add(const Duration(minutes: 31));
    // Still blocked: the fallback keeps serving, and one check covers the whole cooldown.
    expect((await service.cachedCandidates(original)).first, fallback);
    expect((await service.cachedCandidates(original)).first, fallback);
    await pumpEventQueue();
    expect(checks(), 1);
    expect(service.degraded, isTrue);

    down.clear();
    now = now.add(const Duration(minutes: 31));
    expect((await service.cachedCandidates(original)).first, fallback);
    await pumpEventQueue();

    // The check passed, so the episode ends without a request having been risked on it.
    expect(await service.cachedCandidates(original), [original]);
    expect(service.degraded, isFalse);
  });
}
