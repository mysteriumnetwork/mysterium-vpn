import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_purchase_store.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/test_localizations.dart';
import 'handle_toggle_connection_hook_test.mocks.dart';

const _location = VPNLocation(
  id: 'de',
  ipType: IPType.datacenter,
  translations: {},
  countryCode: 'de',
);

@GenerateNiceMocks([
  MockSpec<VpnStore>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<SubscriptionStore>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<SubscriptionPurchaseStore>(),
  MockSpec<RemoteConfigStore>(),
])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockVpnStore vpnStore;
  late MockAnalyticsStore analyticsStore;
  late MockSubscriptionStore subscriptionStore;

  setUp(() {
    vpnStore = MockVpnStore();
    analyticsStore = MockAnalyticsStore();
    subscriptionStore = MockSubscriptionStore();
    when(vpnStore.isConnected).thenReturn(false);
    when(subscriptionStore.subscriptionFuture).thenAnswer(
      (_) => ObservableFuture.value(Subscription(active: true, id: 'sub-1', paused: true)),
    );
    when(
      analyticsStore.logSubscriptionResumeStarted(
        subscriptionId: anyNamed('subscriptionId'),
        pauseEndDate: anyNamed('pauseEndDate'),
      ),
    ).thenAnswer((_) async {});
    when(
      analyticsStore.logSubscriptionResumeCompleted(
        subscriptionId: anyNamed('subscriptionId'),
        subscriptionStatusBefore: anyNamed('subscriptionStatusBefore'),
        subscriptionStatusAfter: anyNamed('subscriptionStatusAfter'),
        billingResumeDate: anyNamed('billingResumeDate'),
      ),
    ).thenAnswer((_) async {});
    when(
      analyticsStore.logSubscriptionResumeFailed(
        subscriptionId: anyNamed('subscriptionId'),
        failureReason: anyNamed('failureReason'),
      ),
    ).thenAnswer((_) async {});
  });

  PostExpectation<Future<void>> whenConnect() => when(
    vpnStore.manageConnection(
      location: anyNamed('location'),
      intent: anyNamed('intent'),
      targetIp: anyNamed('targetIp'),
    ),
  );

  void stubResumeActivates() => when(subscriptionStore.resumeSubscription()).thenAnswer((_) async {
    when(subscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: true, id: 'sub-1')));
  });

  /// Mounts a host that invokes the hook for [_location] when tapped.
  Future<void> pumpHost(WidgetTester tester, {String? targetIp}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          analyticsStorePOD.overrideWithValue(analyticsStore),
          subscriptionStorePOD.overrideWithValue(subscriptionStore),
          authSessionStorePOD.overrideWithValue(MockAuthSessionStore()),
          subscriptionPurchaseStorePOD.overrideWithValue(MockSubscriptionPurchaseStore()),
          remoteConfigStorePOD.overrideWithValue(MockRemoteConfigStore()),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: snackbarKey,
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(body: _Host(targetIp: targetIp)),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('toggle'));
    await tester.pumpAndSettle();
  }

  testWidgets('the tunnel permission gate logs the prompt and the acceptance', (tester) async {
    var attempts = 0;
    whenConnect().thenAnswer((_) async {
      attempts++;
      if (attempts == 1) {
        throw const TunnelSetupRequiredException();
      }
    });
    when(vpnStore.setupTunnel(trigger: anyNamed('trigger'))).thenAnswer((_) async {});

    await pumpHost(tester);

    verify(vpnStore.onTunnelPermissionDialogShown()).called(1);
    expect(find.text(S.current.setupTunnerPermissionsDialogTitle), findsOneWidget);

    await tester.tap(find.text(S.current.allowBtn));
    await tester.pumpAndSettle();

    verify(vpnStore.onTunnelPermissionDecision(accepted: true)).called(1);
    verify(vpnStore.setupTunnel(trigger: 'permission_flow')).called(1);
  });

  testWidgets('a failed tunnel check never opens the permission gate', (tester) async {
    whenConnect().thenThrow(const TunnelCheckFailedException());

    await pumpHost(tester);

    expect(find.text(S.current.setupTunnerPermissionsDialogTitle), findsNothing);
    verifyNever(vpnStore.onTunnelPermissionDialogShown());
  });

  testWidgets('an unexpected failure does not escape the toggle', (tester) async {
    whenConnect().thenThrow(PlatformException(code: 'NATIVE_ERR', message: 'boom'));

    // Would fail the test as an unhandled async error without the catch-all.
    await pumpHost(tester);

    expect(find.text(S.current.setupTunnerPermissionsDialogTitle), findsNothing);
  });

  testWidgets('a connect that fails again once the tunnel is set up does not escape', (
    tester,
  ) async {
    var attempts = 0;
    whenConnect().thenAnswer((_) async {
      attempts++;
      if (attempts == 1) {
        throw const TunnelSetupRequiredException();
      }
      throw PlatformException(code: 'NATIVE_ERR', message: 'boom');
    });
    when(vpnStore.setupTunnel(trigger: anyNamed('trigger'))).thenAnswer((_) async {});

    await pumpHost(tester);
    await tester.tap(find.text(S.current.allowBtn));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a connect that fails again after resuming does not escape', (tester) async {
    var attempts = 0;
    whenConnect().thenAnswer((_) async {
      attempts++;
      if (attempts == 1) {
        throw const SubscriptionPausedException();
      }
      throw PlatformException(code: 'NATIVE_ERR', message: 'boom');
    });
    stubResumeActivates();

    await pumpHost(tester);
    await tester.tap(find.text(S.current.resumeBtn));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a subscribe flow that fails to open does not escape', (tester) async {
    whenConnect().thenThrow(const SubscriptionRequiredException());
    // The subscribe flow reads the subscription first, so this is where it fails.
    when(subscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.error(Exception('load failed')));

    await pumpHost(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('dismissing the tunnel permission gate logs a decline', (tester) async {
    whenConnect().thenThrow(const TunnelSetupRequiredException());

    await pumpHost(tester);

    expect(find.text(S.current.setupTunnerPermissionsDialogTitle), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    verify(vpnStore.onTunnelPermissionDecision(accepted: false)).called(1);
    verifyNever(vpnStore.setupTunnel(trigger: anyNamed('trigger')));
  });

  testWidgets('a paused subscription surfaces the resume prompt', (tester) async {
    whenConnect().thenThrow(const SubscriptionPausedException());

    await pumpHost(tester);

    expect(find.text(S.current.resumeSubscriptionTitle), findsOneWidget);
  });

  testWidgets('resuming from the prompt retries the connection', (tester) async {
    var attempts = 0;
    whenConnect().thenAnswer((_) async {
      attempts++;
      if (attempts == 1) {
        throw const SubscriptionPausedException();
      }
    });
    stubResumeActivates();

    await pumpHost(tester);
    await tester.tap(find.text(S.current.resumeBtn));
    await tester.pumpAndSettle();

    verify(subscriptionStore.resumeSubscription()).called(1);
    expect(attempts, 2, reason: 'the connection should be retried after a successful resume');
    expect(find.text(S.current.resumeSubscriptionTitle), findsNothing);
  });

  testWidgets('the retry after a resume keeps the IP that was tapped', (tester) async {
    final targets = <String?>[];
    whenConnect().thenAnswer((invocation) async {
      targets.add(invocation.namedArguments[#targetIp] as String?);
      if (targets.length == 1) {
        throw const SubscriptionPausedException();
      }
    });
    stubResumeActivates();

    await pumpHost(tester, targetIp: '10.0.0.7');
    await tester.tap(find.text(S.current.resumeBtn));
    await tester.pumpAndSettle();

    expect(targets, ['10.0.0.7', '10.0.0.7']);
  });

  testWidgets('dismissing the prompt does not retry the connection', (tester) async {
    var attempts = 0;
    whenConnect().thenAnswer((_) async {
      attempts++;
      throw const SubscriptionPausedException();
    });

    await pumpHost(tester);
    await tester.tap(find.text(S.current.back));
    await tester.pumpAndSettle();

    verifyNever(subscriptionStore.resumeSubscription());
    expect(attempts, 1, reason: 'no retry without a successful resume');
  });

  testWidgets('a failed resume leaves the prompt open and never retries', (tester) async {
    var attempts = 0;
    whenConnect().thenAnswer((_) async {
      attempts++;
      throw const SubscriptionPausedException();
    });
    when(subscriptionStore.resumeSubscription()).thenThrow(Exception('network'));

    await pumpHost(tester);
    await tester.tap(find.text(S.current.resumeBtn));
    await tester.pumpAndSettle();

    expect(find.text(S.current.resumeSubscriptionFailed), findsOneWidget);
    expect(find.text(S.current.resumeSubscriptionTitle), findsOneWidget);
    expect(attempts, 1);
  });

  testWidgets('an active subscription connects without a prompt', (tester) async {
    whenConnect().thenAnswer((_) async {});

    await pumpHost(tester);

    expect(find.text(S.current.resumeSubscriptionTitle), findsNothing);
    verify(
      vpnStore.manageConnection(
        location: _location,
        intent: anyNamed('intent'),
        targetIp: anyNamed('targetIp'),
      ),
    ).called(1);
  });
}

class _Host extends HookConsumerWidget {
  const _Host({this.targetIp});

  final String? targetIp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toggle = useHandleToggleConnection();
    return ElevatedButton(
      onPressed: () async => toggle(location: _location, targetIp: targetIp),
      child: const Text('toggle'),
    );
  }
}
