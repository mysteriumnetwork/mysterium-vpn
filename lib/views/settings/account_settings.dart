import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/hooks/future_status_hook.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/l10n/tr_bridge.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/settings/settings_action_button.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';
import 'package:sliver_tools/sliver_tools.dart';

class AccountSettings extends HookConsumerWidget {
  const AccountSettings({super.key, this.asSliver = false});

  /// When `true`, the widget returns slivers (for embedding inside a parent
  /// [CustomScrollView]) instead of a self-contained scrollable widget.
  final bool asSliver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authSessionStore = ref.watch(authSessionStorePOD);
    final authStatus = useComputedValue(() => authSessionStore.status, [authSessionStore]);

    return switch (authStatus) {
      AuthStatus.authenticated => _Authenticated(asSliver: asSliver),
      AuthStatus.unauthenticated => _Unauthenticated(asSliver: asSliver),
      _ => asSliver ? const SliverToBoxAdapter(child: SizedBox.shrink()) : const SizedBox.shrink(),
    };
  }
}

class _Unauthenticated extends HookConsumerWidget {
  const _Unauthenticated({this.asSliver = false});

  final bool asSliver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDesktop = ScreenType.of(context) >= ScreenType.tablet;
    final spacing = theme.spacing;
    void handleSignIn() => context.beamToNamed(Routes.platformLogin.path);

    final body = Padding(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? spacing.xl3 : spacing.md,
        isDesktop ? spacing.xl7 : spacing.xl6,
        isDesktop ? spacing.xl3 : spacing.md,
        spacing.xl3, // same in both cases
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: spacing.xl5,
              height: spacing.xl5,
              decoration: BoxDecoration(
                color: theme.palette.bgSecondarySelected,
                shape: BoxShape.circle,
              ),
              child: Icon(UntitledUI.user_02, size: 24, color: theme.palette.textBrandPrimary),
            ),
            SizedBox(height: spacing.md),
            Text(
              S.current.unauthenticatedSettingTitle,
              style: theme.textStyles.textLg.semibold.copyWith(color: theme.palette.textPrimary),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.lg),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 343),
              child: Text(
                S.current.unauthenticatedSettingSubtitle,
                style: theme.textStyles.textSm.regular.copyWith(color: theme.palette.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: spacing.xl3),
            SizedBox(
              width: isDesktop ? null : double.infinity,
              child: ButtonPrimary(
                onPressed: handleSignIn,
                size: ButtonSize.large,
                child: Text(S.current.signInBtn),
              ),
            ),
          ],
        ),
      ),
    );

    if (asSliver) {
      return SliverFillRemaining(hasScrollBody: false, child: body);
    }
    return body;
  }
}

class _Authenticated extends HookConsumerWidget {
  const _Authenticated({this.asSliver = false});

  final bool asSliver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptionStore = ref.read(subscriptionStorePOD);
    final authStore = ref.watch(authStorePOD);
    final authSessionStore = ref.watch(authSessionStorePOD);
    final analyticsStore = ref.read(analyticsStorePOD);
    final remoteConfigStore = ref.read(remoteConfigStorePOD);
    final vpnStore = ref.read(vpnStorePOD);

    useEffect(() {
      // Skip when a load is already running — on desktop this view is mounted
      // during startup, where it would just duplicate the auth-driven fetch.
      if (!subscriptionStore.isSubscriptionLoading) {
        subscriptionStore.refreshSubscription(force: true).ignore();
      }
      return null;
    }, const []);

    final handleSubscribe = useHandleSubscribe();
    final (notifier, subscribeStatus) = useFutureStatus();
    final isOpeningExtension = useState(false);

    final isDesktop = ScreenType.of(context) >= ScreenType.tablet;
    final theme = Theme.of(context);

    useValueChanged<AsyncSnapshot<void>, void>(subscribeStatus, (_, _) {
      if (subscribeStatus.hasError) {
        showSnackbar(S.current.somethingWentWrong);
      }
    });

    void handleLogout() {
      analyticsStore.logEvent(AnalyticsEvent.logOutPopup);
      showLogoutConfirmationDialog(
        context,
        supportingText: vpnStore.isConnected
            ? S.current.logoutVPNConnectedDesc
            : S.current.logoutConfirmationDesc,
        onConfirm: () async {
          analyticsStore.logEvent(AnalyticsEvent.logOutConfirm);
          await disconnectAndLogout(
            vpnStore: vpnStore,
            authStore: authStore,
            analyticsStore: analyticsStore,
          );
        },
        onCancel: () {
          analyticsStore.logEvent(AnalyticsEvent.logOutCancel);
        },
      );
    }

    void handleDeleteAccount() {
      analyticsStore.logEvent(AnalyticsEvent.deleteAccount);
      shownDeleteAccountDialog(
        context,
        authStore: authStore,
        analyticsStore: analyticsStore,
        vpnStore: vpnStore,
      );
    }

    void onSubscribePress({required bool manageSubscription}) =>
        notifier.run(() async => handleSubscribe(manageSubscription: manageSubscription));

    Future<void> onResumePress() async {
      await showResumeSubscriptionPrompt(context);
    }

    Future<void> onExtendPress() async {
      if (isOpeningExtension.value) {
        return;
      }
      isOpeningExtension.value = true;
      analyticsStore.logEvent(AnalyticsEvent.cseOfferClicked);
      try {
        final extensionId = await subscriptionStore.createExtension();
        final opened = await openUrlLink(
          Env.webAppUri.replace(
            path: '/checkout/payment-extension',
            queryParameters: {
              'extension': extensionId,
              // The web checkout has no app entry point; the dashboard one is the same offer.
              'source': 'dashboard',
              'access_token': authSessionStore.accessToken ?? '',
            },
          ),
          source: RedirectSource.subscriptionExtension,
        );
        if (opened) {
          analyticsStore.logEvent(AnalyticsEvent.cseCheckoutHandoff);
        }
      } catch (_) {
        showSnackbar(S.current.somethingWentWrong);
      } finally {
        if (context.mounted) {
          isOpeningExtension.value = false;
        }
      }
    }

    // `user` is populated asynchronously by fetchAuthUser after login, so read
    // it reactively — otherwise the email stays blank until the widget is
    // rebuilt for another reason (e.g. switching settings tabs).
    final email = useComputedValue(() => authSessionStore.user?.username ?? '', [authSessionStore]);
    final showDeleteAccount = !remoteConfigStore.hideDeleteAccount;

    final cards = Column(
      children: [
        SettingsCard(
          title: email.isEmpty ? S.current.account : email,
          position: SettingsCardPosition.top,
          trailing: isDesktop
              ? SettingsActionButton(
                  onPressed: handleLogout,
                  foregroundColor: theme.palette.textErrorPrimary,
                  child: Text(S.current.logout),
                )
              : null,
        ),
        _SubscriptionCard(
          subscriptionStore: subscriptionStore,
          analyticsStore: analyticsStore,
          position: showDeleteAccount ? SettingsCardPosition.middle : SettingsCardPosition.bottom,
          isSubscribing: subscribeStatus.isLoading,
          isDesktop: isDesktop,
          onSubscribePress: onSubscribePress,
          onResumePress: onResumePress,
          isExtending: isOpeningExtension.value,
          onExtendPress: onExtendPress,
        ),
        if (showDeleteAccount)
          SettingsCard(
            title: S.current.deleteAccount,
            position: SettingsCardPosition.bottom,
            trailing: SettingsActionButton(
              onPressed: handleDeleteAccount,
              child: Text(S.current.deleteBtn),
            ),
          ),
      ],
    );

    if (isDesktop) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: theme.spacing.xl3),
        child: cards,
      );
    }

    final cardsSliver = SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: theme.spacing.md),
      sliver: SliverToBoxAdapter(child: cards),
    );
    final logoutSliver = SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(theme.spacing.md, 0, theme.spacing.md, theme.spacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ButtonSecondary(
              key: K.logoutButton,
              onPressed: handleLogout,
              child: Text(
                S.current.logout,
                style: theme.textStyles.textMd.semibold.copyWith(
                  color: theme.palette.textErrorPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (asSliver) {
      return MultiSliver(children: [cardsSliver, logoutSliver]);
    }

    return CustomScrollView(slivers: [cardsSliver, logoutSliver]);
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    required this.subscriptionStore,
    required this.analyticsStore,
    required this.position,
    required this.isSubscribing,
    required this.isDesktop,
    required this.onSubscribePress,
    required this.onResumePress,
    required this.isExtending,
    required this.onExtendPress,
  });

  final SubscriptionStore subscriptionStore;
  final AnalyticsStore analyticsStore;
  final SettingsCardPosition position;
  final bool isSubscribing;
  final bool isDesktop;
  final void Function({required bool manageSubscription}) onSubscribePress;
  final Future<void> Function() onResumePress;

  final bool isExtending;
  final Future<void> Function() onExtendPress;

  @override
  Widget build(BuildContext context) => Observer(
    builder: (_) {
      final subscription = subscriptionStore.subscriptionFuture.value;
      final isLoading = subscriptionStore.subscriptionFuture.status == FutureStatus.pending;
      final isSubscriptionActive = subscription?.active ?? false;
      final isSubscriptionInPauseState = isSubscriptionActive && (subscription?.paused ?? false);

      final planId = subscription?.planId;
      final planTitle = isSubscriptionActive && planId != null
          ? (Tr.byKeyOrNull(planId) ?? planId)
          : S.current.subscripton;

      String? planSubtitle;
      ({String label, Color color})? status;

      final theme = Theme.of(context);
      final spacing = theme.spacing;

      // Active subscription can be recurring, paused, cancelled or one-off
      if (isSubscriptionActive) {
        final active = subscription!;

        // subscription paused
        if (isSubscriptionInPauseState) {
          status = (label: S.current.paused, color: theme.palette.textWarningPrimary);
          planSubtitle = S.current.resumesOn(
            active.pausedUntil?.toLocal().formatWithDayMonthYear() ?? '',
          );

          // subscription recurring
        } else if (active.recurring ?? false) {
          planSubtitle = S.current.renewsOn(
            active.activeUntil?.toLocal().formatWithDayMonthYear() ?? '',
          );
          // subscription cancelled, or a one-off purchase that never renews
        } else {
          if (active.isCanceled) {
            status = (label: S.current.cancelled, color: theme.palette.textErrorPrimary);
          }
          planSubtitle = S.current.accessUntil(
            active.activeUntil?.toLocal().formatWithDayMonthYear() ?? '',
          );
        }
        // Inactive subscription -> unsubscribed
      } else {
        planSubtitle = S.current.noActiveSubsDesc;
      }

      Widget actionPair(Widget first, Widget second) => isDesktop
          ? Row(mainAxisSize: MainAxisSize.min, spacing: spacing.md, children: [first, second])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              spacing: spacing.xs,
              children: [first, second],
            );

      Widget trailing;
      if (isLoading) {
        trailing = const LoadingIndicator();
      } else if (subscriptionStore.subscriptionFuture.status == FutureStatus.rejected) {
        trailing = SettingsActionButton(
          onPressed: () => subscriptionStore.refreshSubscription().ignore(),
          child: Text(S.current.retryBtn),
        );
        // Paused Subscription
      } else if (isSubscriptionInPauseState) {
        final resumeButton = SettingsActionButton(
          onPressed: isSubscribing ? null : onResumePress,
          child: Text(S.current.resumeBtn),
        );
        final cancelButton = SettingsActionButton(
          onPressed: isSubscribing
              ? null
              : () async => showCancelSubscriptionDialog(context, entrypoint: 'account_paused'),
          child: Text(S.current.cancelBtn),
        );
        trailing = actionPair(resumeButton, cancelButton);
        // No subscription
      } else if (!isSubscriptionActive) {
        trailing = SettingsActionButton(
          onPressed: isSubscribing
              ? null
              : () {
                  analyticsStore.logEvent(AnalyticsEvent.clickSeeAllPlans);
                  onSubscribePress(manageSubscription: false);
                },
          child: isSubscribing ? const LoadingIndicator() : Text(S.current.pricingPlanSeePlansBtn),
        );
      } else if (subscription?.recurring ?? false) {
        final manageButton = SettingsActionButton(
          onPressed: isSubscribing
              ? null
              : () {
                  analyticsStore.logEvent(AnalyticsEvent.manageSubscription);
                  onSubscribePress(manageSubscription: true);
                },
          child: Text(S.current.settingManageBtn),
        );
        final cancelButton = SettingsActionButton(
          onPressed: isSubscribing ? null : () async => showCancelSubscriptionDialog(context),
          child: Text(S.current.cancelBtn),
        );
        trailing = actionPair(manageButton, cancelButton);
      } else {
        trailing = SettingsActionButton(
          onPressed: isSubscribing
              ? null
              : () {
                  analyticsStore.logEvent(AnalyticsEvent.clickSeeAllPlans);
                  if (isMobilePaymentGateway(subscription?.gateway)) {
                    ProviderScope.containerOf(
                      context,
                      listen: false,
                    ).read(homeTabsStorePOD).trySelect(HomeTab.products);
                  } else {
                    onSubscribePress(manageSubscription: false);
                  }
                },
          child: Text(S.current.getAPlanBtn),
        );
      }

      final subtitle = _SubscriptionSubtitle(
        status: status,
        subtitle: planSubtitle,
        isDesktop: isDesktop,
        orderSummary: subscription?.orderSummary,
      );

      final showSubtitleInFooter = !isDesktop && (subscription?.orderSummary?.hasDiscount ?? false);
      final extensionOffer = subscriptionStore.extensionOffer;

      return SettingsCard(
        title: planTitle,
        badge: isSubscriptionActive
            ? _bonusBadge(subscription!, subscriptionStore.billingPeriodMonths)
            : null,
        subtitleWidget: showSubtitleInFooter ? null : subtitle,
        footer: showSubtitleInFooter
            ? Padding(
                padding: EdgeInsets.only(top: spacing.s),
                child: Align(alignment: Alignment.centerRight, child: subtitle),
              )
            : null,
        banner: extensionOffer == null
            ? null
            : PromoBar(
                variant: PromoBarVariant.inline,
                icon: const Icon(UntitledUI.calendar_plus_02),
                text: S.current.extendPlanOffer(extensionOffer.days, extensionOffer.formattedPrice),
                loading: isExtending,
                onTap: onExtendPress,
              ),
        position: position,
        trailing: trailing,
      );
    },
  );
}

class _SubscriptionSubtitle extends StatelessWidget {
  const _SubscriptionSubtitle({
    required this._isDesktop,
    this._status,
    this._subtitle,
    this._orderSummary,
  });

  /// Status word, coloured ahead of [_subtitle], per the Figma account designs,
  /// which colour the status instead of badging it.
  final ({String label, Color color})? _status;
  final String? _subtitle;
  final bool _isDesktop;
  final OrderSummary? _orderSummary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textStyles.textXs.regular.copyWith(color: theme.palette.textTertiary);
    // Two lines, because at 320pt the date does not fit even on a line of its own.
    Widget run(String text, Color? colour) => Text(
      text,
      style: style.copyWith(color: colour),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    return Row(
      mainAxisAlignment: _isDesktop ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          // Wrap: the date moves under the status rather than being ellipsized.
          // Separate runs, so no separator is left stranded on a line of its own.
          child: Wrap(
            spacing: theme.spacing.s,
            runSpacing: theme.spacing.xxs,
            children: [
              if (_status case final status?) run(status.label, status.color),
              if (_subtitle != null) run(_subtitle, null),
            ],
          ),
        ),
        if (_orderSummary?.hasDiscount ?? false)
          Row(
            children: [
              // Minimum gutter only: at wider widths spaceBetween grows it.
              SizedBox(width: theme.spacing.s),
              Icon(UntitledUI.sale_02, size: 20, color: theme.palette.iconPrimary),
              SizedBox(width: theme.spacing.xs),
              Text(
                '${_orderSummary!.currencySymbol}${_orderSummary.totalPrice}',
                style: theme.textStyles.textSm.semibold.copyWith(color: theme.palette.textPrimary),
              ),
              SizedBox(width: theme.spacing.xs),
              Text(
                '${_orderSummary.currencySymbol}${_orderSummary.totalPriceBeforeDiscount}',
                style: theme.textStyles.textSm.regular.copyWith(
                  color: theme.palette.textTertiary,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: theme.palette.textTertiary,
                ),
              ),
              SizedBox(width: theme.spacing.xs),
              TooltipIcon(message: S.current.priceIncludesVat, icon: UntitledUI.info_circle),
            ],
          ),
      ],
    );
  }
}

/// The bonus-period pill for a subscription that carries one, or `null`.
///
/// Lives in the view layer because stores stay translation-free.
Widget? _bonusBadge(Subscription subscription, int? periodMonths) {
  final extra = subscription.bonusDuration;
  if (extra == null) {
    return null;
  }

  final duration = switch (extra.unit) {
    ExtraDurationUnit.day => S.current.bonusDurationDays(extra.amount),
    ExtraDurationUnit.week => S.current.bonusDurationWeeks(extra.amount),
    ExtraDurationUnit.month => S.current.bonusDurationMonths(extra.amount),
    ExtraDurationUnit.year => S.current.bonusDurationYears(extra.amount),
  };

  // A plan that will not renew must not carry the renewal sentence.
  final String explanation;
  if (!(subscription.recurring ?? false)) {
    explanation = S.current.bonusDurationExplanationNoRenewal(duration);
  } else if (periodMonths == null) {
    explanation = S.current.bonusDurationExplanationNoInterval(duration);
  } else {
    explanation = S.current.bonusDurationExplanation(
      duration,
      S.current.bonusRenewalInterval(periodMonths),
    );
  }

  return AppBadge(
    text: S.current.bonusDurationBadge(duration),
    icon: UntitledUI.gift_02,
    type: BadgeType.brand,
    size: BadgeSize.small,
    tooltip: explanation,
  );
}
