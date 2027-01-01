enum DiagnosticSection { network, vpn, app }

/// What the diagnostics page looks at, in the order it lists them.
enum DiagnosticCheck {
  internet(DiagnosticSection.network),
  dns(DiagnosticSection.network),
  udp(DiagnosticSection.network),
  api(DiagnosticSection.network),
  liveUpdates(DiagnosticSection.network),
  tunnel(DiagnosticSection.vpn),
  otherVpn(DiagnosticSection.vpn),
  vpnPermission(DiagnosticSection.vpn),
  account(DiagnosticSection.app),
  subscription(DiagnosticSection.app),
  appVersion(DiagnosticSection.app),
  notifications(DiagnosticSection.app),
  clock(DiagnosticSection.app);

  const DiagnosticCheck(this.section);

  final DiagnosticSection section;
}

/// Ordered from best to worst. [info] is neither good nor bad, such as a VPN that is off.
enum DiagnosticStatus { passed, info, warning, failed }

/// What a check found; the view picks the words.
enum DiagnosticFinding {
  notChecked(DiagnosticStatus.info),

  internetUp(DiagnosticStatus.passed),
  internetDown(DiagnosticStatus.failed),

  dnsUp(DiagnosticStatus.passed),
  dnsDown(DiagnosticStatus.failed),

  udpUp(DiagnosticStatus.passed),

  /// Blocked while WireGuard is picked, which runs over it.
  udpBlocked(DiagnosticStatus.failed),
  udpBlockedUnused(DiagnosticStatus.warning),

  apiUp(DiagnosticStatus.passed),
  apiUnreachable(DiagnosticStatus.failed),

  /// Reached, but it answered with an error.
  apiError(DiagnosticStatus.failed),

  liveUpdatesUp(DiagnosticStatus.passed),
  liveUpdatesDown(DiagnosticStatus.warning),

  tunnelUp(DiagnosticStatus.passed),
  tunnelOff(DiagnosticStatus.info),
  tunnelNoTraffic(DiagnosticStatus.failed),

  /// Traffic seems to leave from the device's own address although the VPN is on.
  tunnelBypassed(DiagnosticStatus.warning),

  otherVpnOn(DiagnosticStatus.warning),

  vpnPermissionGranted(DiagnosticStatus.passed),
  vpnPermissionMissing(DiagnosticStatus.warning),

  signedIn(DiagnosticStatus.passed),
  signedOut(DiagnosticStatus.warning),

  subscriptionActive(DiagnosticStatus.passed),
  subscriptionPaused(DiagnosticStatus.warning),
  subscriptionMissing(DiagnosticStatus.warning),

  appVersionLatest(DiagnosticStatus.passed),
  appVersionOutdated(DiagnosticStatus.warning),

  notificationsOn(DiagnosticStatus.passed),
  notificationsOff(DiagnosticStatus.info),

  clockRight(DiagnosticStatus.passed),
  clockWrong(DiagnosticStatus.warning);

  const DiagnosticFinding(this.status);

  final DiagnosticStatus status;
}
