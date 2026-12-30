import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/data/storage.dart';

/// Single source of truth for the user's persisted VPN connection settings.
abstract class ConnectionSettingsRepository {
  Future<bool> malwareContentBlocker();

  Future<void> setMalwareContentBlocker({required bool value});

  Future<bool> notSafeContentBlocker();

  Future<void> setNotSafeContentBlocker({required bool value});

  Future<bool> refreshIpOnConnect();

  Future<void> setRefreshIpOnConnect({required bool value});

  Future<ProtocolType> protocolType();

  Future<void> setProtocolType(ProtocolType protocol);

  /// When the current tunnel was established, used to show session duration.
  DateTime? connectedAt();

  Future<void> setConnectedAt(DateTime value);

  Future<void> clearConnectedAt();

  /// A hash of what the running tunnel was brought up with, kept across restarts.
  String? tunnelFingerprint();

  Future<void> setTunnelFingerprint(String value);

  Future<void> clearTunnelFingerprint();

  Future<bool> splitTunnelEnabled();

  Future<void> setSplitTunnelEnabled({required bool value});

  Future<SplitTunnelMode> splitTunnelMode();

  Future<void> setSplitTunnelMode(SplitTunnelMode mode);

  /// IDs of the apps picked for [mode]; kept while it is off or another one is on.
  Future<Set<String>> splitTunnelApps(SplitTunnelMode mode);

  Future<void> setSplitTunnelApps(SplitTunnelMode mode, Set<String> ids);

  /// What the last WireGuard or VLESS connect went with, kept across restarts like the tunnel.
  AppSplit appliedSplit();

  Future<void> setAppliedSplit(AppSplit split);
}

/// [ConnectionSettingsRepository] backed by [LocalDBService] (Hive) for the
/// settings and [SharedPreferenceService] for what describes the live tunnel.
class LocalConnectionSettingsRepository implements ConnectionSettingsRepository {
  LocalConnectionSettingsRepository({
    required LocalDBService db,
    required SharedPreferenceService prefs,
  }) : _db = db,
       _prefs = prefs;

  final LocalDBService _db;
  final SharedPreferenceService _prefs;

  @override
  Future<bool> malwareContentBlocker() => _db.getMalwareContentBlocker();

  @override
  Future<void> setMalwareContentBlocker({required bool value}) =>
      _db.setMalwareContentBlocker(value: value);

  @override
  Future<bool> notSafeContentBlocker() => _db.getNotSafeContentBlocker();

  @override
  Future<void> setNotSafeContentBlocker({required bool value}) =>
      _db.setNotSafeContentBlocker(value: value);

  @override
  Future<bool> refreshIpOnConnect() => _db.getRefreshIPConnection();

  @override
  Future<void> setRefreshIpOnConnect({required bool value}) =>
      _db.setRefreshIPConnection(refreshIPConnection: value);

  @override
  Future<ProtocolType> protocolType() => _db.getProtocolType();

  @override
  Future<void> setProtocolType(ProtocolType protocol) => _db.setProtocolType(protocol);

  @override
  DateTime? connectedAt() {
    final storedMs = _prefs.getInt(StorageKeys.connectedAt.name);
    return storedMs == null ? null : DateTime.fromMillisecondsSinceEpoch(storedMs);
  }

  @override
  Future<void> setConnectedAt(DateTime value) =>
      _prefs.setInt(StorageKeys.connectedAt.name, value.millisecondsSinceEpoch);

  @override
  Future<void> clearConnectedAt() => _prefs.remove(StorageKeys.connectedAt.name);

  @override
  String? tunnelFingerprint() => _prefs.getString(StorageKeys.tunnelFingerprint.name);

  @override
  Future<void> setTunnelFingerprint(String value) =>
      _prefs.setString(StorageKeys.tunnelFingerprint.name, value);

  @override
  Future<void> clearTunnelFingerprint() => _prefs.remove(StorageKeys.tunnelFingerprint.name);

  @override
  Future<bool> splitTunnelEnabled() => _db.getSplitTunnelEnabled();

  @override
  Future<void> setSplitTunnelEnabled({required bool value}) =>
      _db.setSplitTunnelEnabled(value: value);

  @override
  Future<SplitTunnelMode> splitTunnelMode() => _db.getSplitTunnelMode();

  @override
  Future<void> setSplitTunnelMode(SplitTunnelMode mode) => _db.setSplitTunnelMode(mode);

  @override
  Future<Set<String>> splitTunnelApps(SplitTunnelMode mode) async =>
      (await _db.getSplitTunnelApps(mode)).toSet();

  @override
  Future<void> setSplitTunnelApps(SplitTunnelMode mode, Set<String> ids) =>
      _db.setSplitTunnelApps(mode, ids.toList());

  @override
  AppSplit appliedSplit() => AppSplit.of(
    SplitTunnelMode.values.asNameMap()[_prefs.getString(StorageKeys.splitTunnelAppliedMode.name)] ??
        SplitTunnelMode.exclude,
    _prefs.getStringList(StorageKeys.splitTunnelAppliedApps.name) ?? const [],
  );

  @override
  Future<void> setAppliedSplit(AppSplit split) async {
    await _prefs.setString(StorageKeys.splitTunnelAppliedMode.name, split.mode.name);
    await _prefs.setStringList(StorageKeys.splitTunnelAppliedApps.name, split.apps);
  }
}
