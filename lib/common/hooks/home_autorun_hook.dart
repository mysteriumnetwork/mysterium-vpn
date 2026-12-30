import 'dart:async';

import 'package:beamer/beamer.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/extensions/navigation_extensions.dart';
import 'package:mysterium_vpn/common/extensions/vpn_location.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/pages/subscription_upgrade_modal_page.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/vpn_error_message.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

void useHomeAutorun() {
  final context = useContext();
  final vpnStore = useProvider<VpnStore>(vpnStorePOD);
  final userPreferencesStore = useProvider<UserPreferencesStore>(userPreferencesStorePOD);
  final authSessionStore = useProvider<AuthSessionStore>(authSessionStorePOD);
  final pushNotificationsStore = useProvider<PushNotificationsStore>(pushNotificationsStorePOD);
  final reviewPromptStore = useProvider<ReviewPromptStore>(reviewPromptStorePOD);
  final subscriptionOnboardingStore = useProvider(subscriptionOnboardingStorePOD);
  final udpBlockedSuggestionStore = useProvider<UdpBlockedSuggestionStore>(
    udpBlockedSuggestionStorePOD,
  );
  final tunnelHealthStore = useProvider<TunnelHealthStore>(tunnelHealthStorePOD);
  final analyticsStore = useProvider<AnalyticsStore>(analyticsStorePOD);
  final connectionDisplayStore = useProvider<ConnectionDisplayStore>(connectionDisplayStorePOD);
  final selectedLocationStore = useProvider<SelectedLocationStore>(selectedLocationStorePOD);
  final handleSubscribe = useHandleSubscribe();

  return useEffect(
    () {
      final controller = StreamController<Future<Object?> Function()>(sync: true);
      final subscription = controller.stream
          .asyncMap((it) async {
            // instead of widget binding addPostFrameCallback
            // we use microtask (for simplicity) to ensure dialog is shown
            // after the current frame is rendered
            await Future.microtask(() {});
            return it();
          })
          .listen((_) {});
      ReactionDisposer? showRefusedPick;
      ReactionDisposer? dropRefusedPick;
      final disposers = <ReactionDisposer>[
        autorun((_) {
          if (!authSessionStore.isAuthenticated) {
            return;
          }
          final value = userPreferencesStore.nextPromptToShow;
          if (value == UserPromptType.none) {
            return;
          }

          // Only show dialog if not already shown
          if (!userPreferencesStore.isPromptShown(value)) {
            userPreferencesStore.markPromptAsShown(value);

            if (value case UserPromptType.noneSubsOnboarding) {
              controller.add(() async {
                final initialStep = await userPreferencesStore.getNoneSubsOnboardingStep();
                if (!context.mounted) {
                  return null;
                }
                final shouldSubscribe = await showOnboardingDialog(
                  context,
                  initialStep: initialStep,
                );
                // Force-quit kills the process before reaching this line, so
                // the in-progress step persisted from the dialog survives.
                await userPreferencesStore.setNoneSubsOnboardingCompleted();
                if (shouldSubscribe == true && context.mounted) {
                  await handleSubscribe();
                }
                return null;
              });
            } else if (value case UserPromptType.marketingConsent) {
              controller.add(() => showMarketingConsentDialog(context));
            } else if (value case UserPromptType.pushNotifications) {
              controller.add(() => showPushNotificationsPermissionDialog(context));
            } else if (value case UserPromptType.subscriptionOnboarding) {
              controller.add(() async => subscriptionOnboardingStore.showSubscriptionOnboarding());
            }
          }
        }),
        autorun((_) {
          final error = vpnStore.fetchConfigFuture?.error;
          if (error is DeviceLimitReachedException && !vpnStore.isDeviceLimitErrorShown) {
            vpnStore.markDeviceLimitErrorAsShown();
            controller.add(() => showDeviceLimitDialog(context));
          }
          return null;
        }),
        // Translate + surface store-emitted connection errors here, so
        // `VpnStore` stays translation-free. A `reaction` (not `autorun`) so a
        // stale error left unconsumed while Home was unmounted isn't replayed
        // out of context when it remounts — it only fires on new emissions.
        reaction((_) => vpnStore.connectionError, (error) {
          if (error != null) {
            HapticLevel.error.fire();
            showSnackbar(vpnErrorMessage(context, error));
            // Puts the refused pick on the card of the live session, which offers another one.
            // Not before the connect is over, as the map drops the pick while one runs, and
            // only until the next one, whose progress the card has to show.
            if (error.location case final refused?) {
              showRefusedPick?.call();
              dropRefusedPick?.call();
              showRefusedPick = when((_) => !vpnStore.isLoading, () {
                if (refused.covers(vpnStore.vpnConnection?.location)) {
                  return;
                }
                selectedLocationStore.value ??= refused;
                dropRefusedPick = when((_) => vpnStore.isLoading, () {
                  if (selectedLocationStore.value == refused) {
                    selectedLocationStore.value = null;
                  }
                });
              });
            }
            vpnStore.consumeConnectionError();
          }
        }),
        autorun((_) {
          final notification = pushNotificationsStore.lastNotification;
          if (notification?.id == pushNotificationsStore.lastShownPushNotificationId) {
            return;
          }
          pushNotificationsStore.lastShownPushNotificationId = notification?.id;
          if (notification == null) {
            return;
          }

          final couponCode = notification.additionalData?['coupon_code'];
          if (couponCode is String && couponCode.isNotEmpty) {
            if (!authSessionStore.isAuthenticated) {
              return;
            }
            Clipboard.setData(ClipboardData(text: couponCode)).then((value) {
              showSnackbar(S.current.couponCodeCopied('"$couponCode"'), type: SnackbarType.success);
              if (context.mounted) {
                showSubscriptionUpgradeModalPage(context);
              }
            });
            return;
          }

          controller.add(() async {
            if (!context.mounted) {
              return null;
            }
            await openPushNotificationTarget(
              deepLink: notification.launchUrl,
              delegate: Beamer.of(context),
              context: context,
              isAuthenticated: authSessionStore.isAuthenticated,
              accessToken: authSessionStore.accessToken,
            );
            return null;
          });
        }),
        // UDP found blocked on a WireGuard session: offer OpenVPN. A reaction on
        // a counter, so a detection that happened while Home was unmounted is
        // not replayed out of context, yet every later detection still fires.
        reaction((_) => udpBlockedSuggestionStore.suggestionEpoch, (int _) {
          controller.add(() async {
            if (!context.mounted) {
              return null;
            }
            udpBlockedSuggestionStore.onDialogShown();
            final switched = await showUdpBlockedDialog(context);
            udpBlockedSuggestionStore.onDecision(accepted: switched);
            if (!switched) {
              return null;
            }
            try {
              final outcome = await vpnStore.switchProtocolAndReconnect(ProtocolType.openvpn);
              udpBlockedSuggestionStore.onFallbackOutcome(outcome);
              if (outcome == ProtocolSwitchOutcome.switched) {
                showSnackbar(S.current.udpBlockedSwitched, type: SnackbarType.success);
              }
            } catch (e) {
              // A connect failure already surfaces via connectionError; this
              // covers the switch itself failing, which otherwise says nothing.
              udpBlockedSuggestionStore.onFallbackError(e);
              showSnackbar(S.current.somethingWentWrong);
            }
            return null;
          });
        }),
        // Tunnel found degraded on resume. A reaction on a counter for the same
        // reason as the UDP one above.
        // The epoch is captured here, with the session: a later degradation can
        // advance it while this dialog is open, and the shown/action pair would
        // then report a prompt id the verdict never carried.
        reaction((_) => tunnelHealthStore.degradationEpoch, (int promptId) {
          final diagnosed = tunnelHealthStore.degradedSession;
          controller.add(() async {
            if (!context.mounted) {
              return null;
            }
            // The queue can hold this behind another dialog. By the time it
            // opens the connection may have been replaced or deliberately
            // dropped, and prompting would describe a session that is gone
            // while spending the replacement's one allowance.
            if (!tunnelHealthStore.isCurrentSession(diagnosed)) {
              return null;
            }
            tunnelHealthStore.onDialogShown(promptId: promptId);
            final refresh = await showTunnelDegradedDialog(
              context,
              canRefresh: tunnelHealthStore.canRefreshIp,
            );
            tunnelHealthStore.onAction(refreshed: refresh, promptId: promptId);
            if (!refresh) {
              return null;
            }
            // Re-checked: the dialog itself can sit open for a while, and a
            // refresh must not act on a connection the user has since changed.
            if (!tunnelHealthStore.isCurrentSession(diagnosed) || !vpnStore.isConnected) {
              return null;
            }
            try {
              analyticsStore.logRefreshIP(connectionDisplayStore.connectionIP);
              selectedLocationStore.value = null;
              await vpnStore.manageConnection(refreshIP: true);
            } catch (e) {
              showSnackbar(S.current.somethingWentWrong);
            }
            return null;
          });
        }),
        // Ungated: the store's confirm step already filters blips, and there is
        // no action to offer for a flat connection.
        reaction((_) => tunnelHealthStore.noNetworkEpoch, (int _) {
          showSnackbar(S.current.tunnelNoNetwork);
        }),
        autorun((_) {
          if (!reviewPromptStore.pendingPrompt) {
            return;
          }
          controller.add(() async {
            if (!context.mounted || !reviewPromptStore.pendingPrompt) {
              return null;
            }
            // Suppress while a flow is on top of home (onboarding, paywall /
            // checkout, subscription, cancellation, …): only show when home is
            // the active route.
            if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
              await reviewPromptStore.onSuppressedByActiveFlow();
              return null;
            }
            await showReviewPromptDialog(context);
            return null;
          });
        }),
      ];

      return () async {
        for (final dispose in disposers) {
          dispose();
        }
        showRefusedPick?.call();
        dropRefusedPick?.call();
        await subscription.cancel();
        await controller.close();
      };
    },
    // Logout rebuilds some of these; the reactions must follow the new instances.
    [
      vpnStore,
      userPreferencesStore,
      authSessionStore,
      pushNotificationsStore,
      reviewPromptStore,
      subscriptionOnboardingStore,
      udpBlockedSuggestionStore,
      tunnelHealthStore,
      analyticsStore,
      connectionDisplayStore,
      selectedLocationStore,
    ],
  );
}
