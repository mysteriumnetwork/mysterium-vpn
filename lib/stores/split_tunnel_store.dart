import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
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

/// Which apps use the VPN and which do not, on Android and Windows.
abstract class _SplitTunnelStore with Store implements SplitTunnel {
  _SplitTunnelStore({
    required ConnectionSettingsRepository settings,
    required InstalledApps installedApps,
    required RemoteConfigStore remoteConfigStore,
    required VpnProtocolStore protocolStore,
    required AuthSessionStore authSessionStore,
    required AnalyticsStore analyticsStore,
    required Talker logger,
    required this.platform,
  }) : _settings = settings,
       _installedApps = installedApps,
       _remoteConfigStore = remoteConfigStore,
       _protocolStore = protocolStore,
       _analyticsStore = analyticsStore,
       _logger = logger {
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

  /// What this system can do, null for nothing.
  final SplitTunnelPlatform? platform;

  late final ReactionDisposer _authReactionDisposer;

  /// Done once the signed-in account's settings are in.
  late Future<void> _restored;

  final _icons = <String, Future<Uint8List?>>{};

  /// Whether they are in. A change made earlier would be undone.
  @readonly
  bool _loaded = false;

  @readonly
  bool _enabled = false;

  @readonly
  SplitTunnelMode _mode = SplitTunnelMode.exclude;

  /// Every pick, including apps uninstalled since: they count again once back.
  @observable
  Map<SplitTunnelMode, Set<String>> _picks = const {};

  /// What a tunnel knows the apps by. Without those it cannot tell apart now: gone, or on Android
  /// without a launcher icon or sharing a user ID. Null until the system was asked.
  @observable
  Map<String, List<String>>? _programs;

  /// Whether a tunnel came up without the picks, as the system could not be asked about them.
  @observable
  bool _checkFailed = false;

  /// What the last WireGuard or VLESS connect went with.
  @readonly
  late AppSplit _applied = _settings.appliedSplit();

  /// What the system has listed, null until [loadApps] ran.
  @readonly
  ObservableFuture<List<InstalledApp>>? _appsFuture;

  /// Whether the user can choose what the picks do.
  bool get hasModes => (platform?.modes.length ?? 0) > 1;

  @computed
  bool get isAvailable => switch (platform) {
    null => false,
    SplitTunnelPlatform.android => _remoteConfigStore.splitTunnelingEnabled,
    SplitTunnelPlatform.windows ||
    SplitTunnelPlatform.oldWindows => _remoteConfigStore.splitTunnelingWindowsEnabled,
  };

  @computed
  ProtocolType get protocol => _protocolStore.protocol;

  @computed
  bool get isProtocolSupported => _supports(protocol);

  bool _supports(ProtocolType protocol) => platform?.protocols.contains(protocol) ?? false;

  /// Whether the next tunnel tells the picks apart, if its protocol can.
  @computed
  bool get isOn => isAvailable && _enabled;

  /// The picks of the current mode.
  @computed
  Set<String> get selected => _picks[_mode] ?? const {};

  /// The ones a tunnel can tell apart now, whether or not split tunneling is on.
  @computed
  Set<String> get selectedInstalled {
    final programs = _programs;
    return programs == null ? selected : selected.where(programs.containsKey).toSet();
  }

  Set<String> get _allPicks => {for (final picks in _picks.values) ...picks};

  /// The apps to pick from, null while there is no list.
  @computed
  List<InstalledApp>? get apps {
    final all = _appsFuture?.value;
    if (all == null) {
      return null;
    }
    final replaced = _replacedIn(all);
    return [
      for (final app in all)
        if (selected.contains(app.id) || !(app.isOnlyPicked || replaced.contains(app.id))) app,
    ];
  }

  /// Those of [apps] that a pick is shown instead of.
  Set<String> _replacedIn(List<InstalledApp> apps) => {
    for (final app in apps)
      if (selected.contains(app.id)) ...app.insteadOf,
  };

  /// Whether the kill switch belongs on the page of the connection: on Windows not while the next
  /// tunnel, or the running one if [connected], tells apps apart.
  bool keepsKillSwitch({required bool connected}) =>
      platform != SplitTunnelPlatform.windows ||
      !((isOn && selectedInstalled.isNotEmpty) || (connected && _applied.apps.isNotEmpty));

  /// Sorted, as a tunnel is told apart by the list.
  @computed
  AppSplit get _wanted {
    final programs = {
      if (isOn)
        for (final id in selected) ...?_programs?[id],
    };
    return AppSplit.of(
      _mode,
      {
        ...programs,
        if (programs.isNotEmpty && _mode == SplitTunnelMode.include) ..._installedApps.companions,
      }.sorted(),
    );
  }

  /// Whether the running tunnel was brought up with other settings. An app it tells apart that
  /// cannot be picked any more counts: it may still be there.
  @computed
  bool get needsReconnect {
    final isKnown = !isOn || selected.isEmpty || _programs != null;
    return isKnown ? _wanted != _applied : _checkFailed;
  }

  @action
  Future<void> _restore() async {
    try {
      final enabled = await _settings.splitTunnelEnabled();
      final mode = await _settings.splitTunnelMode();
      _picks = {
        for (final mode in SplitTunnelMode.values) mode: await _settings.splitTunnelApps(mode),
      };
      _mode = mode;
      _enabled = enabled;
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace, 'Reading the split tunneling settings failed, it stays off');
    }
    _loaded = true;
    if (platform != null) {
      _checkPicks().ignore();
    }
  }

  @action
  Future<void> _forget() async {
    _loaded = false;
    _enabled = false;
    _mode = SplitTunnelMode.exclude;
    _picks = const {};
    _programs = null;
    _checkFailed = false;
  }

  @action
  Future<void> setEnabled({required bool value}) async {
    _enabled = value;
    _analyticsStore
        .logSplitTunnelToggled(enabled: value, mode: _mode, appCount: selected.length)
        .ignore();
    await _settings.setSplitTunnelEnabled(value: value);
  }

  @action
  Future<void> setMode(SplitTunnelMode mode) async {
    if (mode == _mode) {
      return;
    }
    _mode = mode;
    _analyticsStore.logSplitTunnelModeChanged(mode).ignore();
    if (_appsFuture?.value case final apps?) {
      _appsFuture = ObservableFuture.value(_sorted(apps));
    }
    await _settings.setSplitTunnelMode(mode);
  }

  @action
  Future<void> toggleApp(String id) async {
    final picks = selected.contains(id) ? selected.difference({id}) : {...selected, id};
    _picks = {..._picks, _mode: picks};
    await _settings.setSplitTunnelApps(_mode, picks);
  }

  /// Windows only: lets the user look for a program that is not in the list, and picks it.
  /// Whether that went well, null if the user changed their mind.
  @action
  Future<bool?> addApp() async {
    final InstalledApp? app;
    try {
      app = await _installedApps.pickProgram(picked: _allPicks);
    } on UnsuitableProgram {
      return false;
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace, 'Adding an app failed');
      return false;
    }
    // The user changed their mind, or signed out meanwhile.
    if (app == null || !_loaded) {
      return null;
    }
    final id = app.id;
    final listed = _appsFuture?.value ?? const [];
    // An older pick that is shown instead of the app is that app, and ticked already.
    if (listed.any(
      (it) => it.file == null && selected.contains(it.id) && it.insteadOf.contains(id),
    )) {
      return true;
    }
    _programs = {...?_programs, id: app.programs};
    _appsFuture = ObservableFuture.value([app, ...listed.whereNot((it) => it.id == id)]);
    if (!selected.contains(id)) {
      await toggleApp(id);
    }
    return true;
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

  @action
  Future<List<InstalledApp>> _loadApps() async {
    final apps = await _installedApps.list(picked: _allPicks);
    _programs = {for (final app in apps) app.id: app.programs};
    return _sorted(apps);
  }

  List<InstalledApp> _sorted(List<InstalledApp> apps) {
    // One that is replaced shows up in the same place when the pick is taken back.
    final picked = {...selected, ..._replacedIn(apps)};
    return apps.sorted((a, b) {
      final aPicked = picked.contains(a.id);
      if (aPicked != picked.contains(b.id)) {
        return aPicked ? -1 : 1;
      }
      return compareAsciiLowerCaseNatural(a.name, b.name);
    });
  }

  Future<Uint8List?> icon(InstalledApp app) =>
      _icons[app.id] ??= _installedApps.icon(app, size: _iconPixels).onError((e, stackTrace) {
        _logger.warning('Reading an app icon failed', e, stackTrace);
        return null;
      });

  /// Asks the system what a tunnel knows the picks by now.
  @action
  Future<void> _checkPicks() async {
    final picks = _allPicks;
    final found = picks.isEmpty
        ? const <String, List<String>>{}
        : await _installedApps.programs(picks);
    _programs = {...?_programs}
      ..removeWhere((id, _) => picks.contains(id))
      ..addAll(found);
  }

  /// Checked on every connect: by now a picked app can be gone, share its user ID with another or
  /// be somewhere else.
  @override
  Future<AppSplit> split(ProtocolType protocol) async {
    if (!isAvailable || !_supports(protocol)) {
      return AppSplit.none;
    }
    try {
      await _restored.timeout(_checkTimeout);
      if (!_enabled) {
        return AppSplit.none;
      }
      await _checkPicks().timeout(_checkTimeout);
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace, 'Checking the picked apps failed, all go through the VPN');
      runInAction(() => _checkFailed = true);
      return AppSplit.none;
    }
    return _wanted;
  }

  @override
  @action
  void onTunnelStart(AppSplit split) {
    _applied = split;
    _settings.setAppliedSplit(split).ignore();
  }

  void disposeStore() => _authReactionDisposer();
}
