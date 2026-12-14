import 'dart:io';

import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/navigation_extensions.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/pages/subscription_upgrade_modal_page.dart';
import 'package:mysterium_vpn/providers/repository_providers.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/subscription_onboarding_store.dart';
import 'package:mysterium_vpn/stores/tunnel_switch_faults.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

class QAToolbox extends HookConsumerWidget {
  const QAToolbox({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Observer(
    builder: (context) => Column(
      children: [
        _ExpandableSection(
          title: 'Data Management',
          icon: Icons.storage,
          children: [
            _buildResetActions(context, ref),
            _buildClearLocationsAction(context, ref),
            _buildFavoriteIpsActions(context, ref),
            _buildRefreshLocationsAction(context, ref),
            _buildGetMarketingConsent(context, ref),
          ],
        ),
        _ExpandableSection(
          title: 'VPN & Connection',
          icon: Icons.vpn_lock,
          children: [
            _buildConnectionLimitAction(context, ref),
            _buildTunnelStatusAction(context, ref),
            _buildDropTrafficAction(context, ref),
            _buildDelayTrafficAction(context, ref),
            _buildProviderDisappearanceAction(context, ref),
            _buildTunnelHealthCheckAction(context, ref),
            _buildTunnelSwitchFaultAction(context, ref),
            _buildFetchConfigAction(context, ref),
            _buildInvalidLocationsAction(context, ref),
            if (Platform.isWindows) _buildOpenVPNLogsAction(context),
          ],
        ),
        _ExpandableSection(
          title: 'Subscription & Auth',
          icon: Icons.card_membership,
          children: [_buildSubscriptionActions(context, ref), _buildAuthActions(context, ref)],
        ),
        _ExpandableSection(
          title: 'Analytics & Debugging',
          icon: Icons.analytics,
          children: [_buildAnalyticsActions(context)],
        ),
        const _ExpandableSection(
          title: 'Deep Links',
          icon: Icons.link,
          children: [_DeepLinkTester()],
        ),
        _ExpandableSection(
          title: 'UI Testing',
          icon: Icons.visibility,
          children: [_buildSnackbarTestActions(), _buildDialogTestActions(context, ref)],
        ),
        const SizedBox(height: 36),
      ],
    ),
  );

  Widget _buildResetActions(BuildContext context, WidgetRef ref) {
    final bannerStore = ref.read(bannersStorePOD);
    final recentLocationsStore = ref.read(recentLocationsStorePOD);

    return _QAActionItem(
      icon: Icons.refresh,
      title: 'Reset cached data',
      subtitle: 'Reset banners and recent locations',
      actions: [
        _QAActionButton(
          label: 'Banners',
          onPressed: () async {
            await bannerStore.resetShown();
            showSnackbar('Banners reset successfully');
          },
        ),
        _QAActionButton(
          label: 'Locations',
          onPressed: () async {
            await recentLocationsStore.clear();
            showSnackbar('Recent locations reset successfully');
          },
        ),
        _QAActionButton(
          label: 'Reset PN Cooldown',
          onPressed: () async {
            await ref.read(localDBServicePOD).resetPushNotificationsPromptLastShownAt();
            showSnackbar('Push notifications prompt cooldown reset successfully');
          },
        ),
        _QAActionButton(
          label: 'Reset Marketing Consent Prompt',
          onPressed: () async {
            await ref.read(localDBServicePOD).resetMarketingConsentShown();
            showSnackbar('Marketing consent flag cleared (needs server consent false too)');
          },
        ),
        _QAActionButton(
          label: 'Reset App open count',
          onPressed: () async {
            await ref.read(localDBServicePOD).resetAppOpenCount();
            showSnackbar('App open count reset successfully');
          },
        ),
        _QAActionButton(
          label: 'Reset Onboarding',
          onPressed: () async {
            await ref.read(localDBServicePOD).resetNoneSubsOnboarding();
            showSnackbar('Onboarding flag reset — will show on next launch');
          },
        ),
        _QAActionButton(
          label: 'Reset Residential Edu',
          onPressed: () async {
            await ref.read(residentialEducationStorePOD).reset();
            showSnackbar('Residential education reset — modal shows on 2nd connect again');
          },
        ),
        _QAActionButton(
          label: 'Show Review Prompt',
          onPressed: () => showReviewPromptDialog(context),
        ),
        _QAActionButton(
          label: 'Reset Review Prompt',
          onPressed: () async {
            await ref.read(reviewPromptStorePOD).resetState();
            showSnackbar('Review prompt state reset (counters, cooldown, yearly cap)');
          },
        ),
        _QAActionButton(
          label: 'Reset News Read',
          onPressed: () async {
            await ref.read(newsCenterStorePOD).clearRead();
            showSnackbar('News Center read state cleared — all items unread again');
          },
        ),
        _QAActionButton(
          label: 'Reset Subscription Onboarding',
          onPressed: () async {
            try {
              final subscriptionOnboardingStore = ref.read<SubscriptionOnboardingStore>(
                subscriptionOnboardingStorePOD,
              );
              await subscriptionOnboardingStore.clearShown();
              showSnackbar('Subscription onboarding cleared.');
            } catch (e) {
              showSnackbar('Error clearing subscription onboarding: $e');
            }
          },
        ),
      ],
    );
  }

  Widget _buildClearLocationsAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.delete_outline,
    title: 'Clear cached locations',
    subtitle: 'Delete all VPN locations from database',
    actions: [
      _QAActionButton(
        label: 'Clear',
        onPressed: () async {
          await ref.read(locationsStorePOD).clear();
          showSnackbar('Locations cleared');
        },
      ),
    ],
  );

  Widget _buildFavoriteIpsActions(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.favorite_border,
    title: 'Favourite IPs',
    subtitle: 'Clear the saved list, or add an unroutable IP to test the unavailable state',
    actions: [
      _QAActionButton(
        label: 'Clear all',
        onPressed: () async {
          await ref.read(favoriteIpsStorePOD).clear();
          showSnackbar('Favourite IPs cleared');
        },
      ),
      _QAActionButton(
        label: 'Add invalid',
        onPressed: () async {
          final added = await ref
              .read(favoriteIpsStorePOD)
              .add(
                FavoriteIp(
                  // TEST-NET-1 (RFC 5737): never routable, so connects must fail.
                  ip: '192.0.2.123',
                  countryCode: 'de',
                  countryName: 'Germany',
                  city: 'QA Invalid',
                  ipType: IPType.residential,
                  savedAt: DateTime.now(),
                ),
              );
          showSnackbar(
            added
                ? 'Invalid favourite IP added (192.0.2.123)'
                : 'Not added — already saved or limit reached',
          );
        },
      ),
    ],
  );

  Widget _buildRefreshLocationsAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.refresh,
    title: 'Force refresh locations',
    subtitle: 'Re-fetch datacenter + residential from the API now',
    actions: [
      _QAActionButton(
        label: 'Refresh',
        onPressed: () async {
          await ref.read(locationsStorePOD).refreshAll();
          showSnackbar('Locations refresh triggered');
        },
      ),
    ],
  );

  Widget _buildConnectionLimitAction(BuildContext context, WidgetRef ref) {
    final connectionsLimitStore = ref.read(connectionsLimitStorePOD);

    return _QAActionItem(
      icon: Icons.swap_horiz,
      title: 'VPN connection limit',
      subtitle:
          'Status: ${connectionsLimitStore.connectionLimitReached ? "Reached" : "Not reached"}',
      actions: [
        _QAActionButton(
          label: 'Toggle',
          onPressed: () {
            connectionsLimitStore.connectionLimitReached =
                !connectionsLimitStore.connectionLimitReached;
            showSnackbar(
              'Connection limit: ${connectionsLimitStore.connectionLimitReached ? "reached" : "not reached"}',
            );
          },
        ),
      ],
    );
  }

  Widget _buildGetMarketingConsent(BuildContext context, WidgetRef ref) {
    final userPreferencesStore = ref.read(userPreferencesStorePOD);

    return _QAActionItem(
      icon: Icons.swap_horiz,
      title: 'Get marketing consent',
      subtitle:
          'Status: ${userPreferencesStore.marketingConsent ?? false ? "Consented" : "Not consented"}',
      actions: [
        _QAActionButton(
          label: 'Toggle',
          onPressed: () async {
            final consent = await userPreferencesStore.getMarketingConsent();
            final newConsent = userPreferencesStore.marketingConsent;
            showSnackbar('Marketing consent fetched: $consent, current state: $newConsent');
          },
        ),
      ],
    );
  }

  Widget _buildTunnelStatusAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.network_check,
    title: 'Check tunnel status',
    subtitle: 'Query current tunnel connection status',
    actions: [
      _QAActionButton(
        label: 'Check',
        onPressed: () async {
          final status = await ref.read(vpnStorePOD).checkTunnelStatus();
          showSnackbar('Tunnel status: $status');
        },
      ),
    ],
  );

  /// Kills all tunnel traffic for the chosen window. DNS dies with it, so both
  /// probes fail and the TCP control is what proves the node is at fault.
  ///
  /// While dropped the whole app is offline — Reset cannot get through either,
  /// so the duration has to run out. It expires upstream regardless.
  Widget _buildDropTrafficAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.network_locked,
    title: 'Drop tunnel traffic (testnet)',
    subtitle:
        'Expect: degraded, with controlReachable=true. The app is offline for the whole window, '
        'so pick a duration you are willing to wait out.',
    actions: [
      for (final seconds in kTestTrafficDurations)
        _TestTrafficButton(
          label: _durationLabel(seconds),
          action: 'Drop ${_durationLabel(seconds)}',
          run: (service) => service.drop(durationSeconds: seconds),
        ),
      const _TestTrafficResetButton(),
    ],
  );

  /// Adds per-packet latency in each direction, clearing itself after a minute.
  /// The tunnel stays usable, so Reset works during this one.
  Widget _buildDelayTrafficAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.slow_motion_video,
    title: 'Slow the tunnel (testnet)',
    subtitle:
        'Expect: healthy at 150ms (under the floor) and degraded from 400ms up. That pair is what '
        'exercises the floor/ratio comparison rather than the dead-tunnel path. Above ~1000ms the '
        'probe leg times out and you are back to the dead-tunnel branch.',
    actions: [
      for (final ms in kTestTrafficDelaysMs)
        _TestTrafficButton(
          label: '${ms}ms',
          action: 'Delay ${ms}ms',
          run: (service) => service.delay(delayMs: ms, durationSeconds: 60),
        ),
      const _TestTrafficResetButton(),
    ],
  );

  static String _durationLabel(int seconds) => seconds >= 60 ? '${seconds ~/ 60}m' : '${seconds}s';

  Widget _buildProviderDisappearanceAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.swap_horiz,
    title: 'Swap the provider (testnet)',
    subtitle:
        'Tears down the upstream session. The tunnel is NOT dropped — the backend replaces the '
        'provider and keeps the connection alive, so expect a new exit IP and session_id over MQTT '
        'rather than an outage. It only really drops when nothing can replace it, which is rare. '
        'The new session_id re-arms the once-per-session dialog gate, so use this to see the '
        'degraded dialog again on a tunnel that has already shown it. Not a toggle: each press '
        'swaps again.',
    actions: [
      _TestTrafficButton(
        label: 'Drop provider',
        action: 'Provider swap',
        run: (service) => service.disconnectProvider(),
      ),
    ],
  );

  Widget _buildTunnelHealthCheckAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.health_and_safety_outlined,
    title: 'Run tunnel health check',
    subtitle:
        'Simulates a resume so the check runs now instead of after the background interval. '
        'Needs the tunnelHealthConfig flag enabled in ConfigCat.',
    actions: [
      _QAActionButton(
        label: 'Check now',
        onPressed: () {
          // The production resume entry point, handed a gap long enough to pass
          // the interval gate. Keeps every other gate — including the
          // minBackgroundSeconds <= 0 kill switch — exactly as shipped.
          ref.read(tunnelHealthStorePOD).onReturnedToForeground(const Duration(hours: 1));
          showSnackbar('Health check triggered - watch the logs for the verdict');
        },
      ),
    ],
  );

  /// One-shot faults for a location switch or IP refresh made while connected.
  Widget _buildTunnelSwitchFaultAction(BuildContext context, WidgetRef ref) {
    final vpnStore = ref.read(vpnStorePOD);
    final armed = vpnStore.armedSwitchFault;

    return _QAActionItem(
      icon: Icons.alt_route,
      title: 'Fault the next tunnel switch',
      subtitle:
          'Armed: ${armed?.label ?? "none"}. Used once, by the next location switch or IP refresh '
          'made while connected, and gone after a restart. Needs switchThroughTunnelEnabled on. '
          'Read the outcome in Analytics > Logs, event tunnel_switch.',
      actions: [
        for (final fault in TunnelSwitchFault.values)
          _QAActionButton(
            label: fault.label,
            onPressed: () {
              vpnStore.armSwitchFault(fault);
              showSnackbar('${fault.label} armed. ${fault.expectation}');
            },
          ),
        _QAActionButton(
          label: 'Clear',
          onPressed: () {
            vpnStore.armSwitchFault(null);
            showSnackbar('No fault armed');
          },
        ),
        _QAActionButton(
          label: 'Forget tunnel',
          onPressed: () {
            vpnStore.forgetRunningTunnel();
            showSnackbar(
              'Tunnel forgotten. Expect the next switch to reconnect even on the same gateway '
              '(reason=unknown_tunnel), so the gap can be measured on demand.',
            );
          },
        ),
      ],
    );
  }

  Widget _buildFetchConfigAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.vpn_key_outlined,
    title: 'Fetch VPN config',
    subtitle: 'Pick protocol, IP type and an optional location, then copy the config',
    actions: [
      _QAActionButton(
        label: 'Build & fetch…',
        onPressed: () async {
          final choice = await showDialog<_FetchConfigChoice>(
            context: context,
            builder: (_) => const _FetchConfigDialog(),
          );
          if (choice != null && context.mounted) {
            await _fetchAndCopyConfig(choice, ref);
          }
        },
      ),
    ],
  );

  Future<void> _fetchAndCopyConfig(_FetchConfigChoice choice, WidgetRef ref) async {
    final repository = switch (choice.protocol) {
      _FetchProtocol.wireguard => ref.read(wireguardRepositoryPOD) as VpnRepository,
      _FetchProtocol.openvpn => ref.read(openVpnRepositoryPOD),
      _FetchProtocol.vless => ref.read(vlessRepositoryPOD),
    };
    final label = choice.protocol.label;
    try {
      final config = await repository.fetchVpnConfig(
        countryOriginate: null,
        country: choice.country,
        city: choice.city,
        ipType: choice.ipType.key.isEmpty ? null : choice.ipType.key,
        userIntent: null,
        cluster: null,
        resetConnection: false,
        dnsAddress: ref.read(dnsStorePOD).dnsAddress,
      );
      await Clipboard.setData(ClipboardData(text: config.config));
      final sizeKb = (config.config.length / 1024).toStringAsFixed(1);
      final exitIp = config.exitIp == null ? '' : ' — exit IP ${config.exitIp}';
      showSnackbar('$label config copied ($sizeKb KB)$exitIp', type: SnackbarType.success);
    } catch (e) {
      showSnackbar('Failed to fetch $label config: $e');
    }
  }

  Widget _buildInvalidLocationsAction(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.add_location_alt_outlined,
    title: 'Insert invalid locations',
    subtitle: 'Add test locations for testing unavailable connections',
    actions: [
      _QAActionButton(
        label: 'Insert',
        onPressed: ref.read(locationsStorePOD).insertInvalidLocations,
      ),
    ],
  );

  Widget _buildSubscriptionActions(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.science_outlined,
    title: 'Subscription testing',
    subtitle: 'Mock subscription states and offers',
    actions: [
      _QAActionButton(
        label: 'Fail',
        onPressed: () async {
          ref.read(subscriptionStorePOD).mockSubscriptionFailureStatus();
          showSnackbar('Subscription set to failed');
        },
      ),
      _QAActionButton(
        label: 'Fail config',
        onPressed: () async {
          ref.read(subscriptionConfigStorePOD).mockFailureStatus();
          showSnackbar('Subscription config set to failed');
        },
      ),
      _QAActionButton(
        label: 'Mock Offer',
        onPressed: () async {
          await ref.read(subscriptionLimitedTimeOfferStorePOD).mockOffer();
          showSnackbar('Limited time offer created');
        },
      ),
    ],
  );

  Widget _buildAuthActions(BuildContext context, WidgetRef ref) => _QAActionItem(
    icon: Icons.key_off,
    title: 'Invalidate access token',
    subtitle: 'Test token refresh mechanism',
    actions: [
      _QAActionButton(
        label: 'Invalidate',
        onPressed: () async {
          await ref.read(authSessionStorePOD).invalidateAccessToken();
          showSnackbar('Access token invalidated');
        },
      ),
    ],
  );

  Widget _buildAnalyticsActions(BuildContext context) => _QAActionItem(
    icon: Icons.bug_report_outlined,
    title: 'Analytics inspection',
    subtitle: 'View logs and user properties',
    actions: [
      _QAActionButton(label: 'Logs', onPressed: () => AnalyticsLoggerOverlay.show(context)),
      _QAActionButton(
        label: 'Properties',
        onPressed: () => AnalyticsUserPropertiesOverlay.show(context),
      ),
    ],
  );

  Widget _buildSnackbarTestActions() => _QAActionItem(
    icon: Icons.notifications_active,
    title: 'Test snackbars',
    subtitle: 'Show all snackbar type variants',
    actions: [
      _QAActionButton(
        label: 'Info',
        onPressed: () => showSnackbar('Info snackbar message', type: SnackbarType.info),
      ),
      _QAActionButton(
        label: 'Brand',
        onPressed: () => showSnackbar('Brand snackbar message', type: SnackbarType.brand),
      ),
      _QAActionButton(
        label: 'Success',
        onPressed: () => showSnackbar('Success snackbar message', type: SnackbarType.success),
      ),
      _QAActionButton(
        label: 'Warning',
        onPressed: () => showSnackbar('Warning snackbar message', type: SnackbarType.warning),
      ),
      _QAActionButton(label: 'Error', onPressed: () => showSnackbar('Error snackbar message')),
      _QAActionButton(
        label: 'With Action',
        onPressed: () => showSnackbar(
          'Snackbar with action button',
          type: SnackbarType.info,
          action: IconButton(
            icon: const Icon(Icons.close, size: 16),
            onPressed: () => showSnackbar('Action tapped', type: SnackbarType.success),
          ),
        ),
      ),
    ],
  );

  Widget _buildDialogTestActions(BuildContext context, WidgetRef ref) => Column(
    children: [
      _QAActionItem(
        icon: Icons.check,
        title: 'Test dialogs',
        subtitle: 'Show various app dialogs for testing',
        actions: [
          _QAActionButton(
            label: 'Marketing Consent',
            onPressed: () => showMarketingConsentDialog(context),
          ),
          _QAActionButton(label: 'Device Limit', onPressed: () => showDeviceLimitDialog(context)),
          _QAActionButton(label: 'Onboarding', onPressed: () => showOnboardingDialog(context)),
          _QAActionButton(
            label: 'Push Notifications',
            onPressed: () => showPushNotificationsPermissionDialog(context),
          ),
          _QAActionButton(
            label: 'Subscription upgrade modal',
            onPressed: () => showSubscriptionUpgradeModalPage(context),
          ),
          _QAActionButton(label: 'Review Prompt', onPressed: () => showReviewPromptDialog(context)),
          _QAActionButton(
            label: 'Residential Edu Modal',
            onPressed: () => showResidentialEducationModal(context),
          ),
          const _ResidentialTooltipQAButton(),
          _QAActionButton(
            label: 'No Mail App',
            onPressed: () => shownConfirmationDialog(
              context,
              type: AlertModalType.info,
              title: S.current.openEmailApp,
              supportingText: S.current.noEmailApp,
              showCancel: false,
              confirmText: S.current.goBackButton,
              onConfirm: () {},
            ),
          ),
          _QAActionButton(
            label: 'UDP Blocked',
            onPressed: () {
              final store = ref.read(udpBlockedSuggestionStorePOD);
              if (!store.isOpenVpnAvailable) {
                showSnackbar(
                  'Suppressed: isProtocolPickerAvailable is off or the session is '
                  'unauthenticated, so OpenVPN is not offered.',
                  type: SnackbarType.info,
                );
                return;
              }
              // Goes through the real notice so the reaction, dialog, protocol
              // switch and reconnect all run as they would in the field.
              store.onUdpBlocked('QA toolbox');
            },
          ),
          _QAActionButton(
            label: 'Subscription Onboarding',
            onPressed: () => ref
                .read<SubscriptionOnboardingStore>(subscriptionOnboardingStorePOD)
                .showSubscriptionOnboarding(),
          ),
        ],
      ),
    ],
  );

  Widget _buildOpenVPNLogsAction(BuildContext context) => _QAActionItem(
    icon: Icons.description_outlined,
    title: 'Show OpenVPN logs',
    subtitle: 'View recent OpenVPN connection logs',
    actions: [_QAActionButton(label: 'Show Logs', onPressed: () => _showOpenVPNLogs(context))],
  );

  Future<void> _showOpenVPNLogs(BuildContext context) async {
    try {
      final localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData == null) {
        showSnackbar('LOCALAPPDATA environment variable not found');
        return;
      }

      final possiblePaths = [
        '$localAppData\\OpenVPNDart\\config\\openvpn.log',
        '$localAppData\\OpenVPNDart\\openvpn.log',
        '$localAppData\\Temp\\openvpn.log',
        r'C:\ProgramData\OpenVPNDart\config\openvpn.log',
        r'C:\Program Files\OpenVPN\log\openvpn.log',
      ];

      File? foundLogFile;
      String? foundPath;

      debugPrint('===== Searching for OpenVPN log files =====');
      for (final path in possiblePaths) {
        final file = File(path);
        debugPrint('Checking: $path - ${file.existsSync() ? "FOUND" : "not found"}');
        if (file.existsSync()) {
          foundLogFile = file;
          foundPath = path;
          break;
        }
      }

      final configDir = Directory('$localAppData\\OpenVPNDart\\config');
      debugPrint('Config directory exists: ${configDir.existsSync()} at ${configDir.path}');
      if (configDir.existsSync()) {
        debugPrint('Config directory contents:');
        final files = configDir.listSync();
        for (final file in files) {
          debugPrint('  - ${file.path}');
        }
      }

      if (foundLogFile != null && foundPath != null) {
        final allLines = await foundLogFile.readAsLines();
        final lastLines = allLines.length > 300
            ? allLines.sublist(allLines.length - 300)
            : allLines;
        final logs = lastLines.join('\n');

        debugPrint(
          '===== OpenVPN Logs (last ${lastLines.length} lines from $foundPath) =====\n$logs\n===== End Logs =====',
        );

        final logPreview = logs.length > 200 ? '...${logs.substring(logs.length - 200)}' : logs;

        showSnackbar(
          'Log preview (from ${foundPath.split(r'\').last}):\n$logPreview',
          action: IconButton(
            icon: const Icon(Icons.copy, size: 16),
            onPressed: () => Clipboard.setData(ClipboardData(text: logs))
                .then((value) => showSnackbar(S.current.linkCopied, type: SnackbarType.success)),
          ),
        );
      } else {
        final pathsList = possiblePaths.map((p) => '  • $p').join('\n');
        showSnackbar(
          'Log file not found. Checked:\n$pathsList\n\nCheck debug console for details.',
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Show Logs Error: $e\nStack trace: $stackTrace');
      showSnackbar('Error reading log file: $e');
    }
  }
}

enum _FetchProtocol {
  wireguard('WireGuard'),
  openvpn('OpenVPN'),
  vless('VLESS');

  const _FetchProtocol(this.label);

  final String label;
}

extension on TunnelSwitchFault {
  String get label => switch (this) {
    TunnelSwitchFault.noAnswer => 'No answer',
    TunnelSwitchFault.censored => 'Censored',
    TunnelSwitchFault.dropTunnel => 'Drop tunnel',
    TunnelSwitchFault.failAfterAnswer => 'Fail after answer',
    TunnelSwitchFault.connectHangs => 'Connect hangs',
  };

  String get expectation => switch (this) {
    TunnelSwitchFault.noAnswer =>
      'Expect the tunnel to close, a second request, then a connect (path=fallback).',
    TunnelSwitchFault.censored =>
      'Expect the same as No answer: the 451 is taken for a block (path=fallback).',
    TunnelSwitchFault.dropTunnel =>
      'Expect a reconnect. On the same gateway the event reads reason=tunnel_dropped.',
    TunnelSwitchFault.failAfterAnswer =>
      'Expect to end disconnected with an error, and the new location still selected.',
    TunnelSwitchFault.connectHangs =>
      'The tunnel was forgotten too, so the next switch reconnects. Expect an error, and the VPN '
          'not to come up afterwards.',
  };
}

class _FetchConfigChoice {
  const _FetchConfigChoice({
    required this.protocol,
    required this.ipType,
    required this.country,
    required this.city,
  });

  final _FetchProtocol protocol;
  final IPType ipType;
  final String? country;
  final String? city;
}

class _FetchConfigDialog extends StatefulWidget {
  const _FetchConfigDialog();

  @override
  State<_FetchConfigDialog> createState() => _FetchConfigDialogState();
}

class _FetchConfigDialogState extends State<_FetchConfigDialog> {
  _FetchProtocol _protocol = _FetchProtocol.wireguard;
  IPType _ipType = IPType.datacenter;
  final _countryController = TextEditingController();
  final _cityController = TextEditingController();

  @override
  void dispose() {
    _countryController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  String? _trimmedOrNull(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Fetch VPN config'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Protocol'),
          const SizedBox(height: 8),
          SegmentedButton<_FetchProtocol>(
            showSelectedIcon: false,
            segments: [
              for (final protocol in _FetchProtocol.values)
                ButtonSegment(value: protocol, label: Text(protocol.label)),
            ],
            selected: {_protocol},
            onSelectionChanged: (selection) => setState(() => _protocol = selection.first),
          ),
          const SizedBox(height: 16),
          const Text('IP type'),
          const SizedBox(height: 8),
          SegmentedButton<IPType>(
            segments: const [
              ButtonSegment(value: IPType.datacenter, label: Text('Data center')),
              ButtonSegment(value: IPType.residential, label: Text('Residential')),
            ],
            selected: {_ipType},
            onSelectionChanged: (selection) => setState(() => _ipType = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _countryController,
            decoration: const InputDecoration(
              labelText: 'Country code (optional)',
              hintText: 'e.g. US',
            ),
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _cityController,
            decoration: const InputDecoration(
              labelText: 'City (optional)',
              hintText: 'e.g. New York',
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
      TextButton(
        onPressed: () => Navigator.of(context).pop(
          _FetchConfigChoice(
            protocol: _protocol,
            ipType: _ipType,
            country: _trimmedOrNull(_countryController)?.toUpperCase(),
            city: _trimmedOrNull(_cityController),
          ),
        ),
        child: const Text('Fetch & copy'),
      ),
    ],
  );
}

class _ExpandableSection extends HookWidget {
  const _ExpandableSection({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isExpanded = useState(false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => isExpanded.value = !isExpanded.value,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                AnimatedRotation(
                  turns: isExpanded.value ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Column(children: children),
          crossFadeState: isExpanded.value ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
        Divider(height: 1, thickness: 1, color: Colors.grey[300]),
      ],
    );
  }
}

class _QAActionItem extends StatelessWidget {
  const _QAActionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actions,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: Colors.grey[700]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: actions,
          ),
        ),
      ],
    ),
  );
}

class _QAActionButton extends StatelessWidget {
  const _QAActionButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => _QAButtonChrome(label: label, onTap: onPressed);
}

/// Textbox + submit that drives the same `navigateToUrl` path a push
/// notification uses, so QA can replay arbitrary deep links (e.g.
/// `main/news-center?id=321`). Submit repeatedly with different values to test
/// multiple links.
class _DeepLinkTester extends HookConsumerWidget {
  const _DeepLinkTester();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController(text: '/main/news-center?id=');

    void submit() {
      final url = controller.text.trim();
      if (url.isEmpty) {
        return;
      }
      final authSession = ref.read(authSessionStorePOD);
      Beamer.of(context).navigateToUrl(
        url: url,
        context: context,
        isAuthenticated: authSession.isAuthenticated,
        accessToken: authSession.accessToken,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Simulate a notification deep link',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 2),
          Text(
            'Routes through the same handler as a real push notification',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  autocorrect: false,
                  onSubmitted: (_) => submit(),
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'main/news-center?id=321',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _QAButtonChrome(label: 'Go', onTap: submit),
            ],
          ),
        ],
      ),
    );
  }
}

/// QA trigger for the residential reminder/tooltip popover, anchored to itself
/// so [showInfoPopover]'s positioning + tail can be exercised.
class _ResidentialTooltipQAButton extends HookWidget {
  const _ResidentialTooltipQAButton();

  @override
  Widget build(BuildContext context) {
    final anchorKey = useMemoized(GlobalKey.new);
    return _QAButtonChrome(
      key: anchorKey,
      label: 'Residential Tooltip',
      onTap: () => showInfoPopover(
        context: context,
        anchorKey: anchorKey,
        title: S.current.ipTypeResidentialTooltipTitle,
        body: S.current.ipTypeResidentialTooltipBody,
        actionLabel: S.current.residentialEducationGotIt,
      ),
    );
  }
}

/// Shared visual chrome for QA action buttons.
class _QAButtonChrome extends StatelessWidget {
  const _QAButtonChrome({required this.label, required this.onTap, this.busy = false, super.key});
  final String label;
  final VoidCallback onTap;

  /// Swaps the label for a spinner and refuses taps. Sized to the label so the
  /// button does not resize mid-action and shift the row under the cursor.
  final bool busy;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: busy ? null : onTap,
    borderRadius: BorderRadius.circular(6),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.brand.shade300,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Palette.brand),
      ),
      child: Opacity(
        opacity: busy ? 0.6 : 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: busy ? 0 : 1,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Palette.white,
                ),
              ),
            ),
            if (busy)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2, color: Palette.white),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Reset appears under both condition groups; one widget so they cannot drift.
class _TestTrafficResetButton extends StatelessWidget {
  const _TestTrafficResetButton();

  @override
  Widget build(BuildContext context) =>
      _TestTrafficButton(label: 'Reset', action: 'Reset', run: (service) => service.reset());
}

/// A test-traffic action that owns its own in-flight state, so the spinner
/// lands on the button the tester pressed rather than on the whole group.
class _TestTrafficButton extends HookConsumerWidget {
  const _TestTrafficButton({required this.label, required this.action, required this.run});

  final String label;

  /// Names the action in the snackbar, e.g. "Drop 60s".
  final String action;

  final Future<TestTrafficOutcome> Function(TestTrafficService service) run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = useState(false);

    return _QAButtonChrome(
      label: label,
      busy: busy.value,
      onTap: () async {
        busy.value = true;
        try {
          final outcome = await run(ref.read(testTrafficServicePOD));
          // Unconfirmed is genuinely unknown: the ack window can elapse before
          // the request lands, so saying "applied" would invite QA to validate
          // a scenario that never started. Report the uncertainty instead.
          final unconfirmed = outcome == TestTrafficOutcome.unconfirmed;
          showSnackbar(
            unconfirmed
                ? '$action sent, no reply yet. Expected if the tunnel is down - '
                      'check the symptom before trusting it.'
                : '$action done.',
            type: unconfirmed ? SnackbarType.warning : SnackbarType.success,
          );
        } catch (e) {
          showSnackbar(describeTestTrafficError(e));
        } finally {
          // The sheet can be closed mid-request; writing to a disposed
          // ValueNotifier throws.
          if (context.mounted) {
            busy.value = false;
          }
        }
      },
    );
  }
}
