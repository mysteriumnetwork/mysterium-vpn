import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/pages/subscription_plans_modal_page.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/subscription/subscription_status_container.dart';
import 'package:mysterium_vpn/views/subscription/subscription_upgrade_view.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

Future<void> showSubscriptionUpgradeModalPage(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(analyticsStorePOD).logScreenViewed('subscription_upgrade_modal').ignore();
  container.read(subscriptionStorePOD).retryFailedLoad();
  await showModal(
    context,
    builder: (context) => const _SubscriptionUpgradeModalPage(key: K.subscriptionPage),
  );
}

class _SubscriptionUpgradeModalPage extends StatelessWidget {
  const _SubscriptionUpgradeModalPage({super.key});

  @override
  Widget build(BuildContext context) => ModalScaffold(
    autoApplyPadding: false,
    body: SubscriptionStatusContainer(
      child: SubscriptionUpgradeView(
        onShowAllPlansPressed: () {
          Navigator.of(context).pop();
          showSubscriptionPlansModalPage(context);
        },
        onPurchaseComplete: () {
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
      ),
    ),
  );
}
