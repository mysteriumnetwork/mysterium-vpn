import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/home/subscription_onboarding_showcase.dart';
import 'package:showcaseview/showcaseview.dart';

import '../../support/mocks.dart';

void main() {
  late MockSubscriptionOnboardingStore store;

  setUp(() {
    store = MockSubscriptionOnboardingStore();
    when(store.startTour).thenReturn(false);
  });

  Widget pages(List<String> names) => ProviderScope(
    overrides: [subscriptionOnboardingStorePOD.overrideWithValue(store)],
    child: MaterialApp(
      home: Column(
        children: [
          for (final name in names)
            SubscriptionOnboardingShowcase(key: ValueKey(name), child: Text(name)),
        ],
      ),
    ),
  );

  testWidgets('a home page that leaves after its replacement arrived leaves the showcase to it', (
    tester,
  ) async {
    await tester.pumpWidget(pages(['old']));
    await tester.pumpWidget(pages(['old', 'new']));
    await tester.pumpWidget(pages(['new']));

    expect(ShowcaseView.get, returnsNormally);

    await tester.pumpWidget(pages([]));

    expect(tester.takeException(), isNull);
    expect(ShowcaseView.get, throwsException);
  });

  testWidgets('a replacement that leaves first leaves nothing for the old page to remove', (
    tester,
  ) async {
    await tester.pumpWidget(pages(['old']));
    await tester.pumpWidget(pages(['old', 'new']));
    await tester.pumpWidget(pages(['old']));
    await tester.pumpWidget(pages([]));

    expect(tester.takeException(), isNull);
    expect(ShowcaseView.get, throwsException);
  });
}
