import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/settings/settings_action_button.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

const _iconSize = 20.0;

/// Shows how the app and what it depends on are doing, and hands that over to support.
class DiagnosticsView extends ConsumerStatefulWidget {
  const DiagnosticsView({super.key});

  @override
  ConsumerState<DiagnosticsView> createState() => _DiagnosticsViewState();
}

class _DiagnosticsViewState extends ConsumerState<DiagnosticsView> {
  @override
  void initState() {
    super.initState();
    // Again for a new store, as after a logout.
    ref.listenManual(
      diagnosticsStorePOD,
      // After the build: the run changes what this page observes.
      (_, store) => unawaited(Future.microtask(store.run)),
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(diagnosticsStorePOD);
    final theme = Theme.of(context);
    final isDesktop = ScreenType.of(context) >= ScreenType.tablet;

    return Padding(
      padding: isDesktop
          ? EdgeInsets.fromLTRB(theme.spacing.xl3, 0, theme.spacing.xl3, theme.spacing.xl3)
          : EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Summary(store: store),
          for (final section in DiagnosticSection.values) _Section(section: section, store: store),
          SizedBox(height: theme.spacing.xl2),
          _SupportActions(store: store),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.store});

  final DiagnosticsStore store;

  @override
  Widget build(BuildContext context) => Observer(
    builder: (context) {
      final theme = Theme.of(context);
      final isRunning = store.isRunning;
      // Flush with the rows below, which have no card of their own there.
      final isDesktop = ScreenType.of(context) >= ScreenType.tablet;

      return GroupedCardShell(
        position: SettingsCardPosition.single,
        transparent: isDesktop,
        minHeight: 56,
        padding: isDesktop
            ? EdgeInsets.symmetric(vertical: theme.spacing.md)
            : EdgeInsets.all(theme.spacing.md),
        child: Row(
          spacing: theme.spacing.md,
          children: [
            if (isRunning)
              const LoadingIndicator(size: _iconSize)
            else
              _StatusIcon(status: store.status),
            Expanded(
              child: Text(
                isRunning
                    ? S.current.diagnosticsRunning
                    : store.status == DiagnosticStatus.passed
                    ? S.current.diagnosticsAllGood
                    : S.current.diagnosticsIssuesFound,
                style: theme.textStyles.textMd.semibold.copyWith(color: theme.palette.textPrimary),
              ),
            ),
            SettingsActionButton(
              onPressed: isRunning ? null : store.run,
              child: Text(S.current.diagnosticsRunAgainBtn),
            ),
          ],
        ),
      );
    },
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.section, required this.store});

  final DiagnosticSection section;
  final DiagnosticsStore store;

  @override
  Widget build(BuildContext context) => Observer(
    builder: (context) {
      final theme = Theme.of(context);
      final checks = store.checks.where((it) => it.section == section).toList();
      if (checks.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(top: theme.spacing.xl2, bottom: theme.spacing.sm),
            child: Text(switch (section) {
              DiagnosticSection.network => S.current.diagnosticsNetworkSection,
              DiagnosticSection.vpn => S.current.diagnosticsVpnSection,
              DiagnosticSection.app => S.current.diagnosticsAppSection,
            }, style: theme.textStyles.textMd.regular.copyWith(color: theme.palette.textTertiary)),
          ),
          for (final (index, check) in checks.indexed)
            _CheckRow(
              check: check,
              result: store.resultOf(check),
              position: switch ((index == 0, index == checks.length - 1)) {
                (true, true) => SettingsCardPosition.single,
                (true, false) => SettingsCardPosition.top,
                (false, true) => SettingsCardPosition.bottom,
                (false, false) => SettingsCardPosition.middle,
              },
            ),
        ],
      );
    },
  );
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.result, required this.position});

  final DiagnosticCheck check;
  final DiagnosticResult? result;
  final SettingsCardPosition position;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = this.result;
    final latency = result?.latency;

    return SettingsCard(
      title: diagnosticCheckLabel(check),
      // Not `subtitle`, which cuts the advice off after one line.
      subtitleWidget: result == null
          ? null
          : Text(
              diagnosticFindingMessage(result.finding),
              style: theme.textStyles.textXs.regular.copyWith(color: theme.palette.textTertiary),
            ),
      position: position,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: theme.spacing.s,
        children: [
          if (latency != null)
            Text(
              S.current.diagnosticsLatency(latency.inMilliseconds),
              style: theme.textStyles.textXs.regular.copyWith(color: theme.palette.textTertiary),
            ),
          if (result?.finding == DiagnosticFinding.appVersionOutdated)
            SettingsActionButton(onPressed: openAppUpdateSource, child: Text(S.current.updateBtn)),
          if (result == null)
            const LoadingIndicator(size: _iconSize)
          else
            _StatusIcon(status: result.status),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final DiagnosticStatus status;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).palette;
    final (icon, color) = switch (status) {
      DiagnosticStatus.passed => (UntitledUI.check_circle, palette.iconSuccessPrimary),
      DiagnosticStatus.info => (UntitledUI.info_circle, palette.iconTertiary),
      DiagnosticStatus.warning => (UntitledUI.alert_triangle, palette.iconWarningPrimary),
      DiagnosticStatus.failed => (UntitledUI.x_circle, palette.iconErrorPrimary),
    };
    return Icon(icon, size: _iconSize, color: color);
  }
}

class _SupportActions extends ConsumerWidget {
  const _SupportActions({required this.store});

  final DiagnosticsStore store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Observer(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: theme.spacing.ms,
        children: [
          ButtonPrimary(
            onPressed: store.isRunning
                ? null
                : () async {
                    await _copyReport();
                    if (context.mounted) {
                      handleOnSupportPage(
                        context: context,
                        analyticsStore: ref.read(analyticsStorePOD),
                      );
                    }
                  },
            child: Text(S.current.diagnosticsContactSupportBtn),
          ),
          ButtonSecondary(
            onPressed: store.isRunning ? null : _copyReport,
            child: Text(S.current.diagnosticsCopyReportBtn),
          ),
          Text(
            S.current.diagnosticsReportNote,
            textAlign: TextAlign.center,
            style: theme.textStyles.textXs.regular.copyWith(color: theme.palette.textTertiary),
          ),
        ],
      ),
    );
  }

  Future<void> _copyReport() async {
    await Clipboard.setData(ClipboardData(text: store.report()));
    store.onReportCopied();
    showSnackbar(S.current.diagnosticsReportCopied, type: SnackbarType.success);
  }
}

@visibleForTesting
String diagnosticCheckLabel(DiagnosticCheck check) => switch (check) {
  DiagnosticCheck.internet => S.current.diagnosticsInternet,
  DiagnosticCheck.dns => S.current.diagnosticsDns,
  DiagnosticCheck.udp => S.current.diagnosticsUdp,
  DiagnosticCheck.api => S.current.diagnosticsApi,
  DiagnosticCheck.liveUpdates => S.current.diagnosticsLiveUpdates,
  DiagnosticCheck.tunnel => S.current.diagnosticsTunnel,
  DiagnosticCheck.otherVpn => S.current.diagnosticsOtherVpn,
  DiagnosticCheck.vpnPermission => S.current.diagnosticsVpnPermission,
  DiagnosticCheck.account => S.current.account,
  DiagnosticCheck.subscription => S.current.subscripton,
  DiagnosticCheck.appVersion => S.current.diagnosticsAppVersion,
  DiagnosticCheck.notifications => S.current.pushNotificationsSetting,
  DiagnosticCheck.clock => S.current.diagnosticsClock,
};

@visibleForTesting
String diagnosticFindingMessage(DiagnosticFinding finding) => switch (finding) {
  DiagnosticFinding.notChecked => S.current.diagnosticsNotChecked,
  DiagnosticFinding.internetUp ||
  DiagnosticFinding.dnsUp ||
  DiagnosticFinding.udpUp ||
  DiagnosticFinding.apiUp ||
  DiagnosticFinding.liveUpdatesUp => S.current.diagnosticsWorking,
  DiagnosticFinding.internetDown => S.current.diagnosticsInternetDown,
  DiagnosticFinding.dnsDown => S.current.diagnosticsDnsDown,
  DiagnosticFinding.udpBlocked => S.current.diagnosticsUdpBlocked,
  DiagnosticFinding.udpBlockedUnused => S.current.diagnosticsUdpBlockedUnused,
  DiagnosticFinding.apiUnreachable => S.current.diagnosticsApiUnreachable,
  DiagnosticFinding.apiError => S.current.diagnosticsApiError,
  DiagnosticFinding.liveUpdatesDown => S.current.diagnosticsLiveUpdatesDown,
  DiagnosticFinding.tunnelUp => S.current.connected,
  DiagnosticFinding.tunnelOff => S.current.diagnosticsTunnelOff,
  DiagnosticFinding.tunnelNoTraffic => S.current.diagnosticsTunnelNoTraffic,
  DiagnosticFinding.tunnelBypassed => S.current.diagnosticsTunnelBypassed,
  DiagnosticFinding.otherVpnOn => S.current.diagnosticsOtherVpnOn,
  DiagnosticFinding.vpnPermissionGranted ||
  DiagnosticFinding.notificationsOn => S.current.diagnosticsAllowed,
  DiagnosticFinding.vpnPermissionMissing => S.current.diagnosticsVpnPermissionMissing,
  DiagnosticFinding.notificationsOff => S.current.diagnosticsNotificationsOff,
  DiagnosticFinding.signedIn => S.current.diagnosticsSignedIn,
  DiagnosticFinding.signedOut => S.current.diagnosticsSignedOut,
  DiagnosticFinding.subscriptionActive => S.current.diagnosticsSubscriptionActive,
  DiagnosticFinding.subscriptionPaused => S.current.paused,
  DiagnosticFinding.subscriptionMissing => S.current.noActiveSubsDesc,
  DiagnosticFinding.appVersionLatest => S.current.diagnosticsAppVersionLatest(
    Env.buildInfo.buildVersion,
  ),
  DiagnosticFinding.appVersionOutdated => S.current.diagnosticsAppVersionOutdated(
    Env.buildInfo.buildVersion,
  ),
  DiagnosticFinding.clockRight => S.current.diagnosticsClockRight,
  DiagnosticFinding.clockWrong => S.current.diagnosticsClockWrong,
};
