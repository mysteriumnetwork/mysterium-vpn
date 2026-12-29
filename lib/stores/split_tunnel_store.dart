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

/// Which apps skip the VPN. Android only, and not with OpenVPN.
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

  /// Picks that no tunnel can leave out now: gone, without a launcher icon, or sharing a user ID.
  @readonly
  Set<String> _uninstalled = const {};

  /// What the last WireGuard or VLESS connect left out.
  @readonly
  late Set<String> _applied = _settings.appliedExcludedApps();

  /// The apps to pick from, null until [loadApps] ran.
  @readonly
  ObservableFuture<List<InstalledApp>>? _appsFuture;

  @computed
  bool get isAvailable => _isAndroid && _remoteConfigStore.splitTunnelingEnabled;

  @computed
  bool get isProtocolSupported => switch (_protocolStore.protocol) {
    ProtocolType.wireguard || ProtocolType.vless => true,
    ProtocolType.openvpn => false,
  };

  /// Whether the next tunnel leaves the picks out, if its protocol can.
  @computed
  bool get isOn => isAvailable && _enabled;

  /// The picks a tunnel can leave out now, whether or not split tunneling is on.
  @computed
  Set<String> get selectedInstalled => _selected.difference(_uninstalled);

  Set<String> get _wanted => isOn ? selectedInstalled : const {};

  /// Whether the running tunnel was brought up with other settings. An app it leaves out that
  /// cannot be picked any more counts: it may still be there.
  @computed
  bool get needsReconnect => !const SetEquality<String>().equals(_wanted, _applied);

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

  /// Asks Android which picks a tunnel can leave out now.
  @action
  Future<Set<String>> _checkInstalled() async {
    final picked = _selected;
    final installed = picked.isEmpty
        ? const <String>{}
        : (await _installedApps.installed(picked.toList())).toSet();
    _uninstalled = picked.difference(installed);
    return installed;
  }

  /// Checked on every connect: a picked app can be gone, or share its user ID with another by now.
  @override
  Future<List<String>> excludedApps() async {
    if (!isAvailable) {
      return const [];
    }
    final Set<String> installed;
    try {
      await _restored.timeout(_checkTimeout);
      if (!_enabled) {
        return const [];
      }
      installed = await _checkInstalled().timeout(_checkTimeout);
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace, 'Checking the excluded apps failed, all go through the VPN');
      return const [];
    }
    // Without a pick made during the check. Sorted, as a tunnel is told apart by the list.
    return _wanted.intersection(installed).sorted();
  }

  @override
  @action
  void onTunnelStart(List<String> packages) {
    _applied = packages.toSet();
    _settings.setAppliedExcludedApps(_applied).ignore();
  }

  void disposeStore() => _authReactionDisposer();
}
