import 'dart:async';
import 'dart:io';

import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/vpn/base_vpn_repository.dart';
import 'package:openvpn_dart/openvpn_dart.dart';
import 'package:vpn_api/vpn_api.dart';

const _pollInterval = Duration(milliseconds: 100);

/// How often a stop looks whether a tunnel that was still starting is down.
const _stopPolls = 100;

/// How often in a row it has to be down: Android can report its end twice, 0.2 s apart.
const _downPolls = 4;

/// How long a start waits for the tunnel before it to be down.
const _earlierStopDeadline = Duration(seconds: 5);

class OpenVpnRepository extends BaseVpnRepository {
  OpenVpnRepository({
    required OpenVPNDart service,
    required super.apiService,
    required super.logger,
  }) : _service = service;

  final OpenVPNDart _service;

  @override
  Future<void> init() async {
    await _service.initialize(
      providerBundleIdentifier: Env.openVpnExtensionId,
      localizedDescription: Env.openVpnExtensionName,
    );
  }

  @override
  Future<void> setupTunnel() async {
    await _service.setupTunnel();
    logger.info('OpenVPN tunnel setup completed');
  }

  @override
  Future<void> connect({required String config, String? dnsAddress}) async {
    try {
      var finalConfig = config;
      if (Platform.isWindows) {
        // Remove 'client-cert-not-required' for Windows as it causes issues
        // Windows OpenVPN client doesn't support 'client-cert-not-required' directive
        finalConfig = config.replaceAll('client-cert-not-required', '');

        // Fix cipher negotiation - replace CBC-only ciphers with GCM ciphers
        // Modern OpenVPN servers require AEAD ciphers (GCM) for security
        finalConfig = finalConfig.replaceAll(
          RegExp(r'cipher\s+AES-256-CBC', multiLine: true),
          'cipher AES-256-GCM',
        );
        finalConfig = finalConfig.replaceAll(
          RegExp(r'data-ciphers\s+AES-256-CBC', multiLine: true),
          'data-ciphers AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305',
        );
      }
      await startWhenReady(
        _waitForEarlierStop,
        (_) => _service
            .connect(finalConfig)
            .timeout(
              const Duration(seconds: vpnConnectionTimeoutSeconds),
              onTimeout: () {
                throw TimeoutException(
                  'OpenVPN connection timed out after $vpnConnectionTimeoutSeconds seconds',
                );
              },
            ),
      );
    } on TimeoutException {
      rethrow;
    } on OperationCancelledException {
      rethrow;
    } catch (e, stackTrace) {
      // Wrapped below, which drops the stack — so this is the only place it
      // survives. A node refusing a connection is expected, not a crash.
      logger.warning('OpenVPN connect failed', e, stackTrace);
      throw VpnConnectException(e.toString());
    }
  }

  /// Android reports the end of a tunnel into the next start, which a stop then takes for down.
  Future<void> _waitForEarlierStop() async {
    var waiting = true;
    await Future.doWhile(() async {
      if (await currentStatus() != VpnConnectionStatus.disconnecting) {
        return false;
      }
      await Future<void>.delayed(_pollInterval);
      return waiting;
    }).timeout(_earlierStopDeadline, onTimeout: () => waiting = false);
  }

  @override
  Future<bool> disconnect() async {
    final calledOff = callOffWaitingStart();
    final start = latestStart;
    var status = await currentStatus();
    if (start != latestStart || !stoppable(status)) {
      return calledOff && start == latestStart;
    }
    final starting = status == VpnConnectionStatus.connecting;
    await _service.disconnect();
    // Android drops a stop that comes before the OpenVPN process listens, and goes on connecting.
    var down = 0;
    for (var polls = 0; starting && down < _downPolls && polls < _stopPolls; polls++) {
      status = await currentStatus();
      if (start != latestStart) {
        break;
      }
      if (stoppable(status)) {
        down = 0;
        await _service.disconnect();
      } else if (status != VpnConnectionStatus.disconnecting) {
        down++;
      }
      await Future<void>.delayed(_pollInterval);
    }
    return true;
  }

  @override
  Future<bool> isTunnelConfigured() => singleFlightTunnelCheck(_service.checkTunnelConfiguration);

  @override
  Stream<VpnConnectionStatus> statusStream() =>
      _service.statusStream().map((status) => VpnConnectionStatus.fromString(status.name));

  @override
  Future<VpnConnectionStatus> currentStatus() async {
    final status = await _service.getVPNStatus();
    return VpnConnectionStatus.fromString(status.name);
  }

  @override
  Future<TunnelStats?> tunnelStatistics() async {
    try {
      final stats = await _service.tunnelStatistics();
      if (stats == null) {
        return null;
      }
      // OpenVPN has no handshake, so latestHandshake stays null.
      return TunnelStats(totalDownload: stats.totalDownload, totalUpload: stats.totalUpload);
    } catch (e) {
      // Rethrown rather than folded into the null above, as WireGuard does:
      // "the platform reported nothing" and "the read failed" are different
      // diagnoses, and tunnel health records them as different outcomes.
      logger.warning('Failed to read OpenVPN tunnel statistics: $e');
      rethrow;
    }
  }

  @override
  Future<void> removeTunnelConfiguration() async {
    await _service.removeTunnelConfiguration();
    logger.info('OpenVPN tunnel configuration removed');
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
    final response = await apiService.fetchOpenVpnConfig(
      request: OpenVpnConnectRequest(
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
    return VpnConfig.fromOpenVpn(response);
  }

  @override
  Future<void> resetApp() async {
    if (Platform.isAndroid || Platform.isWindows) {
      return;
    }
    await removeTunnelConfiguration();
  }
}
