import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/router/route_delegate.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/components/dialogs/dialogs.dart';
import 'package:mysterium_vpn/entrypoints/app_initializer.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/pages/static/splash_page.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:openvpn_dart/openvpn_dart.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:talker/talker.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:url_protocol/url_protocol.dart';
import 'package:wireguard_dart/wireguard_dart.dart';

final _appStartupPOD = FutureProvider<void>((ref) async {
  final logger = ref.read(loggerPOD)..log('App startup initiated');
  await Future.wait([
    ref.read(deferredInitFuturePOD),
    _initRemoteConfig(ref, logger).timeout(
      const Duration(seconds: 10),
      onTimeout: () => logger.log('Remote config init timed out'),
    ),
    _initLatLngStore(ref, logger).timeout(
      const Duration(seconds: 10),
      onTimeout: () => logger.log('LatLng store init timed out'),
    ),
    _initOtherConfigCatStores(ref, logger).timeout(
      const Duration(seconds: 10),
      onTimeout: () => logger.log('ConfigCat stores init timed out'),
    ),
    if (Platform.isWindows) _initWindows(ref),
  ]);

  // Construct pushNotificationsStorePOD here rather than in MyApp.build: its
  // repository.init() touches Firebase Messaging, which is only ready after
  // deferredInitFuturePOD resolves. notifierRegistrationStorePOD is read right
  // after so its auth reaction is live from startup — that reaction is what
  // registers an already-authenticated user's device in the background.
  ref
    ..read(smartRefreshStorePOD)
    ..read(realIPInfoStorePOD)
    ..read(pushNotificationsStorePOD)
    ..read(notifierRegistrationStorePOD)
    ..read(tunnelHealthStorePOD);

  // Start MQTT here — after the Future.wait above, remote config is loaded so
  // `mqttExperiment` holds its real value (not the default false). Not awaited:
  // connecting must not gate app startup. The store then follows the app
  // lifecycle, so a backgrounded app isn't left auto-reconnecting.
  unawaited(ref.read(mqttConnectionStorePOD).init());
  // After remote config too, so its kill switch and interval apply. Never awaited.
  unawaited(ref.read(domainDiscoveryPOD).warmBrowserHosts());

  ref.read(loggerPOD).log('App fully initialized — ${Env.flavor.name} / ${Env.baseUrl}');
});

Future<void> _initRemoteConfig(Ref ref, Talker talker) async {
  try {
    final configCatUserStore = ref.read(configCatUserStorePOD);
    final remoteConfigStore = ref.read(remoteConfigStorePOD);
    final configCatUser = await configCatUserStore.future;
    await remoteConfigStore.setUser(configCatUser);
    await remoteConfigStore.configFuture;
  } catch (e) {
    talker.log('Remote config init error (non-fatal): $e');
  }
}

Future<void> _initOtherConfigCatStores(Ref ref, Talker logger) async {
  try {
    final configCatUserStore = ref.read(configCatUserStorePOD);
    final configCatUser = await configCatUserStore.future;
    await ref.read(abTestingStorePOD).setUser(configCatUser);
  } catch (e) {
    logger.log('ConfigCat stores init error (non-fatal): $e');
  }
}

Future<void> _initLatLngStore(Ref ref, Talker logger) async {
  try {
    final latLngStore = ref.read(latLngStorePOD);
    await latLngStore.countryCoordinatesFuture;
  } catch (e) {
    logger.log('LatLng store init error (non-fatal): $e');
  }
}

Future<void> _initWindows(Ref ref) async {
  try {
    await Future.wait([_nativeWindowsInit(), _setupTrayIcon(ref)]);
    registerProtocolHandler(Env.appCustomSchemeUrl);
  } catch (e, stackTrace) {
    debugPrint('Windows init error (non-fatal): $e');
    await Sentry.captureException(e, stackTrace: stackTrace);
  }
}

Future<void> _nativeWindowsInit() async {
  final token = RootIsolateToken.instance!;
  await Future.wait([
    Isolate.spawn<List<Object>>(_wireguardInitBackground, <Object>[token]),
    Isolate.spawn<List<Object>>(_openvpnInitBackground, <Object>[token]),
  ]);
}

Future<void> _wireguardInitBackground(List<Object> args) async {
  BackgroundIsolateBinaryMessenger.ensureInitialized(args[0] as RootIsolateToken);
  try {
    await WireguardDart().nativeInit();
  } catch (e) {
    debugPrint('WireGuard native init error: $e');
  }
}

Future<void> _openvpnInitBackground(List<Object> args) async {
  BackgroundIsolateBinaryMessenger.ensureInitialized(args[0] as RootIsolateToken);
  try {
    await OpenVPNDart().ensureTapDriver();
  } catch (e) {
    debugPrint('OpenVPN native init error: $e');
  }
}

// Held for the app's lifetime: a collected TrayIcon drops the icon from the tray.
TrayIcon? _trayIcon;

Future<void> _setupTrayIcon(Ref ref) async {
  try {
    final icon = TrayIcon.create();
    final menu = Menu.create();
    final showWindow = MenuItem.createWithLabelAndType('Open', MenuItemType.normal);
    final exitApp = MenuItem.createWithLabelAndType('Exit MysteriumVPN', MenuItemType.normal);
    if (icon == null || menu == null || showWindow == null || exitApp == null) {
      return;
    }

    icon
      ..icon = ImageAsset.fromAsset(
        Env.flavor.isDev ? 'assets/logo/dev/app_icon.ico' : 'assets/logo/prod/app_icon.ico',
      )
      ..iconPosition = TrayIconPosition.right
      ..addListener((event) {
        if (event is TrayIconClickedEvent) {
          showMainWindow();
        }
      });

    showWindow.addListener((event) {
      if (event is MenuItemClickedEvent) {
        showMainWindow();
      }
    });
    exitApp.addListener((event) {
      if (event is! MenuItemClickedEvent) {
        return;
      }
      _confirmQuit(ref);
    });

    menu
      ..addItem(showWindow)
      ..addSeparator()
      ..addItem(exitApp);

    // The native API's default trigger is none: a menu alone does not open it.
    icon
      ..setContextMenu(menu)
      ..setContextMenuTrigger(ContextMenuTrigger.rightClicked)
      ..setVisible(true);

    _trayIcon = icon;
  } catch (e) {
    Sentry.captureException(e);
  }
}

bool _quitPromptOpen = false;

/// Quitting kills the tunnel with the app, so it asks first — and says so when
/// a session is live.
void _confirmQuit(Ref ref) {
  showMainWindow();
  if (_quitPromptOpen) {
    return;
  }
  final context = ref.read(routerDelegatePOD).navigatorKey.currentContext;
  if (context == null) {
    _quitApp(ref);
    return;
  }
  final vpnStore = ref.read(vpnStorePOD);
  _quitPromptOpen = true;
  shownConfirmationDialog(
    context,
    title: S.current.quitAppTitle,
    supportingText: vpnStore.isConnected || vpnStore.isLoading
        ? S.current.quitAppConnectedDesc
        : S.current.quitAppDesc,
    confirmText: S.current.quitBtn,
    cancelText: S.current.cancelBtn,
    onConfirm: () => _quitApp(ref),
  ).whenComplete(() => _quitPromptOpen = false);
}

Future<void> _quitApp(Ref ref) async {
  final vpnStore = ref.read(vpnStorePOD);
  try {
    if (vpnStore.isConnected || vpnStore.isLoading) {
      await vpnStore
          .disconnectTunnel(reason: VpnDisconnectReason.appInitiated)
          .timeout(const Duration(seconds: 5));
    }
  } catch (e) {
    // Never block the quit the user just confirmed.
    ref.read(loggerPOD).warning('Disconnect on quit failed', e);
  }
  await vpnStore.disposeStore();
  _trayIcon?.dispose();
  exit(0);
}

class AppDeferredInitWidget extends ConsumerWidget {
  const AppDeferredInitWidget({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(_appStartupPOD);

    return startup.when(
      loading: () => const SplashPage(),
      data: (_) => child,
      error: (_, _) => child,
    );
  }
}
