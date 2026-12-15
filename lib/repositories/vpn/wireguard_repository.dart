import 'dart:async';
import 'dart:io';

import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/settings/connection_settings_repository.dart';
import 'package:mysterium_vpn/repositories/vpn/base_vpn_repository.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_key_repository.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_routes.dart';
import 'package:vpn_api/vpn_api.dart';
import 'package:wireguard_dart/wireguard_dart.dart';

class WireguardRepository extends BaseVpnRepository {
  WireguardRepository({
    required WireguardDart service,
    required WireguardKeyRepository wireguardKeyRepository,
    required super.apiService,
    required super.logger,
    required ConnectionSettingsRepository settings,
    required bool Function() serverSwapEnabled,
  }) : _service = service,
       _wireguardKeyRepository = wireguardKeyRepository,
       _settings = settings,
       _serverSwapEnabled = serverSwapEnabled;

  final WireguardDart _service;
  final WireguardKeyRepository _wireguardKeyRepository;
  final ConnectionSettingsRepository _settings;
  final bool Function() _serverSwapEnabled;

  KeyPair? _wireguardKey;

  @override
  Future<void> init() async {
    await _initWireguardKey();
  }

  Future<void> _initWireguardKey() async {
    try {
      _wireguardKey = await _wireguardKeyRepository.getWireguardKey();
    } catch (e) {
      logger.handle(e);
    }
  }

  Future<void> _regenerateWireguardKey() async {
    try {
      await disconnect();
      _wireguardKey = await _wireguardKeyRepository.regenerateWireguardKeys();
    } catch (e) {
      logger.handle(e);
    }
  }

  Future<KeyPair> _getWireguardKey() async {
    if (_wireguardKey == null) {
      await _initWireguardKey();
    }
    return _wireguardKey!;
  }

  Future<String> _withPrivateKey(String config) async =>
      config.replaceFirst('%private_key%', (await _getWireguardKey()).privateKey);

  @override
  Future<void> setupTunnel() async {
    await _service.setupTunnel(
      bundleId: Env.bundleId,
      win32ServiceName: win32ServiceName,
      tunnelName: Env.tunnelName,
    );
    logger.info('Wireguard tunnel setup completed');
  }

  @override
  Future<void> connect({required String config, String? dnsAddress}) async {
    await _settings.clearWireguardConnectConfig();
    try {
      await _service
          .connect(cfg: await _withPrivateKey(config))
          .timeout(
            const Duration(seconds: vpnConnectionTimeoutSeconds),
            onTimeout: () {
              throw TimeoutException(
                'Wireguard connection timed out after $vpnConnectionTimeoutSeconds seconds',
              );
            },
          );
    } on TimeoutException {
      rethrow;
    } catch (e, stackTrace) {
      // Wrapped below, which drops the stack — so this is the only place it
      // survives. A node refusing a connection is expected, not a crash.
      logger.warning('WireGuard connect failed', e, stackTrace);
      throw VpnConnectException(e.toString());
    }
    // Stored, so a switch after a restart still knows the routes this connect set.
    await _settings.setWireguardConnectConfig(config);
  }

  @override
  Future<bool> switchServer({required String config, String? dnsAddress}) async {
    final connected = _settings.wireguardConnectConfig();
    if (!_serverSwapEnabled() || connected == null) {
      return false;
    }
    if (!routesMatchApartFromGateways(connected, config)) {
      logger.info('WireGuard routes differ beyond the gateways; reconnecting instead');
      return false;
    }
    final switched = await _service.switchServer(
      cfg: await _withPrivateKey(config),
      timeout: const Duration(seconds: 10),
    );
    logger.info(
      switched ? 'WireGuard tunnel moved to the new server' : 'WireGuard cannot move a tunnel here',
    );
    return switched;
  }

  @override
  Future<bool> disconnect() async {
    await _settings.clearWireguardConnectConfig();
    final status = await currentStatus();
    if (stoppable(status)) {
      await _service.disconnect();
      return true;
    }
    return false;
  }

  @override
  Future<bool> isTunnelConfigured() => singleFlightTunnelCheck(
    () => _service.checkTunnelConfiguration(bundleId: Env.bundleId, tunnelName: Env.tunnelName),
  );

  @override
  Stream<VpnConnectionStatus> statusStream() =>
      _service.statusStream().map((status) => VpnConnectionStatus.fromString(status.name));

  @override
  Future<VpnConnectionStatus> currentStatus() async {
    final status = await _service.status();
    return VpnConnectionStatus.fromString(status.name);
  }

  @override
  Future<TunnelStats?> tunnelStatistics() async {
    try {
      final stats = await _service.getTunnelStatistics();
      if (stats == null) {
        return null;
      }
      return TunnelStats(
        totalDownload: stats.totalDownload,
        totalUpload: stats.totalUpload,
        // WireGuard reports 0 until the first handshake.
        latestHandshake: stats.latestHandshake > 0
            ? DateTime.fromMillisecondsSinceEpoch(stats.latestHandshake).toLocal()
            : null,
      );
    } catch (e) {
      // Rethrown rather than folded into the null above: "the platform
      // reported nothing" and "the read failed" are different diagnoses, and
      // callers map them to different outcomes. MissingPluginException rides
      // the same path, which is how a poller learns to stop for good.
      logger.warning('Failed to read Wireguard tunnel statistics: $e');
      rethrow;
    }
  }

  @override
  Future<void> removeTunnelConfiguration() async {
    await _service.removeTunnelConfiguration(bundleId: Env.bundleId, tunnelName: Env.tunnelName);
    logger.info('Wireguard tunnel configuration removed');
  }

  @override
  Future<VpnConfig> fetchVpnConfig({
    required String? countryOriginate,
    required String? country,
    required String? city,
    required String? ipType,
    required String? userIntent,
    required String? cluster,
    required bool? resetConnection,
    required String dnsAddress,
    String? targetIp,
  }) async {
    final key = await _getWireguardKey();
    final response = await apiService.fetchVpnConfig(
      request: WireguardConnectRequest(
        publicKey: key.publicKey,
        countryOriginate: countryOriginate,
        country: country,
        city: city,
        ipType: ipType,
        resetConnection: resetConnection,
        osType: Platform.operatingSystem,
        userIntent: userIntent,
        cluster: cluster,
        dns: dnsAddress,
        targetIp: targetIp,
      ),
    );
    return VpnConfig.fromWireguard(response);
  }

  @override
  Future<void> resetApp() async {
    if (!await isTunnelConfigured()) {
      /// If tunnel is not configured, no need to reset the app
      return;
    }
    if (Platform.isAndroid) {
      return;
    } else if (Platform.isWindows) {
      await _regenerateWireguardKey();
    } else {
      await removeTunnelConfiguration();
    }
  }
}
