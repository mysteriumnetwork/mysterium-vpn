import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

// The supported-locale set is `supportedLocales` (lib/l10n/arb_locale.dart),
// derived from `S.delegate.supportedLocales` — the single source of truth.
const kFallbackLocale = Locale('en');

const String ksemiAnnualPlan = 'plan_6_months';

const String kPopularPlan = ksemiAnnualPlan;

//scaffold messenger key used globally
final GlobalKey<ScaffoldMessengerState> snackbarKey = GlobalKey<ScaffoldMessengerState>();

const privacyPolicyUrl = 'https://www.mysteriumvpn.com/privacy-policy-vpn';
const termsOfServiceUrl = 'https://www.mysteriumvpn.com/terms-conditions-vpn';
const windowsGithubDownloadLink =
    'https://github.com/mysteriumnetwork/mysterium-vpn-release/releases/latest/download/MysteriumVPN.msix';
const String androidBundleId = 'mysteriumvpn';
const String testAndroidBundleId = 'mysteriumtest';
const String iosBundleId = 'com.mysteriumvpn.tun';
const String iosTestBundleId = 'com.mysteriumvpn.test.tun';
const String win32ServiceName = 'MysteriumVPN_Wireguard';

// app ids
const appStoreId = '6446624307';
const appStoreIdMacOS = '6446624307';
const androidAppBundleId = 'com.mysteriumvpn.android';

//DNS Addresses
const malwareContentBlockerDomainAddress = '1.1.1.2';
const notSafeContentBlockerDomainAddress = '1.1.1.3';

// wold bounds
final kWorldBounds = LatLngBounds(
  const LatLng(-90, -180), // SW
  const LatLng(90, 180),
);
const kCancelReasonOther = 'cancelOther';
const vpnConnectionTimeoutSeconds = 15;
