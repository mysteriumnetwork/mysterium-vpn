import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/discovery/block_signal.dart';
import 'package:mysterium_vpn/services/discovery/discovery_config.dart';
import 'package:mysterium_vpn/services/discovery/discovery_verifier.dart';
import 'package:talker/talker.dart';

/// Reports a discovery state change; synchronous so `record` never waits on it.
typedef DiscoveryReporter = void Function(AnalyticsEvent event, Map<String, dynamic> parameters);

enum _Probe { healthy, blocked, silent, unhealthy }

class DomainDiscovery {
  DomainDiscovery({
    required String? Function(String) read,
    required Future<bool> Function(String, String) write,
    Future<String> Function()? bundled,
    Dio? client,
    Talker? logger,
    Future<bool> Function()? online,
    DiscoveryTuning Function()? tuning,
    DiscoveryReporter? report,
    DiscoveryVerifier verifier = const DiscoveryVerifier(),
    DateTime Function()? now,
    Duration? resolveTimeout,
    String Function()? userAgent,
    this.apiHosts = const {},
    this.browserHosts = const {},
  }) : _read = read,
       _write = write,
       _bundled = bundled,
       _client = client ?? Dio(),
       _logger = logger,
       _online = online ?? (() async => true),
       _tuning = tuning,
       _report = report,
       _verifier = verifier,
       _now = now ?? DateTime.now,
       _userAgent = userAgent,
       resolveTimeout = resolveTimeout ?? const Duration(seconds: 6);

  static final cacheKey = StorageKeys.domainDiscovery.name;
  // For what a user waits on, and for asking again; background checks use the tuned limit.
  static const _timeout = Duration(seconds: 3);
  static const _sources = [
    'https://static-resources-hub.github.io/config.json',
    'https://raw.githubusercontent.com/static-resources-hub/static-resources-hub.github.io/main/config.json',
  ];

  /// API hosts that may fail over. With [browserHosts], the only hosts touched.
  final Set<String> apiHosts;

  /// Hosts opened in a browser or web view.
  final Set<String> browserHosts;

  /// Longest a link tap may wait on discovery.
  final Duration resolveTimeout;

  final String? Function(String) _read;
  final Future<bool> Function(String, String) _write;
  final Future<String> Function()? _bundled;
  final Dio _client;
  final Talker? _logger;
  final Future<bool> Function() _online;
  final DiscoveryTuning Function()? _tuning;
  final DiscoveryReporter? _report;
  final DiscoveryVerifier _verifier;
  final DateTime Function() _now;
  final String Function()? _userAgent;
  final _records = <String, _DomainRecord>{};
  final _warmed = <String, DateTime>{};
  final _exhausted = <String>{};
  final _confirming = <String, Future<void>>{};
  DiscoveryConfig? _config;
  Object? _cachedConfig;
  DateTime? _fetchedAt;
  DateTime? _lastAttempt;
  int _refreshFailures = 0;
  Future<void>? _refreshing;
  Future<void>? _verifying;
  Future<void> _writing = Future.value();
  bool _loaded = false;
  bool _closed = false;

  // Read live: a kill switch must not lag.
  DiscoveryTuning get _settings => _tuning?.call() ?? const DiscoveryTuning();

  bool get enabled => _settings.enabled;

  Future<bool> _isOnline() async {
    try {
      return await _online();
    } on Exception {
      return true;
    }
  }

  bool supports(Uri uri) =>
      uri.scheme == 'https' &&
      uri.port == 443 &&
      (apiHosts.contains(uri.host) || browserHosts.contains(uri.host));

  bool _browser(Uri uri) => browserHosts.contains(uri.host) && supports(uri);

  String _kind(Uri original) => browserHosts.contains(original.host) ? 'web' : 'api';

  /// The hosts to try, best first, from what is already known.
  Future<List<Uri>> cachedCandidates(Uri original) async {
    if (!enabled || !supports(original)) {
      return [original];
    }
    _load();
    final record = _records[original.origin];
    // Every request of an unblocked user: nothing to rank, nothing to verify.
    if (record == null) {
      return [original];
    }
    _recheck(original, record);
    return _ranked(original);
  }

  // A lapsed cooldown re-tests the primary with a health check, never a live request.
  void _recheck(Uri original, _DomainRecord record) {
    final preferred = record.preferred;
    final now = _now();
    bool cooling(String host) => record.failed[host]?.isAfter(now) ?? false;
    if (preferred == null || cooling(preferred) || cooling(original.host)) {
      return;
    }
    // Renewed up front, so the check runs once per cooldown however it ends.
    record.failed[original.host] = now.add(_settings.cooldown);
    unawaited(_check(original, answered: original.replace(host: preferred)));
  }

  Future<List<Uri>> candidatesAfterFailure(Uri original) async {
    if (!enabled || !supports(original)) {
      return [original];
    }
    _load();
    await _loadConfig();
    if (!_closed) {
      await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    }
    return _ranked(original);
  }

  Future<List<Uri>> _ranked(Uri original) async {
    await _loadConfig();
    final alternatives = _config?.mappings[original.host];
    if (alternatives == null) {
      return [original];
    }
    final record = _records[original.origin];
    final now = _now();
    int rank(String host) {
      if (record?.failed[host]?.isAfter(now) ?? false) {
        return 3;
      }
      if (host == original.host) {
        return 0;
      }
      return host == record?.preferred ? 1 : 2;
    }

    final hosts = {original.host, ...alternatives}.toList();
    mergeSort(hosts, compare: (a, b) => rank(a).compareTo(rank(b)));
    return [for (final host in hosts) original.replace(host: host)];
  }

  /// Whether any origin is known to be blocked; a blocked API implicates the web host too.
  bool get degraded => enabled && _records.values.any(_evidence);

  Future<void> record(
    Uri original,
    Uri candidate, {
    required bool success,
    String reason = 'unknown',
  }) async {
    if (!enabled || !supports(original)) {
      return;
    }
    _load();
    final origin = original.origin;
    if (success) {
      _exhausted.remove(origin);
    }
    // The path every request of an unblocked user takes: nothing to remember.
    if (success && candidate.host == original.host && !_records.containsKey(origin)) {
      return;
    }
    // A fallback failing opens no episode: only the primary's trouble does.
    if (!success && candidate.host != original.host && !_records.containsKey(origin)) {
      return;
    }
    // Without a network a failure says nothing about blocking.
    if (!success && !await _isOnline()) {
      return;
    }
    await _loadConfig();
    final config = _config;
    // Only a loaded config can prove a host has no alternatives.
    if (config != null && !config.mappings.containsKey(original.host)) {
      if (_records.remove(origin) != null) {
        await _save();
      }
      return;
    }
    final now = _now();
    final record = _records.putIfAbsent(origin, _DomainRecord.new);
    // Presence, not expiry: a cooldown that lapsed unanswered is the same episode.
    final wasFailing = record.failed.isNotEmpty;
    final hadPreferred = record.preferred != null;
    final cooling = record.failed.length;
    record.failed.removeWhere((_, until) => !until.isAfter(now));
    var changed = record.failed.length != cooling;
    if (success) {
      // Only ever a fallback: the original sorts first anyway.
      final preferred = candidate.host == original.host ? null : candidate.host;
      changed |= record.preferred != preferred;
      record.preferred = preferred;
      if (preferred == null) {
        // The primary answering ends the episode, fallback cooldowns included.
        changed |= record.failed.isNotEmpty;
        record.failed.clear();
      } else {
        changed |= record.failed.remove(candidate.host) != null;
      }
    } else if (!record.failed.containsKey(candidate.host)) {
      // An existing cooldown does not slide.
      record.failed[candidate.host] = now.add(_settings.cooldown);
      changed = true;
    }
    _reportTransition(
      original,
      record,
      wasFailing: wasFailing,
      hadPreferred: hadPreferred,
      reason: reason,
    );
    // Back on the path that remembers nothing.
    if (record.isEmpty) {
      _records.remove(origin);
    }
    if (changed) {
      await _save();
    }
  }

  bool _failing(_DomainRecord record) => record.failed.values.any((until) => until.isAfter(_now()));

  bool _evidence(_DomainRecord record) => record.preferred != null || _failing(record);

  void _reportTransition(
    Uri original,
    _DomainRecord record, {
    required bool wasFailing,
    required bool hadPreferred,
    required String reason,
  }) {
    final report = _report;
    if (report == null) {
      return;
    }
    final kind = _kind(original);
    final host = original.host;
    if (!wasFailing && _failing(record)) {
      report(AnalyticsEvent.domainBlockDetected, {'kind': kind, 'host': host, 'reason': reason});
    }
    if (!hadPreferred && record.preferred != null) {
      report(AnalyticsEvent.domainFailoverSucceeded, {
        'kind': kind,
        'host': host,
        'fallback': record.preferred,
      });
    }
    if ((wasFailing || hadPreferred) && !_evidence(record)) {
      report(AnalyticsEvent.domainDiscoveryRecovered, {'kind': kind, 'host': host});
    }
  }

  /// Every candidate was tried and none answered. Reported once per episode.
  Future<void> reportExhausted(Uri original, int candidates) async {
    // add() after the await, so concurrent callers cannot both get through.
    if (candidates < 2 || !await _isOnline() || !_exhausted.add(original.origin)) {
      return;
    }
    _report?.call(AnalyticsEvent.domainFailoverExhausted, {
      'kind': _kind(original),
      'host': original.host,
      'candidates': candidates,
    });
  }

  // A failed refresh retries in seconds: networks that block us block GitHub too.
  Duration get _refreshDelay {
    const backoff = [
      Duration(seconds: 30),
      Duration(minutes: 2),
      Duration(minutes: 8),
      Duration(minutes: 30),
    ];
    if (_refreshFailures == 0 || _refreshFailures > backoff.length) {
      return _settings.refreshInterval;
    }
    return backoff[_refreshFailures - 1];
  }

  Future<void> _refresh() async {
    final last = _lastAttempt;
    if (last != null && _now().difference(last) < _refreshDelay) {
      return;
    }
    if (!await _isOnline()) {
      return;
    }
    final started = _lastAttempt = _now();
    for (final source in _sources) {
      final origin = Uri.parse(source).origin;
      _logger?.info('[discovery] Fetching configuration from $origin');
      try {
        final fetched = await _within(_timeout, (token) => _fetchConfig(source, token));
        if (fetched.version < (_config?.version ?? 0)) {
          throw const FormatException('Discovery configuration is older than the cached one');
        }
        _config = fetched;
        _fetchedAt = started;
        _refreshFailures = 0;
        _logger?.info(
          '[discovery] Verified configuration from $origin: '
          '${fetched.mappings.length} domain mappings',
        );
        await _save();
        return;
      } on Exception catch (error) {
        // The previous configuration stays in use.
        _logger?.warning(
          '[discovery] Configuration fetch or verification failed for '
          '$origin (${error.runtimeType})',
        );
      }
      if (_closed) {
        return;
      }
    }
    _refreshFailures++;
    if (_config == null) {
      _report?.call(AnalyticsEvent.domainDiscoveryUnavailable, {'reason': 'sources_unreachable'});
    }
    _logger?.warning(
      '[discovery] Refresh failed; '
      '${_config == null ? 'no verified fallback configuration available' : 'keeping last verified configuration'}',
    );
  }

  Future<DiscoveryConfig> _fetchConfig(String source, CancelToken token) async {
    final response = await _client.get<ResponseBody>(
      source,
      options: Options(
        responseType: ResponseType.stream,
        followRedirects: false,
        validateStatus: (_) => true,
      ),
      cancelToken: token,
    );
    final body = response.data;
    if (response.statusCode != 200 || body == null) {
      await body?.stream.listen(null).cancel();
      throw const FormatException('Discovery requires HTTP 200');
    }
    final bytes = <int>[];
    await for (final chunk in body.stream) {
      if (bytes.length + chunk.length > 1 << 20) {
        token.cancel('Oversized discovery config');
        throw const FormatException('Discovery exceeds 1 MiB');
      }
      bytes.addAll(chunk);
    }
    return DiscoveryConfig.parse(utf8.decode(bytes), verifier: _verifier, now: _now());
  }

  Future<T> _within<T>(Duration limit, Future<T> Function(CancelToken) run) {
    final token = CancelToken();
    return run(token).timeout(
      limit,
      onTimeout: () {
        token.cancel('Discovery timeout');
        throw TimeoutException('Discovery timeout');
      },
    );
  }

  // Cheap and synchronous: the cached config is only verified once it is needed.
  void _load() {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final raw = _read(cacheKey);
      if (raw == null || raw.length > 2 << 20) {
        return;
      }
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) {
        return;
      }
      _cachedConfig = json['config'];
      final fetched = json['fetched_at'];
      _fetchedAt = fetched is String ? DateTime.tryParse(fetched) : null;
      _warmed.addAll(_instants(json['warmed']));
      final records = json['records'];
      if (records is Map<String, dynamic>) {
        for (final entry in records.entries) {
          final record = _DomainRecord.fromJson(entry.value);
          if (!record.isEmpty) {
            _records[entry.key] = record;
          }
        }
      }
    } on Exception catch (error) {
      // Storage failures must not prevent requests.
      _logger?.warning('[discovery] Ignoring unreadable cache (${error.runtimeType})');
    }
  }

  Future<void> _loadConfig() => _verifying ??= _verifyCached().then((_) => _verifyBundled());

  Future<void> _verifyCached() async {
    final cached = _cachedConfig;
    if (cached == null) {
      return;
    }
    try {
      final config = await DiscoveryConfig.parse(
        jsonEncode(cached),
        verifier: _verifier,
        allowExpired: true,
      );
      final expired = !config.expiresAt.isAfter(_now());
      _config = config;
      // An expired config is refetched on first use.
      if (!expired) {
        _lastAttempt = _fetchedAt;
      }
      _logger?.info(
        '[discovery] Loaded verified configuration from cache: '
        '${config.mappings.length} domain mappings'
        '${expired ? ' (expired; retained for offline recovery)' : ''}',
      );
    } on Exception catch (error) {
      _cachedConfig = null;
      _logger?.warning('[discovery] Ignoring invalid cached configuration (${error.runtimeType})');
    }
  }

  // The list shipped with the app, for a device that cannot reach the published one.
  Future<void> _verifyBundled() async {
    final read = _bundled;
    if (read == null) {
      return;
    }
    try {
      final config = await DiscoveryConfig.parse(
        await read(),
        verifier: _verifier,
        allowExpired: true,
      );
      if (config.version <= (_config?.version ?? 0)) {
        return;
      }
      _config = config;
      _logger?.info(
        '[discovery] Using the bundled configuration: ${config.mappings.length} domain mappings',
      );
    } catch (error) {
      // A missing asset throws an Error, and must not fail the request either.
      _logger?.warning('[discovery] Ignoring the bundled configuration (${error.runtimeType})');
    }
  }

  Future<void> _save() {
    final json = jsonEncode({
      'config': _config?.json ?? _cachedConfig,
      'fetched_at': _utc(_fetchedAt),
      'warmed': _warmed.map((host, at) => MapEntry(host, _utc(at))),
      'records': _records.map((origin, record) => MapEntry(origin, record.toJson())),
    });
    return _writing = _writing.then((_) async {
      try {
        await _write(cacheKey, json);
      } on Exception catch (error) {
        // In-memory state keeps working without persistence.
        _logger?.warning('[discovery] Could not persist cache (${error.runtimeType})');
      }
    });
  }

  bool _due(String host) {
    final last = _warmed[host];
    return last == null || _now().difference(last) >= _settings.checkInterval;
  }

  /// Health-checks the browser hosts: the only detector of a web-only block.
  Future<void> warmBrowserHosts() async {
    if (!enabled || _settings.checkInterval == Duration.zero) {
      return;
    }
    _load();
    final due = browserHosts.where(_due).toList();
    if (due.isEmpty || !await _isOnline()) {
      return;
    }
    for (final host in due) {
      _warmed[host] = _now();
      await _check(Uri.https(host));
    }
    await _save();
  }

  /// [original] failed a request the way a flaky link also does, then [fallback] answered.
  Future<void> confirmBlock(Uri original, Uri fallback, {required String reason}) async {
    if (!enabled || !supports(original)) {
      return;
    }
    // Requests failing over together share one health check. The removed future is not
    // returned: it is this very one, which would then wait on itself.
    await (_confirming[original.origin] ??= _check(
      original,
      answered: fallback,
      reason: reason,
    ).whenComplete(() => unawaited(_confirming.remove(original.origin))));
  }

  // Health-checks [original] and records the verdict; [answered] is a fallback seen working.
  // [waiting]: a page failed to load, and its retry waits on the verdict.
  Future<void> _check(Uri original, {Uri? answered, String? reason, bool waiting = false}) async {
    if (_closed) {
      return;
    }
    final limit = waiting ? _timeout : _settings.checkTimeout;
    var outcome = await _probe(original, limit);
    if (_closed) {
      return;
    }
    if (outcome.kind == _Probe.healthy) {
      await record(original, original, success: true);
      return;
    }
    _logger?.warning('[discovery] Health check failed: ${original.origin} (${outcome.reason})');
    var fallback = answered;
    if (outcome.kind == _Probe.blocked) {
      await candidatesAfterFailure(original);
    } else if (fallback == null) {
      // Only a fallback answering tells a block or an outage from a bad link.
      fallback = await _healthyFallback(original, limit);
      if (fallback == null) {
        return;
      }
      // Nothing else failed yet, and one slow answer is not a block: ask again. Briefly, as the
      // fallback has shown the link is awake, and links open the primary until the verdict.
      if (outcome.kind == _Probe.silent && !waiting) {
        outcome = await _probe(original);
        if (_closed) {
          return;
        }
        if (outcome.kind == _Probe.healthy) {
          await record(original, original, success: true);
          return;
        }
      }
    }
    // Our own edge failing is an outage: fail over, but record no block.
    if (outcome.kind != _Probe.unhealthy) {
      await record(original, original, success: false, reason: reason ?? outcome.reason);
    }
    if (fallback != null) {
      await record(original, fallback, success: true);
    }
  }

  Future<Uri?> _healthyFallback(Uri original, Duration limit) async {
    for (final candidate in await candidatesAfterFailure(original)) {
      if (candidate.host != original.host &&
          (await _probe(candidate, limit)).kind == _Probe.healthy) {
        return candidate;
      }
    }
    return null;
  }

  /// Reports that [target], loaded for [original], failed outside this service.
  Future<void> recordBrowserFailure(Uri original, Uri target) async {
    if (!enabled || !_browser(original)) {
      return;
    }
    // One failed page load proves little about the primary: a health check decides.
    if (target.host == original.host) {
      return _check(original, waiting: true);
    }
    await candidatesAfterFailure(original);
    await record(original, target, success: false, reason: 'webview_error');
  }

  /// The browser URL to open: [original] unless something is known to be blocked.
  Future<Uri> resolveBrowserUrl(Uri original) async {
    if (!_browser(original)) {
      return original;
    }
    _load();
    if (!degraded) {
      return original;
    }
    return _probeCandidates(original)
        .timeout(resolveTimeout, onTimeout: () => _lastResort(original));
  }

  Future<Uri> _probeCandidates(Uri original) async {
    final ranked = await _ranked(original);
    // Once per interval the primary goes first, or it would never win a link back.
    final recheck = _settings.checkInterval > Duration.zero && _due(original.host);
    if (recheck) {
      _warmed[original.host] = _now();
      unawaited(_save());
    }
    var candidates = _fallbacksFirst(ranked, original);
    if (recheck) {
      candidates.insert(0, candidates.removeLast());
    }
    final tried = <String>{};
    var refreshed = false;
    while (candidates.isNotEmpty) {
      final candidate = candidates.removeAt(0);
      if (!tried.add(candidate.host)) {
        continue;
      }
      final outcome = await _probe(candidate);
      // Re-checked after the await: a refresh may have dropped it meanwhile.
      if (outcome.kind == _Probe.healthy && _listed(original, candidate.host)) {
        await record(original, candidate, success: true);
        if (candidate.host != original.host) {
          _logger?.info(
            '[discovery] Browser fallback selected: ${original.origin} -> ${candidate.origin}',
          );
        }
        return candidate;
      }
      if (outcome.kind == _Probe.blocked) {
        await record(original, candidate, success: false, reason: outcome.reason);
      }
      _logger?.warning(
        '[discovery] Browser endpoint failed health check: ${candidate.origin} '
        '(${outcome.reason})',
      );
      if (!refreshed) {
        refreshed = true;
        candidates = _fallbacksFirst(await candidatesAfterFailure(original), original);
      }
    }
    await reportExhausted(original, tried.length);
    final chosen = _lastResort(original);
    _logger?.warning('[discovery] No healthy browser domain found; using ${chosen.origin}');
    return chosen;
  }

  // Never a host the signed config no longer lists: the URL may carry a token.
  Uri _lastResort(Uri original) {
    final preferred = _records[original.origin]?.preferred;
    return preferred != null && _listed(original, preferred)
        ? original.replace(host: preferred)
        : original;
  }

  bool _listed(Uri original, String host) =>
      host == original.host || (_config?.mappings[original.host]?.contains(host) ?? false);

  List<Uri> _fallbacksFirst(List<Uri> ranked, Uri original) => [
    ...ranked.where((uri) => uri.host != original.host),
    original,
  ];

  // Silent means no answer at all, which alone cannot tell a block from a bad link.
  Future<({_Probe kind, String reason})> _probe(Uri candidate, [Duration limit = _timeout]) async {
    try {
      final response = await _within(
        limit,
        (token) => _client.get<Object?>(
          Uri.https(candidate.host, '/api/v1/healthcheck').toString(),
          options: Options(
            // Identify as the app, like every other request to our hosts.
            headers: {'User-Agent': ?_userAgent?.call()},
            followRedirects: false,
            validateStatus: (_) => true,
          ),
          cancelToken: token,
        ),
      );
      final status = response.statusCode ?? 0;
      final data = response.data;
      if (status == 200 && data is Map<String, dynamic> && data['status'] == 'OK') {
        return (kind: _Probe.healthy, reason: responseLabel(status));
      }
      final blocked = blockedByResponse(status, response.headers, data);
      return (kind: blocked ? _Probe.blocked : _Probe.unhealthy, reason: responseLabel(status));
    } on DioException catch (error) {
      final blocked = blockedByTransport(error);
      return (kind: blocked ? _Probe.blocked : _Probe.silent, reason: transportLabel(error));
    } on Exception {
      return (kind: _Probe.silent, reason: 'timeout');
    }
  }

  void close() {
    _closed = true;
    _client.close(force: true);
  }
}

class _DomainRecord {
  _DomainRecord();

  _DomainRecord.fromJson(Object? json) {
    if (json is Map<String, dynamic>) {
      final host = json['preferred'];
      preferred = host is String ? host : null;
      failed.addAll(_instants(json['failed']));
    }
  }

  String? preferred;
  final failed = <String, DateTime>{};

  bool get isEmpty => preferred == null && failed.isEmpty;

  Map<String, dynamic> toJson() => {
    'preferred': preferred,
    'failed': failed.map((host, until) => MapEntry(host, _utc(until))),
  };
}

// UTC, so a persisted instant survives a time-zone change.
String? _utc(DateTime? at) => at?.toUtc().toIso8601String();

Map<String, DateTime> _instants(Object? json) {
  final instants = <String, DateTime>{};
  if (json is Map<String, dynamic>) {
    for (final entry in json.entries) {
      final value = entry.value;
      final at = value is String ? DateTime.tryParse(value) : null;
      if (at != null) {
        instants[entry.key] = at;
      }
    }
  }
  return instants;
}
