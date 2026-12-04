import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import 'vpn_guard_test.mocks.dart';

class _TestVpnGuard extends VpnGuard {
  _TestVpnGuard({required super.subscriptionStore, required super.authSessionStore});
}

@GenerateNiceMocks([MockSpec<SubscriptionStore>(), MockSpec<AuthSessionStore>()])
void main() {
  late MockSubscriptionStore subscription;
  late MockAuthSessionStore session;

  setUp(() {
    subscription = MockSubscriptionStore();
    session = MockAuthSessionStore();
    when(session.accessTokenFuture).thenAnswer((_) => ObservableFuture.value('token'));
    when(session.isAuthenticated).thenReturn(true);
  });

  _TestVpnGuard newGuard() =>
      _TestVpnGuard(subscriptionStore: subscription, authSessionStore: session);

  /// Stubs a subscription that has never resolved; complete the returned
  /// completer to settle it.
  Completer<Subscription> stubPendingSubscription() {
    final completer = Completer<Subscription>();
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture<Subscription>(completer.future));
    return completer;
  }

  test('throws AuthenticationRequiredException when not authenticated', () async {
    when(session.isAuthenticated).thenReturn(false);

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<AuthenticationRequiredException>()));
  });

  test('waits for the first subscription load instead of letting it through', () async {
    final completer = stubPendingSubscription();

    var settled = false;
    final guarded = newGuard().checkVpnGuards().whenComplete(() => settled = true);

    await pumpEventQueue();
    expect(settled, isFalse, reason: 'the guard passed before the entitlement was known');

    completer.complete(Subscription(active: true, expired: false, recurring: true));
    await guarded;
  });

  test('refuses once the first subscription load comes back without access', () async {
    final completer = stubPendingSubscription();

    final guarded = newGuard().checkVpnGuards();
    completer.complete(Subscription.empty());

    await expectLater(guarded, throwsA(isA<SubscriptionRequiredException>()));
  });

  test('does not wait on a refresh when entitlement is already loaded', () async {
    // The resume refresh case. ObservableFuture.replace carries the previous
    // status forward, so an in-flight refresh still reads as fulfilled — the
    // pending guard never fires and the guard would otherwise await the whole
    // request. On a degraded tunnel that is slow or failing, which is exactly
    // when the user presses Refresh IP.
    final inFlight = Completer<Subscription>();
    when(subscription.subscriptionFuture).thenAnswer(
      (_) =>
          ObservableFuture.value(Subscription(active: true, expired: false, recurring: true))
              .replace(inFlight.future),
    );

    await newGuard().checkVpnGuards().timeout(
      const Duration(seconds: 1),
      onTimeout: () => fail('checkVpnGuards blocked on the in-flight refresh'),
    );

    inFlight.complete(Subscription.empty());
  });

  test('still refuses when the loaded entitlement does not grant access', () async {
    final inFlight = Completer<Subscription>();
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription.empty()).replace(inFlight.future));

    final guarded = newGuard().checkVpnGuards();
    inFlight.complete(Subscription.empty());

    await expectLater(guarded, throwsA(isA<SubscriptionRequiredException>()));
  });

  test('throws SubscriptionRequiredException when subscription is inactive', () async {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription.empty()));

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<SubscriptionRequiredException>()));
  });

  test('passes when authenticated and subscription is active', () async {
    when(subscription.subscriptionFuture).thenAnswer(
      (_) => ObservableFuture.value(Subscription(active: true, expired: false, recurring: true)),
    );

    await newGuard().checkVpnGuards();
  });

  test('throws SubscriptionPausedException when subscription is active and paused', () async {
    when(subscription.subscriptionFuture).thenAnswer(
      (_) => ObservableFuture.value(
        Subscription(active: true, expired: false, recurring: true, paused: true),
      ),
    );

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<SubscriptionPausedException>()));
    verifyNever(subscription.refreshSubscription());
  });

  test('reports paused ahead of inactive when the backend reports both', () async {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: false, paused: true)));

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<SubscriptionPausedException>()));
  });

  test('subscriptionGrantsVpnAccess is true while the subscription is pending', () {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture(Completer<Subscription>().future));

    expect(newGuard().subscriptionGrantsVpnAccess, isTrue);
  });

  test('subscriptionGrantsVpnAccess is false once a paused subscription loads', () {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: true, paused: true)));

    expect(newGuard().subscriptionGrantsVpnAccess, isFalse);
  });

  test('refreshes subscription on non-SubscriptionRequiredException errors', () async {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.error(Exception('network')));
    when(subscription.refreshSubscription()).thenAnswer((_) async => Subscription.empty());

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<Exception>()));
    verify(subscription.refreshSubscription()).called(1);
  });

  test('a refresh that fails again is not left unhandled', () async {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.error(Exception('network')));
    when(subscription.refreshSubscription()).thenAnswer((_) => Future.error(Exception('again')));

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<Exception>()));
    await pumpEventQueue();

    verify(subscription.refreshSubscription()).called(1);
  });

  test('does not refresh on SubscriptionRequiredException', () async {
    when(subscription.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription.empty()));

    await expectLater(newGuard().checkVpnGuards(), throwsA(isA<SubscriptionRequiredException>()));
    verifyNever(subscription.refreshSubscription());
  });

  group('checkPlanSupportsLocation', () {
    const country = VPNLocation(
      id: 'us',
      ipType: IPType.datacenter,
      translations: {},
      countryCode: 'us',
    );
    const city = VPNLocation(
      id: 'texas',
      ipType: IPType.datacenter,
      translations: {},
      countryCode: 'us',
    );
    const residentialCountry = VPNLocation(
      id: 'us',
      ipType: IPType.residential,
      translations: {},
      countryCode: 'us',
    );

    void stubPlan({
      bool resolved = true,
      bool residentialIPsAllowed = true,
      bool cityLevelAllowed = true,
    }) {
      when(subscription.hasResolvedPlan).thenReturn(resolved);
      when(subscription.residentialIPsAllowed).thenReturn(residentialIPsAllowed);
      when(subscription.cityLevelAllowed).thenReturn(cityLevelAllowed);
    }

    test('blocks a city when the plan has no city targeting', () {
      stubPlan(cityLevelAllowed: false);

      expect(
        () => newGuard().checkPlanSupportsLocation(city),
        throwsA(isA<PlanUpgradeRequiredException>()),
      );
    });

    test('allows the country that city belongs to', () {
      stubPlan(cityLevelAllowed: false);

      expect(() => newGuard().checkPlanSupportsLocation(country), returnsNormally);
    });

    test('blocks a residential location when the plan has no residential IPs', () {
      stubPlan(residentialIPsAllowed: false);

      expect(
        () => newGuard().checkPlanSupportsLocation(residentialCountry),
        throwsA(isA<PlanUpgradeRequiredException>()),
      );
    });

    test('allows everything while the plan is unresolved', () {
      // A failed subscription-config fetch leaves every flag false; blocking
      // then would lock a paying user out of connecting entirely.
      stubPlan(resolved: false, residentialIPsAllowed: false, cityLevelAllowed: false);

      expect(() => newGuard().checkPlanSupportsLocation(city), returnsNormally);
      expect(() => newGuard().checkPlanSupportsLocation(residentialCountry), returnsNormally);
    });

    test('allows a null location (best server / intent connects)', () {
      stubPlan(residentialIPsAllowed: false, cityLevelAllowed: false);

      expect(() => newGuard().checkPlanSupportsLocation(null), returnsNormally);
    });
  });
}
