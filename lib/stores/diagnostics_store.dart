import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart' show DioException;
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:talker/talker.dart';

part 'diagnostics_store.g.dart';

/// Certificates and sign-in tokens stop working somewhere beyond this.
const _maxClockSkew = Duration(minutes: 5);

typedef _Attempt<T> = ({T? value, Object? error});

/// What carries the checks. A dead one fails all of them, whatever they look at.
enum _Path {
  working,
  deadTunnel,
  offline,

  /// Nothing gets through the tunnel, for a reason that can't be told from here.
  unclear,
}

class DiagnosticsStore = _DiagnosticsStore with _$DiagnosticsStore;

/// Runs the checks of the diagnostics page and sums them up for support.
abstract class _DiagnosticsStore with Store {
  _DiagnosticsStore({
    required this._probe,
    required this._tunnelProbe,
    required this._mqtt,
    required this._vpnStore,
    required this._protocolStore,
    required this._dnsStore,
    required this._authSessionStore,
    required this._subscriptionStore,
    required this._pushNotificationsStore,
    required this._updateAvailableStore,
    required this._remoteConfigStore,
    required this._realIPInfoStore,
    required this._analyticsStore,
    required this._logger,
    required this._buildInfo,
    required this._device,
    required this._hasVpnPermission,
    Future<List<ConnectivityResult>> Function()? connectivity,
    DateTime Function()? clock,
  }) : _connectivity = connectivity ?? Connectivity().checkConnectivity,
       _clock = clock ?? DateTime.now;

  final DiagnosticsProbe _probe;
  final TunnelHealthProbe _tunnelProbe;
  final MQTTService _mqtt;
  final VpnStore _vpnStore;
  final VpnProtocolStore _protocolStore;
  final DNSStore _dnsStore;
  final AuthSessionStore _authSessionStore;
  final SubscriptionStore _subscriptionStore;
  final PushNotificationsStore _pushNotificationsStore;
  final UpdateAvailableStore _updateAvailableStore;
  final RemoteConfigStore _remoteConfigStore;
  final RealIPInfoStore _realIPInfoStore;
  final AnalyticsStore _analyticsStore;
  final Talker _logger;
  final BuildInfo _buildInfo;
  final String _device;
  final bool _hasVpnPermission;
  final Future<List<ConnectivityResult>> Function() _connectivity;
  final DateTime Function() _clock;

  final _pending = ObservableSet<DiagnosticCheck>();
  final _results = ObservableMap<DiagnosticCheck, DiagnosticResult>();

  /// Report lines about the last run, other than its results.
  Map<String, String> _context = {};

  @readonly
  bool _isRunning = false;

  /// The checks of this run, finished or not.
  @computed
  List<DiagnosticCheck> get checks => DiagnosticCheck.values
      .where((it) => _pending.contains(it) || _results.containsKey(it))
      .toList();

  /// Null while the check is running.
  DiagnosticResult? resultOf(DiagnosticCheck check) => _results[check];

  /// The worst result so far; one that is neither good nor bad does not count.
  @computed
  DiagnosticStatus get status => _results.values
      .map((it) => it.status)
      .where((it) => it != DiagnosticStatus.info)
      .fold(DiagnosticStatus.passed, (worst, it) => it.index > worst.index ? it : worst);

  @action
  Future<void> run() async {
    if (_isRunning) {
      return;
    }
    _isRunning = true;
    _results.clear();
    final vpnStatus = _vpnStore.vpnStatus;

    final internet = _attempt(_probe.internet);
    final udp = _attempt(_probe.udp);
    final api = _attempt(_probe.api);
    final tunnel = _vpnStore.isConnected ? _attempt(_sampleTunnel) : null;
    final networks = _attempt(_connectivity);
    final path = _findPath(internet, udp, api, tunnel);

    final checks = <DiagnosticCheck, Future<DiagnosticResult?>>{
      DiagnosticCheck.internet: _checkInternet(path, internet),
      DiagnosticCheck.dns: _checkDns(path),
      DiagnosticCheck.udp: _checkUdp(path, udp, isTunnelled: tunnel != null),
      DiagnosticCheck.api: _checkApi(path, api),
      if (_remoteConfigStore.mqttExperiment) DiagnosticCheck.liveUpdates: _checkLiveUpdates(path),
      DiagnosticCheck.tunnel: _checkTunnel(path, tunnel),
      DiagnosticCheck.otherVpn: _checkOtherVpn(networks),
      if (_hasVpnPermission) DiagnosticCheck.vpnPermission: _checkVpnPermission(),
      DiagnosticCheck.account: _checkAccount(),
      if (_authSessionStore.isAuthenticated) DiagnosticCheck.subscription: _checkSubscription(),
      DiagnosticCheck.appVersion: _checkAppVersion(),
      if (_pushNotificationsStore.supportsPushNotifications)
        DiagnosticCheck.notifications: _checkNotifications(),
      DiagnosticCheck.clock: _checkClock(api),
    };
    // Shown only once it finds something: iOS and macOS cannot tell, so "none" would be a guess.
    _pending.addAll(checks.keys.where((it) => it != DiagnosticCheck.otherVpn));

    await Future.wait([
      for (final MapEntry(key: check, value: result) in checks.entries) _record(check, result),
    ]);
    _context = _describeRun(await networks, await api, vpnStatus);
    _isRunning = false;
    _logCompleted();
  }

  Future<void> _record(DiagnosticCheck check, Future<DiagnosticResult?> pending) async {
    DiagnosticResult? result;
    try {
      result = await pending;
    } catch (e, stack) {
      _logger.warning('Diagnostics could not check ${check.name}', e, stack);
      result = _notChecked(e);
    }
    runInAction(() {
      _pending.remove(check);
      if (result != null) {
        _results[check] = result;
      }
    });
  }

  Future<TunnelHealthSample> _sampleTunnel() => _tunnelProbe.probe(
    exitIp: _vpnStore.vpnConnection?.connectionIP,
    controlIps: _remoteConfigStore.tunnelHealthConfig.controlIps,
  );

  /// With the VPN on every check runs through it, so only a request that goes around it can
  /// tell a dead tunnel from a dead network. VLESS lets none around.
  Future<_Path> _findPath(
    Future<_Attempt<Duration>> internet,
    Future<_Attempt<Duration>> udp,
    Future<_Attempt<ApiReply>> api,
    Future<_Attempt<TunnelHealthSample>>? tunnel,
  ) async {
    if ((await internet).value != null) {
      return _Path.working;
    }
    final sample = (await tunnel)?.value;
    if (sample?.tunnelled.elapsed != null) {
      return _Path.working;
    }
    final reply = await api;
    if (reply.value != null || _gotAnswer(reply.error) || (await udp).value != null) {
      return _Path.working;
    }
    if (tunnel == null) {
      return _Path.offline;
    }
    final isVless = _protocolStore.protocol == ProtocolType.vless;
    if (sample?.direct.elapsed != null) {
      return isVless ? _Path.working : _Path.deadTunnel;
    }
    if (sample == null || isVless) {
      return _Path.unclear;
    }
    return sample.controlReachable ? _Path.deadTunnel : _Path.offline;
  }

  Future<DiagnosticResult> _checkInternet(
    Future<_Path> path,
    Future<_Attempt<Duration>> internet,
  ) async {
    final attempt = await internet;
    return switch (await path) {
      _Path.working ||
      _Path.deadTunnel => _found(DiagnosticFinding.internetUp, latency: attempt.value),
      _Path.offline => _found(DiagnosticFinding.internetDown, error: attempt.error),
      _Path.unclear => _notChecked(attempt.error),
    };
  }

  Future<DiagnosticResult> _checkDns(Future<_Path> path) async {
    final attempt = await _attempt(_probe.dns);
    // Where nothing gets through, an answer can only come from a cache.
    if (attempt.value case final latency? when await path == _Path.working) {
      return _found(DiagnosticFinding.dnsUp, latency: latency);
    }
    return _failed(path, DiagnosticFinding.dnsDown, attempt.error);
  }

  Future<DiagnosticResult> _checkUdp(
    Future<_Path> path,
    Future<_Attempt<Duration>> udp, {
    required bool isTunnelled,
  }) async {
    final attempt = await udp;
    if (attempt.value case final latency?) {
      return _found(DiagnosticFinding.udpUp, latency: latency);
    }
    // Through the tunnel, a missing reply is about the exit and not the user's network.
    if (isTunnelled || attempt.error is! NoUdpReplyException) {
      return _notChecked(attempt.error);
    }
    return _failed(
      path,
      _protocolStore.protocol == ProtocolType.wireguard
          ? DiagnosticFinding.udpBlocked
          : DiagnosticFinding.udpBlockedUnused,
      attempt.error,
    );
  }

  Future<DiagnosticResult> _checkApi(Future<_Path> path, Future<_Attempt<ApiReply>> api) async {
    final attempt = await api;
    if (attempt.value case final reply?) {
      return _found(DiagnosticFinding.apiUp, latency: reply.latency);
    }
    return _failed(
      path,
      _gotAnswer(attempt.error) ? DiagnosticFinding.apiError : DiagnosticFinding.apiUnreachable,
      attempt.error,
    );
  }

  /// The path first, as it also gives a connection that is just starting time to come up.
  /// MQTT notices a dead one late, so its own word is not enough.
  Future<DiagnosticResult> _checkLiveUpdates(Future<_Path> path) async =>
      await path == _Path.working && _mqtt.isStarted()
      ? _found(DiagnosticFinding.liveUpdatesUp)
      : _failed(path, DiagnosticFinding.liveUpdatesDown);

  Future<DiagnosticResult> _checkTunnel(
    Future<_Path> path,
    Future<_Attempt<TunnelHealthSample>>? tunnel,
  ) async {
    if (tunnel == null) {
      return _found(DiagnosticFinding.tunnelOff);
    }
    final attempt = await tunnel;
    final sample = attempt.value;
    if (sample == null) {
      return _notChecked(attempt.error);
    }
    return switch (await path) {
      _Path.offline => _notChecked(sample.tunnelled.error),
      _Path.deadTunnel ||
      _Path.unclear => _found(DiagnosticFinding.tunnelNoTraffic, error: sample.tunnelled.error),
      _Path.working => switch (_leavesFromExit(sample)) {
        true => _found(DiagnosticFinding.tunnelUp, latency: sample.tunnelled.elapsed),
        false => _found(DiagnosticFinding.tunnelBypassed),
        null => _notChecked(sample.tunnelled.error ?? 'unknown exit'),
      },
    };
  }

  /// Null when the addresses don't tell.
  bool? _leavesFromExit(TunnelHealthSample sample) {
    final seen = _address(sample.tunnelled.ip);
    if (seen == null) {
      return null;
    }
    // Before the exit, whose address can come from the same lookup.
    if (seen == _address(_realIPInfoStore.info?.ip)) {
      return false;
    }
    final exit = _address(_vpnStore.vpnConnection?.connectionIP);
    if (seen == exit) {
      return true;
    }
    // With VLESS the direct request goes through the tunnel too.
    final own = _protocolStore.protocol == ProtocolType.vless ? null : _address(sample.direct.ip);
    if (own == null) {
      return null;
    }
    if (seen == own) {
      return exit == null ? null : false;
    }
    // An exit can change its address. An IPv6 one next to IPv4 says nothing.
    return seen.type == own.type ? true : null;
  }

  /// Null as well for what is no address, such as an error page with status 200.
  InternetAddress? _address(String? text) => text == null ? null : InternetAddress.tryParse(text);

  Future<DiagnosticResult?> _checkOtherVpn(
    Future<_Attempt<List<ConnectivityResult>>> networks,
  ) async {
    final active = (await networks).value ?? const [];
    return _vpnStore.vpnStatus == VpnConnectionStatus.disconnected &&
            active.contains(ConnectivityResult.vpn)
        ? _found(DiagnosticFinding.otherVpnOn)
        : null;
  }

  Future<DiagnosticResult> _checkVpnPermission() async => _found(
    await _vpnStore.isTunnelConfigured().timeout(const Duration(seconds: 5))
        ? DiagnosticFinding.vpnPermissionGranted
        : DiagnosticFinding.vpnPermissionMissing,
  );

  Future<DiagnosticResult> _checkAccount() async => _found(
    _authSessionStore.isAuthenticated ? DiagnosticFinding.signedIn : DiagnosticFinding.signedOut,
  );

  Future<DiagnosticResult> _checkSubscription() async {
    final subscription = await _subscriptionStore.subscriptionFuture.timeout(
      const Duration(seconds: 20),
    );
    return _found(switch (subscription) {
      Subscription(isPaused: true) => DiagnosticFinding.subscriptionPaused,
      Subscription(active: true) => DiagnosticFinding.subscriptionActive,
      _ => DiagnosticFinding.subscriptionMissing,
    });
  }

  Future<DiagnosticResult> _checkAppVersion() async {
    if (_updateAvailableStore.appUpdateAvailable) {
      return _found(DiagnosticFinding.appVersionOutdated);
    }
    return _found(
      _updateAvailableStore.isLatestVersionKnown
          ? DiagnosticFinding.appVersionLatest
          : DiagnosticFinding.notChecked,
    );
  }

  Future<DiagnosticResult> _checkNotifications() async => _found(
    _pushNotificationsStore.pushNotificationsPermissionGranted
        ? DiagnosticFinding.notificationsOn
        : DiagnosticFinding.notificationsOff,
  );

  Future<DiagnosticResult> _checkClock(Future<_Attempt<ApiReply>> api) async {
    final serverTime = (await api).value?.serverTime;
    if (serverTime == null) {
      return _found(DiagnosticFinding.notChecked);
    }
    return _found(
      _clock().difference(serverTime).abs() > _maxClockSkew
          ? DiagnosticFinding.clockWrong
          : DiagnosticFinding.clockRight,
    );
  }

  Future<_Attempt<T>> _attempt<T>(Future<T> Function() check) async {
    try {
      return (value: await check(), error: null);
    } catch (e) {
      return (value: null, error: e);
    }
  }

  /// [finding] only when the path works; else the check says nothing about its own subject.
  Future<DiagnosticResult> _failed(
    Future<_Path> path,
    DiagnosticFinding finding, [
    Object? error,
  ]) async => await path == _Path.working ? _found(finding, error: error) : _notChecked(error);

  DiagnosticResult _notChecked(Object? error) => _found(DiagnosticFinding.notChecked, error: error);

  DiagnosticResult _found(DiagnosticFinding finding, {Duration? latency, Object? error}) =>
      DiagnosticResult(finding, latency: latency, error: _describe(error));

  bool _gotAnswer(Object? error) => error is ApiException && error.response != null;

  /// Short, and never the error's own text, which can hold an address.
  String? _describe(Object? error) => switch (error) {
    null => null,
    final String text => text,
    TimeoutException() => 'timeout',
    NoUdpReplyException() => 'no reply',
    ApiException(:final kind, response: null) => kind.name,
    ApiException(:final kind, :final code) => '${kind.name} $code',
    DioException(:final type) => type.name,
    SocketException(:final osError?) => osError.message,
    _ => '${error.runtimeType}',
  };

  Map<String, String> _describeRun(
    _Attempt<List<ConnectivityResult>> networks,
    _Attempt<ApiReply> api,
    VpnConnectionStatus vpnStatus,
  ) => {
    'time': _clock().toUtc().toIso8601String(),
    'app': '${_buildInfo.buildVersion} (${_buildInfo.buildNumber})',
    'device': _device,
    'network': ?networks.value?.reportLabel,
    'country': ?_realIPInfoStore.info?.country,
    'protocol': _protocolStore.protocol.name,
    'vpn': vpnStatus.name,
    if (_vpnStore.isConnected) ...{
      'exit': ?_vpnStore.location?.countryCode,
      'session': ?_vpnStore.vpnConnection?.sessionId,
    },
    'blocker': _dnsStore.appliedBlocker.name,
    'api': ?api.value?.version,
  };

  /// The last run as text for support: stable names in English, no addresses and no account.
  String report() => [
    'Mysterium VPN diagnostics',
    for (final MapEntry(:key, :value) in _context.entries) '$key: $value',
    '',
    for (final MapEntry(key: check, value: result) in _sortedResults)
      [
        '${check.name}: ${result.status.name} (${result.finding.name})',
        if (result.latency case final latency?) '${latency.inMilliseconds} ms',
        ?result.error,
      ].join(', '),
  ].join('\n');

  List<MapEntry<DiagnosticCheck, DiagnosticResult>> get _sortedResults =>
      _results.entries.toList()..sort((a, b) => a.key.index.compareTo(b.key.index));

  void onReportCopied() =>
      _analyticsStore.logEvent(AnalyticsEvent.diagnosticsReportCopied).ignore();

  void _logCompleted() {
    String named(DiagnosticStatus status) =>
        _sortedResults.where((it) => it.value.status == status).map((it) => it.key.name).join(',');
    int? latency(DiagnosticCheck check) => _results[check]?.latency?.inMilliseconds;

    _analyticsStore
        .logEvent(
          AnalyticsEvent.diagnosticsCompleted,
          parameters: {
            'failed': named(DiagnosticStatus.failed),
            'warnings': named(DiagnosticStatus.warning),
            'protocol': _protocolStore.protocol.name,
            'connected': _vpnStore.isConnected,
            'internet_ms': ?latency(DiagnosticCheck.internet),
            'udp_ms': ?latency(DiagnosticCheck.udp),
            'api_ms': ?latency(DiagnosticCheck.api),
          },
        )
        .ignore();
  }
}
