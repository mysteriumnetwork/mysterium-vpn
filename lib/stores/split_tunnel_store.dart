import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/stores/analytics/analytics_store.dart';
import 'package:mysterium_vpn/stores/auth/auth_session_store.dart';
import 'package:mysterium_vpn/stores/remote_config/remote_config_store.dart';
import 'package:mysterium_vpn/stores/vpn_protocol_store.dart';
import 'package:talker/talker.dart';

part 'split_tunnel_store.g.dart';

/// Sharp at the size the picker draws icons on every density.
const _iconPixels = 128;

/// A connect waits no longer than this for each step.
const _checkTimeout = Duration(seconds: 5);

class SplitTunnelStore = _SplitTunnelStore with _$SplitTunnelStore;

/// Which apps skip the VPN. Android with WireGuard only.
abstract class _SplitTunnelStore with Store implements SplitTunnel {
  _SplitTunnelStore({
    required ConnectionSettingsRepository settings,
    required InstalledApps installedApps,
    required RemoteConfigStore remoteConfigStore,
    required VpnProtocolStore protocolStore,
    required AuthSessionStore authSessionStore,
    required AnalyticsStore analyticsStore,
    required Talker logger,
    required bool isAndroid,
  }) : _settings = settings,
       _installedApps = installedApps,
       _remoteConfigStore = remoteConfigStore,
       _protocolStore = protocolStore,
       _analyticsStore = analyticsStore,
       _logger = logger,
       _isAndroid = isAndroid {
    // The picks belong to the account. Not read with fireImmediately, which MobX puts off
    // when the store is created inside an action, as on the first connect after a start.
    _restored = authSessionStore.isAuthenticated ? _restore() : _forget();
    _authReactionDisposer = reaction<bool>(
      (_) => authSessionStore.isAuthenticated,
      (signedIn) => _restored = signedIn ? _restore() : _forget(),
    );
  }

  final ConnectionSettingsRepository _settings;
  final InstalledApps _installedApps;
  final RemoteConfigStore _remoteConfigStore;
  final VpnProtocolStore _protocolStore;
  final AnalyticsStore _analyticsStore;
  final Talker _logger;
  final bool _isAndroid;

  late final ReactionDisposer _authReactionDisposer;

  /// Done once the signed-in account's settings are in.
  late Future<void> _restored;

  final _icons = <String, Future<Uint8List?>>{};

  /// Whether they are in. A change made earlier would be undone.
  @readonly
  bool _loaded = false;

  @readonly
  bool _enabled = false;

  /// Every pick, including apps uninstalled since: they count again once back.
  @readonly
  Set<String> _selected = const {};

  @readonly
  Set<String> _uninstalled = const {};

  /// What the running WireGuard tunnel leaves out.
  @readonly
  late Set<String> _applied = _settings.appliedExcludedApps();

  /// The apps to pick from, null until [loadApps] ran.
  @readonly
  ObservableFuture<List<InstalledApp>>? _appsFuture;

  @computed
  bool get isAvailable => _isAndroid && _remoteConfigStore.splitTunnelingEnabled;

  @computed
  bool get isProtocolSupported => _protocolStore.protocol == ProtocolType.wireguard;

  /// The picks a tunnel can leave out now, whether or not split tunneling is on.
  @computed
  Set<String> get selectedInstalled => _selected.difference(_uninstalled);

  Set<String> get _wanted => isAvailable && _enabled ? selectedInstalled : const {};

  /// Whether the running WireGuard tunnel was brought up with other settings.
  @computed
  bool get needsReconnect =>
      !const SetEquality<String>().equals(_wanted, _applied.difference(_uninstalled));

  @action
  Future<void> _restore() async {
    try {
      final enabled = await _settings.splitTunnelEnabled();
      _selected = await _settings.excludedApps();
      _enabled = enabled;
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace, 'Reading the split tunneling settings failed, it stays off');
    }
    _loaded = true;
    if (_isAndroid) {
      _checkInstalled().ignore();
    }
  }

  @action
  Future<void> _forget() async {
    _loaded = false;
    _enabled = false;
    _selected = const {};
  }

  @action
  Future<void> setEnabled({required bool value}) async {
    _enabled = value;
    _analyticsStore.logSplitTunnelToggled(enabled: value, appCount: _selected.length).ignore();
    await _settings.setSplitTunnelEnabled(value: value);
  }

  @action
  Future<void> toggleApp(String packageName) async {
    _selected = _selected.contains(packageName)
        ? _selected.difference({packageName})
        : {..._selected, packageName};
    await _settings.setExcludedApps(_selected);
  }

  /// Reads the installed apps again: the picked ones first, then by name.
  @action
  Future<void> loadApps() async {
    _icons.clear();
    final loading = _appsFuture = ObservableFuture(_loadApps());
    try {
      await loading;
    } catch (e, stackTrace) {
      // The view shows it, from the future.
      _logger.handle(e, stackTrace, 'Listing the installed apps failed');
    }
  }

  Future<List<InstalledApp>> _loadApps() async {
    await _checkInstalled();
    final picked = _selected;
    final apps = await _installedApps.launchable();
    return apps.sorted((a, b) {
      final aPicked = picked.contains(a.packageName);
      if (aPicked != picked.contains(b.packageName)) {
        return aPicked ? -1 : 1;
      }
      return compareAsciiLowerCaseNatural(a.name, b.name);
    });
  }

  Future<Uint8List?> icon(String packageName) => _icons[packageName] ??= _installedApps
      .icon(packageName, size: _iconPixels)
      .onError((e, stackTrace) {
        _logger.warning('Reading an app icon failed', e, stackTrace);
        return null;
      });

  @action
  Future<void> _checkInstalled() async {
    final known = {..._selected, ..._applied};
    final installed = known.isEmpty ? <String>[] : await _installedApps.installed(known.toList());
    _uninstalled = known.difference(installed.toSet());
  }

  /// Checked on every connect: naming an uninstalled app may fail the whole tunnel.
  @override
  Future<List<String>> excludedApps() async {
    if (!isAvailable) {
      return const [];
    }
    try {
      await _restored.timeout(_checkTimeout);
      if (!_enabled) {
        return const [];
      }
      await _checkInstalled().timeout(_checkTimeout);
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace, 'Checking the excluded apps failed, all go through the VPN');
      return const [];
    }
    // Sorted, as the tunnel is told apart by its config.
    return _wanted.sorted();
  }

  @override
  @action
  void onTunnelUp(List<String> packages) {
    _applied = packages.toSet();
    _settings.setAppliedExcludedApps(_applied).ignore();
  }

  void disposeStore() => _authReactionDisposer();
}
