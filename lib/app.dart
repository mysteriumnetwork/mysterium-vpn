import 'dart:async';
import 'dart:ui';

import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_portal/flutter_portal.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/config_cat_user_updater_hook.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/layout_builders/system_ui_overlay_region.dart';
import 'package:mysterium_vpn/common/router/route_delegate.dart';
import 'package:mysterium_vpn/common/ui/snackbar.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/l10n/arb_locale.dart';
import 'package:mysterium_vpn/pages/static/app_deferred_init.dart';
import 'package:mysterium_vpn/pages/static/ft_checkers/ft_checkers.dart';
import 'package:mysterium_vpn/providers/session_teardown.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/auth/auth_error.dart';
import 'package:mysterium_vpn/views/auth_error_message.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

class MyApp extends HookConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeStore = ref.read(themeStorePOD);
    final routeInformationParser = ref.read(routeInformationParserPOD);
    final authStore = ref.read(authStorePOD);
    final authSessionStore = ref.read(authSessionStorePOD);
    final routeDelegate = ref.read(routerDelegatePOD);
    final localStore = ref.read(localeStorePOD);
    final sessionTeardown = ref.read(sessionTeardownPOD);

    useEffect(() {
      authSessionStore.initStore().whenComplete(authStore.initAuth);
      return null;
    }, [authStore, authSessionStore]);

    useReaction(() => authSessionStore.isAuthenticated, (isAuthenticated) async {
      if (isAuthenticated) {
        await authStore.fetchAuthUser();
      }
    });

    // Translate + surface store-emitted auth errors in the view layer, so the
    // store stays translation-free.
    useReaction<AuthError?>(() => authStore.authError, (error) {
      if (error != null) {
        showSnackbar(authErrorMessage(error));
        authStore.consumeAuthError();
      }
    });

    useConfigCatUserUpdater();

    // Keep intl_utils' `S.current` in sync with the active locale, then bump
    // `localizationRevision` so the tree re-reads `S.current` (it isn't
    // observable). `loadLocalizations` resolves the right ARB (see arbLocaleFor)
    // and skips when already loaded.
    useReaction(() => localStore.currentLocale, (Locale locale) async {
      await loadLocalizations(locale);
      localizationRevision.value++;
    }, fireImmediately: true);

    return ReactionBuilder(
      builder: (_) => reaction((_) => authSessionStore.status, (status) {
        routeDelegate.update();
        if (status == AuthStatus.unauthenticated) {
          unawaited(sessionTeardown.run());
        }
      }),
      child: LifecycleListener(
        onThemeChanged: themeStore.updateSystemTheme,
        child: Observer(
          builder: (context) => RetakeFocusOnTap(
            child: ShortcutsWidget(
              child: CustomPlatformMenu(
                appName: Env.appName,
                child: BeamerProvider(
                  routerDelegate: routeDelegate,
                  child: Portal(
                    child: MaterialApp.router(
                      title: Env.appName,
                      scaffoldMessengerKey: snackbarKey,
                      theme: themeStore.lightTheme,
                      darkTheme: themeStore.darkTheme,
                      themeMode: themeStore.themeMode,
                      routerDelegate: routeDelegate,
                      routeInformationParser: routeInformationParser,
                      localizationsDelegates: const [
                        S.delegate,
                        GlobalMaterialLocalizations.delegate,
                        GlobalWidgetsLocalizations.delegate,
                        GlobalCupertinoLocalizations.delegate,
                      ],
                      supportedLocales: S.delegate.supportedLocales,
                      locale: localStore.currentLocale,
                      backButtonDispatcher: BeamerBackButtonDispatcher(delegate: routeDelegate),
                      builder: (context, child) => SystemUiOverlayRegion(
                        child: ScreenTypeObserver(
                          child: MediaQuery(
                            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                            child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context).copyWith(
                                dragDevices: PointerDeviceKind.values.toSet(),
                                scrollbars: false,
                                overscroll: true,
                                physics: const BouncingScrollPhysics(),
                              ),
                              child: AppDeferredInitWidget(
                                // Remounts pages so const widgets re-read `S.current`.
                                // Must stay below the `Router`; FTCheckers in, overlay out.
                                child: NetworkLoggerOverlayView(
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: localizationRevision,
                                    builder: (_, revision, _) => KeyedSubtree(
                                      key: ValueKey(revision),
                                      child: FTCheckers(child: child!),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
