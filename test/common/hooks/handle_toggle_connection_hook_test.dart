import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';

const _location = VPNLocation(
  id: 'de',
  ipType: IPType.datacenter,
  translations: {},
  countryCode: 'de',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockVpnStore vpnStore;
  late MockAnalyticsStore analyticsStore;
  late MockSubscriptionStore subscriptionStore;

  void stubToggleAction(ConnectionAction action) => when(
    vpnStore.toggleActionFor(
      location: anyNamed('location'),
      intent: anyNamed('intent'),
      targetIp: anyNamed('targetIp'),
    ),
  ).thenReturn(action);

  setUp(() {
    vpnStore = MockVpnStore();
    analyticsStore = MockAnalyticsStore();
    subscriptionStore = MockSubscriptionStore();
    stubToggleAction(ConnectionAction.connect);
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
      source: anyNamed('source'),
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

  testWidgets('the retry after a resume keeps the IP and source of the tap', (tester) async {
    final targets = <String?>[];
    final sources = <ConnectSource?>[];
    whenConnect().thenAnswer((invocation) async {
      targets.add(invocation.namedArguments[#targetIp] as String?);
      sources.add(invocation.namedArguments[#source] as ConnectSource?);
      if (targets.length == 1) {
        throw const SubscriptionPausedException();
      }
    });
    stubResumeActivates();

    await pumpHost(tester, targetIp: '10.0.0.7');
    await tester.tap(find.text(S.current.resumeBtn));
    await tester.pumpAndSettle();

    expect(targets, ['10.0.0.7', '10.0.0.7']);
    expect(sources, [ConnectSource.recents, ConnectSource.recents]);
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
        source: ConnectSource.recents,
      ),
    ).called(1);
  });

  testWidgets('a switch is logged as a connect, with where it was tapped', (tester) async {
    whenConnect().thenAnswer((_) async {});
    when(vpnStore.isConnected).thenReturn(true);
    stubToggleAction(ConnectionAction.reconnect);

    await pumpHost(tester);

    verify(analyticsStore.logConnect(_location, source: ConnectSource.recents)).called(1);
    verifyNever(analyticsStore.logDisconnect(any, intent: anyNamed('intent')));
  });

  testWidgets('a tap that disconnects is logged as a disconnect', (tester) async {
    whenConnect().thenAnswer((_) async {});
    when(vpnStore.isConnected).thenReturn(true);
    stubToggleAction(ConnectionAction.disconnect);

    await pumpHost(tester);

    verify(analyticsStore.logDisconnect(_location)).called(1);
    verifyNever(
      analyticsStore.logConnect(any, source: anyNamed('source'), intent: anyNamed('intent')),
    );
  });

  testWidgets('the action logged is the one for the IP that was tapped', (tester) async {
    whenConnect().thenAnswer((_) async {});

    await pumpHost(tester, targetIp: '10.0.0.7');

    verify(vpnStore.toggleActionFor(location: _location, targetIp: '10.0.0.7')).called(1);
  });

  testWidgets('the tap is logged with where it was made', (tester) async {
    whenConnect().thenAnswer((_) async {});

    await pumpHost(tester);

    verify(analyticsStore.logConnect(_location, source: ConnectSource.recents)).called(1);
  });
}

class _Host extends HookConsumerWidget {
  const _Host({this.targetIp});

  final String? targetIp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toggle = useHandleToggleConnection();
    return ElevatedButton(
      onPressed: () async =>
          toggle(source: ConnectSource.recents, location: _location, targetIp: targetIp),
      child: const Text('toggle'),
    );
  }
}
