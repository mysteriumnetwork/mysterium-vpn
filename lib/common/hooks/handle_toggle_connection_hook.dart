part of 'hooks.dart';

Future<void> Function({
  VPNLocation? location,
  UserIntent? intent,
  AnalyticsEventSelector? selectEvent,
  String? targetIp,
})
useHandleToggleConnection() {
  final context = _rootNavigatorContext(useContext());
  final handleSubscribe = useHandleSubscribe();
  final handleSetupTunnel = useHandleSetupTunnel();
  final handleUpgradePlan = useHandleUpgradePlan();

  return useCallback(({
    VPNLocation? location,
    UserIntent? intent,
    AnalyticsEventSelector? selectEvent,
    String? targetIp,
  }) async {
    final ref = ProviderScope.containerOf(context, listen: false);
    final vpnStore = ref.read(vpnStorePOD);
    final analyticsStore = ref.read(analyticsStorePOD);

    final logEvent = vpnStore.isConnected
        ? analyticsStore.logDisconnect
        : analyticsStore.logConnect;
    logEvent(location, event: selectEvent?.call(vpnStore.isConnected), intent: intent);

    Future<void> connect() =>
        vpnStore.manageConnection(location: location, intent: intent, targetIp: targetIp);

    Future<void> connectWithRecovery() async {
      try {
        await connect();
      } on AuthenticationRequiredException catch (_) {
        if (context.mounted) {
          Beamer.of(context).beamToNamed(Routes.platformLogin.path);
        }
      } on SubscriptionPausedException catch (_) {
        if (!context.mounted) {
          return;
        }
        final resumed = await showResumeSubscriptionPrompt(context);
        if (resumed == true) {
          await connect();
        }
      } on SubscriptionRequiredException catch (_) {
        // Not awaited: the billing flow outlives this tap, so it reports its own failure.
        unawaited(
          Future.sync(handleSubscribe).catchError((Object e, StackTrace stackTrace) {
            ref.read(loggerPOD).warning('Opening the subscribe flow failed: $e', e, stackTrace);
          }),
        );
      } on PlanUpgradeRequiredException catch (_) {
        await handleUpgradePlan();
      } on TunnelSetupRequiredException catch (_) {
        final permissionsGiven = await handleSetupTunnel();
        if (permissionsGiven) {
          await connect();
        }
      }
    }

    try {
      await connectWithRecovery();
    } catch (e, stackTrace) {
      // Without this the connect aborts with no feedback at all: the store
      // reports its own failures, so anything landing here is unexpected.
      ref.read(loggerPOD).warning('Connection toggle failed: $e', e, stackTrace);
    }
  }, [handleSubscribe, handleSetupTunnel, handleUpgradePlan]);
}

// ignore: avoid_positional_boolean_parameters
typedef AnalyticsEventSelector = AnalyticsEvent Function(bool connected);

// Outlives the calling widget, so a flow can still finish once that widget is gone.
BuildContext _rootNavigatorContext(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).context;
