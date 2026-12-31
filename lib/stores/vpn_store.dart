import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/discovery/block_signal.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/tunnel_switch_faults.dart';
import 'package:mysterium_vpn/stores/vpn_error.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:talker/talker.dart';
import 'package:vpn_api/vpn_api.dart';

part 'vpn_store.g.dart';

/// Analytics `trigger` values for [VpnStore.setupTunnel]: the permission-dialog
/// funnel vs the Windows paths that set the tunnel up without a dialog.
const String tunnelSetupTriggerAuto = 'auto';
const String tunnelSetupTriggerPermissionFlow = 'permission_flow';

/// How long the store waits on the platform during a teardown, and how often it
/// polls while waiting. Bounded on purpose: a platform that never answers used
/// to wedge the toggle for the rest of the process.
// Short: on a switch the user is unprotected for as long as the wait overshoots.
const _teardownPollInterval = Duration(milliseconds: 50);
const _teardownDeadline = Duration(seconds: 10);

/// How often a stop looks for a tunnel that was just started, at [_teardownPollInterval].
const _startPolls = 20;

/// The latest start each repository was asked for. The stores of two sessions share a repository.
final _latestStart = Expando<Object>();

/// The limit on each step of an engine's start, and on a connect's wait for a check of the tunnel.
const _engineStartDeadline = Duration(seconds: 10);

/// What a connect asks for; put back when the connect fails without replacing the session.
typedef _ConnectRequest = ({
  VPNLocation? requested,
  String? targetIp,
  VPNLocation? connecting,
  UserIntent? intent,
});

class VpnStore = _VpnStore with _$VpnStore;

abstract class _VpnStore extends VpnGuard with Store {
  _VpnStore({
    required ExternalApiService externalApiService,
    required ConnectionUpdates connectionUpdates,
    required LocationsStore locationsStore,
    required LocationsService locationsService,
    required super.subscriptionStore,
    required Talker logger,
    required AnalyticsStore analyticsStore,
    required super.authSessionStore,
    required RealIPInfoStore realIPInfo,
    required DNSStore dnsStore,
    required RefreshIPStore refreshIPStore,
    required RecentLocationsStore recentLocationsStore,
    required LocationsQueryStore locationsQueryStore,
    required UnavailableLocationsStore unavailableLocationsStore,
    required UserIntentsStore userIntentsStore,
    required ConnectionsLimitStore connectionsLimitStore,
    required WireguardRepository wireguardRepository,
    required OpenVpnRepository openVpnRepository,
    required VlessRepository vlessRepository,
    required ConnectionDecisionStore connectionDecisionStore,
    required VpnProtocolStore protocolStore,
    required IpRefreshExhaustionStore ipRefreshExhaustionStore,
    required IpRefreshCooldownStore ipRefreshCooldownStore,
    required UdpBlockedSuggestionStore udpBlockedSuggestionStore,
    required RemoteConfigStore remoteConfigStore,
    required ConnectionSettingsRepository settings,
  }) : _settings = settings,
       _remoteConfigStore = remoteConfigStore,
       _externalApiService = externalApiService,
       _connectionUpdates = connectionUpdates,
       _locationsStore = locationsStore,
       _connectionsLimitStore = connectionsLimitStore,
       _analyticsStore = analyticsStore,
       _authSessionStore = authSessionStore,
       _realIPInfo = realIPInfo,
       _logger = logger,
       _dnsStore = dnsStore,
       _refreshIPStore = refreshIPStore,
       _recentLocationsStore = recentLocationsStore,
       _locationsService = locationsService,
       _locationsQueryStore = locationsQueryStore,
       _unavailableLocationsStore = unavailableLocationsStore,
       _userIntentsStore = userIntentsStore,
       _protocolStore = protocolStore,
       _wireguardRepository = wireguardRepository,
       _openVpnRepository = openVpnRepository,
       _vlessRepository = vlessRepository,
       _engine = _Engine(protocolStore.protocol),
       _connectionDecisionStore = connectionDecisionStore,
       _ipRefreshExhaustionStore = ipRefreshExhaustionStore,
       _ipRefreshCooldownStore = ipRefreshCooldownStore,
       _udpBlockedSuggestionStore = udpBlockedSuggestionStore {
    _init();
  }

  // Services & Repositories
  final ExternalApiService _externalApiService;
  final ConnectionUpdates _connectionUpdates;
  final WireguardRepository _wireguardRepository;
  final OpenVpnRepository _openVpnRepository;
  final VlessRepository _vlessRepository;
  final Talker _logger;

  /// The engine in use; the store's pick can be ahead of it during a switch.
  _Engine _engine;

  VpnRepository get _vpnRepository => _repositoryOf(_engine);

  // Stores
  final LocationsStore _locationsStore;
  final AnalyticsStore _analyticsStore;
  final AuthSessionStore _authSessionStore;
  final RealIPInfoStore _realIPInfo;
  final RecentLocationsStore _recentLocationsStore;
  final LocationsQueryStore _locationsQueryStore;
  final UnavailableLocationsStore _unavailableLocationsStore;
  final UserIntentsStore _userIntentsStore;
  final LocationsService _locationsService;
  final DNSStore _dnsStore;
  final RefreshIPStore _refreshIPStore;
  final ConnectionsLimitStore _connectionsLimitStore;
  final ConnectionDecisionStore _connectionDecisionStore;
  final VpnProtocolStore _protocolStore;
  final IpRefreshExhaustionStore _ipRefreshExhaustionStore;
  final IpRefreshCooldownStore _ipRefreshCooldownStore;
  final UdpBlockedSuggestionStore _udpBlockedSuggestionStore;
  final RemoteConfigStore _remoteConfigStore;

  // State
  final Stopwatch _stopwatch = Stopwatch();
  final ConnectionSettingsRepository _settings;
  StreamSubscription<VpnConnectionStatus>? _connectionStatusStream;
  ReactionDisposer? _authReactionDisposer;
  ReactionDisposer? _protocolReactionDisposer;
  ReactionDisposer? _connectedReactionDisposer;
  ReactionDisposer? _subscriptionReactionDisposer;

  /// Bumped whenever a new connection is established, so an in-flight update
  /// from the previous one can tell that it is stale.
  int _connectionSession = 0;

  /// The latest protocol apply; each waits for the one before, so the last pick wins.
  Completer<void> _protocolApply = Completer<void>()..complete();

  /// Bumped per pick the store holds, so an apply a later pick overtook can tell.
  int _protocolPicks = 0;

  @readonly
  VpnConnection? _vpnConnection;

  @readonly
  VpnConfig? _vpnConfig;

  /// The engine the last config was fetched for.
  _Engine? _configEngine;

  /// Whether a teardown was asked for since the connect in flight began.
  bool _connectCalledOff = false;

  /// How often one was asked for, for a switch of the protocol that connects again only later.
  int _callOffs = 0;

  /// Whether the connect in flight has a config that nobody waits for any more, or whose session is
  /// over.
  bool get _configUnwanted =>
      _connectCalledOff || _engine != _configEngine || _backendSession == null;

  /// The session of the latest config or of a tunnel found up, until the backend hears that it is
  /// over.
  Object? _backendSession;

  /// Whether a cancelled connect left the end of its session to the stop under way.
  bool _endLeftToStop = false;

  /// How many stops of a tunnel are under way.
  int _stopping = 0;

  /// Whether the session this store was made for is over. A connect can outlive it.
  bool _disposed = false;

  @readonly
  VpnConnectionStatus _connectionStatus = VpnConnectionStatus.disconnected;

  /// When the current tunnel session reached the connected state. Persisted so
  /// a session that outlives an app restart keeps its original start time.
  /// Null while disconnected.
  @readonly
  DateTime? _connectedAt;

  /// The disconnect notification still in flight, if any.
  Future<void>? _disconnectNotice;

  /// Why the last teardown happened. Reset to [VpnDisconnectReason.user] on connect.
  @readonly
  VpnDisconnectReason _disconnectReason = VpnDisconnectReason.user;

  /// Increments each time a user-initiated connection reaches the connected
  /// state. Excludes IP refresh / automatic fallback reconnections. Observed
  /// by the residential-IP education trigger to detect a fresh connect.
  @readonly
  int _userConnectEpoch = 0;

  /// Advances where the success haptic fires; unlike [_userConnectEpoch], counts refreshes.
  @readonly
  int _connectCompletedEpoch = 0;

  /// One per connect handed to the platform; its next `connected` is the outcome.
  Object? _pendingConnect;

  /// Whether the platform is still to answer the start that the connect in flight asked for.
  bool _startUnanswered = false;

  @readonly
  VPNLocation? _connectingLocation;

  /// Location the user explicitly requested (country or city), preserved across
  /// IP refresh so a country keeps rotating country-wide. In-memory only.
  @readonly
  VPNLocation? _requestedLocation;

  /// Target IP of the current favorite-IP connection, kept so a protocol
  /// switch can reconnect to the same exit. In-memory only.
  String? _requestedTargetIp;

  /// Fingerprint of what the running tunnel was brought up with, persisted; null if unknown.
  String? _tunnel;

  /// Whether [_tunnel] was read back from a previous run.
  bool _tunnelRestored = false;

  /// Whether the tunnel has been up since the last connect began; it may be `connecting` again.
  bool _tunnelWasUp = false;

  /// The switch in flight, when it began on a live tunnel.
  _TunnelSwitch? _switch;

  /// The closest region per IP type, as measured with no tunnel up.
  final Map<IPType, ConnectionRegion> _measuredRegions = {};

  /// Set by the health check: such a tunnel is not trusted to carry the next fetch.
  bool _tunnelDegraded = false;

  /// Armed from the QA toolbox, and idle otherwise.
  final _switchFaults = TunnelSwitchFaults();

  @readonly
  ObservableFuture<VPNLocation?>? _fetchLocationFuture;

  @readonly
  ObservableFuture<VpnConfig>? _fetchConfigFuture;

  @readonly
  ObservableFuture<void>? _resetAppFuture;

  @observable
  bool _isDeviceLimitErrorShown = false;

  /// The toggle currently running, for the whole of [manageConnection] —
  /// including the guard and tunnel checks that precede any future or status
  /// reporting loading, where a second tap would otherwise start a parallel
  /// attempt. Carries the action so the UI can name what it is waiting on.
  @observable
  ConnectionAction? _inFlightAction;

  /// A switch through the live tunnel in flight; the status never leaves `connected` for it.
  @observable
  bool _isSwitching = false;

  // Computed Properties
  @computed
  VpnConnectionStatus get vpnStatus => _connectionStatus == VpnConnectionStatus.unknown
      ? VpnConnectionStatus.disconnected
      : _connectionStatus;

  @computed
  bool get isConnected =>
      _connectionStatus == VpnConnectionStatus.connected &&
      _fetchConfigFuture?.status != FutureStatus.pending &&
      !_isSwitching;

  @computed
  bool get isLoading =>
      _inFlightAction != null ||
      _connectionStatus == VpnConnectionStatus.connecting ||
      isFetchingConfig ||
      isFetchingLocation ||
      _connectionStatus == VpnConnectionStatus.disconnecting;

  /// Whether the work in flight is a teardown. The platform reports nothing
  /// between the tap and its first status event, and [isLoading] is already
  /// true — without the action the card relabels itself "Connecting" there.
  @computed
  bool get isDisconnecting =>
      _connectionStatus == VpnConnectionStatus.disconnecting ||
      _inFlightAction == ConnectionAction.disconnect;

  @computed
  bool get isFetchingLocation => _fetchLocationFuture?.status == FutureStatus.pending;

  @computed
  bool get isFetchingConfig => _fetchConfigFuture?.status == FutureStatus.pending;

  @computed
  VPNLocation? get location =>
      (_isSwitching ? _connectingLocation : null) ??
      _vpnConnection?.location ??
      _connectingLocation;

  /// IP-pool count to show under the refresh icon while connected: the country
  /// total when connected via a country, the city count when via a city. Falls
  /// back to the resolved location's count when the requested one is unknown
  /// (e.g. a recent location without a node count).
  @computed
  int get connectedIpPoolCount => _requestedLocation?.nodeCount ?? location?.nodeCount ?? 0;

  @computed
  VPNLocation? get potentialLocation => _connectionDecisionStore.potentialLocation;

  bool get isDeviceLimitErrorShown => _isDeviceLimitErrorShown;

  @action
  void markDeviceLimitErrorAsShown() {
    _isDeviceLimitErrorShown = true;
  }

  // ==================== Initialization ====================

  @action
  Future<void> _init() async {
    _authReactionDisposer = reaction<AuthStatus>(
      (_) => _authSessionStore.status,
      _handleAuthStatusChange,
      fireImmediately: true,
      equals: (p0, p1) => p0?.name == p1?.name,
    );

    // Set up protocol change reaction
    _protocolReactionDisposer = reaction<ProtocolType>((_) => _protocolStore.protocol, _followPick);

    _connectedReactionDisposer = reaction<bool>(
      (_) => _connectionStatus == VpnConnectionStatus.connected,
      _handleConnectedChange,
    );

    // Drop the tunnel when the subscription stops granting access (cancelled,
    // expired or paused). Reported as app-initiated so it never arms the
    // review prompt.
    _subscriptionReactionDisposer = reaction<bool>(
      (_) => subscriptionGrantsVpnAccess,
      _handleSubscriptionAccessChange,
    );
  }

  void _handleSubscriptionAccessChange(bool grantsAccess) {
    if (grantsAccess) {
      return;
    }
    // The status knows nothing of a connect that has no tunnel yet.
    if (_inFlightAction == null &&
        _pendingConnect == null &&
        _connectionStatus != VpnConnectionStatus.connected &&
        _connectionStatus != VpnConnectionStatus.connecting) {
      return;
    }
    disconnectTunnel(reason: VpnDisconnectReason.appInitiated).ignore();
  }

  @action
  void _handleConnectedChange(bool connected) {
    if (!connected) {
      _connectedAt = null;
      _settings.clearConnectedAt().ignore();
      return;
    }
    _tunnelWasUp = true;
    // One that comes up while it is stopped, or after its connect was called off, is no session.
    if (_stopping == 0 && !(_connectCalledOff && _inFlightAction != null)) {
      _disconnectReason = VpnDisconnectReason.user;
    }
    // A stamp persisted by a previous run means this session was already up
    // before launch — keep its original start time so the clock survives
    // restarts. In-run connects find no stamp (disconnect removes it).
    final stored = _settings.connectedAt();
    if (stored != null) {
      _connectedAt = stored;
    } else {
      _connectedAt = DateTime.now();
      _settings.setConnectedAt(_connectedAt!).ignore();
    }
  }

  /// Counts [attempt] at its first `connected` if it is still pending; recoveries stay silent.
  void _settleConnect(Object? attempt) {
    if (attempt != null && identical(attempt, _pendingConnect)) {
      _pendingConnect = null;
      _connectCompletedEpoch++;
    }
  }

  /// Exhaustive so a new [ProtocolType] fails to compile rather than silently
  /// falling back to another protocol's repository.
  VpnRepository _repositoryOf(_Engine engine) => switch (engine.protocol) {
    ProtocolType.wireguard => _wireguardRepository,
    ProtocolType.openvpn => _openVpnRepository,
    ProtocolType.vless => _vlessRepository,
  };

  /// Swaps [_vpnRepository] to match [protocol], tearing down any live tunnel
  /// first. Idempotent: returns immediately when the repository already
  /// matches, which is what lets the protocol reaction and an explicit
  /// caller both run without doubling the work.
  ///
  /// Returns false when a later pick overtook it.
  @action
  Future<bool> _applyProtocol(
    ProtocolType protocol, {
    VpnDisconnectReason reason = VpnDisconnectReason.user,
    bool stored = true,
    bool beforeConnect = false,
  }) async {
    if (stored) {
      _protocolPicks++;
    }
    final pick = _protocolPicks;
    bool overtaken() => pick != _protocolPicks;
    final earlier = _protocolApply.future;
    final settled = _protocolApply = Completer<void>();
    try {
      await earlier;
      if (overtaken()) {
        return false;
      }
      final previous = _engine;
      if (protocol == previous.protocol && !previous.startFailed) {
        _logger.info('Protocol is already set to: ${protocol.name}, no change needed');
        return true;
      }
      _logger.info('Protocol changed to: ${protocol.name}');

      // The connect in flight counts as loading, so only the status tells there.
      final tunnelUp = beforeConnect
          ? vpnStatus != VpnConnectionStatus.disconnected
          : isConnected || isLoading;
      if (tunnelUp || _pendingConnect != null) {
        _logger.info('Disconnecting before protocol switch');
        if (_startUnanswered) {
          // It would count the tunnel that goes down here as its own.
          _connectCalledOff = true;
        }
        try {
          await _tearDown(reason: reason);
        } catch (e, stackTrace) {
          if (!beforeConnect) {
            rethrow;
          }
          // Failing again, it would keep the connect on the engine the user left.
          _logger.warning('Teardown before a connect failed, switching anyway', e, stackTrace);
        }
        if (overtaken()) {
          return false;
        }
      }

      final engine = _engine = _Engine(protocol);
      try {
        await _startEngine(engine);
      } catch (_) {
        if (stored) {
          // A new one, so that what is left of this start ends.
          _engine = _Engine(protocol)..startFailed = true;
        } else {
          // The store still names the previous one, and its tunnel is down.
          _engine = previous;
          _connectionStatus = VpnConnectionStatus.disconnected;
        }
        rethrow;
      }
      return !overtaken();
    } finally {
      settled.complete();
    }
  }

  /// Applies the stored pick; its callers cannot act on a failure, so it is only logged.
  Future<void> _followPick(ProtocolType protocol, {bool beforeConnect = false}) async {
    try {
      await _applyProtocol(
        protocol,
        reason: beforeConnect ? VpnDisconnectReason.reconnect : VpnDisconnectReason.user,
        beforeConnect: beforeConnect,
      );
    } catch (e, stackTrace) {
      _logger.warning('Switching to ${protocol.name} failed', e, stackTrace);
    }
  }

  /// Persists [protocol], swaps the repository, and restores the session the
  /// user had: same location, intent and target IP.
  ///
  /// A failed reconnect surfaces through `connectionError` like any other connect failure.
  /// Throws if [protocol] fails to start, leaving the previous one selected, unless overtaken.
  @action
  Future<ProtocolSwitchOutcome> switchProtocolAndReconnect(ProtocolType protocol) async {
    // Captured up front — the teardown inside _applyProtocol clears all three.
    final wasConnected = isConnected;
    final location = _sessionRetargetLocation;
    final intent = _userIntentsStore.userIntent;
    final targetIp = _requestedTargetIp;
    final callOffs = _callOffs;

    // _userConnectEpoch only advances in _logConnectionSuccess, so it is the
    // one signal that distinguishes a completed connect from a failed one —
    // _vpnConnection still holds the previous session after a failed attempt.
    Future<bool> reconnect() async {
      if (callOffs != _callOffs) {
        return false;
      }
      final epochBefore = _userConnectEpoch;
      try {
        await manageConnection(
          location: location,
          intent: intent,
          targetIp: targetIp,
          isSessionRestore: true,
          source: ConnectSource.protocolSwitch,
        );
      } catch (e, stackTrace) {
        // With another protocol picked by now, it says nothing about this one.
        if (_protocolStore.protocol == protocol) {
          rethrow;
        }
        _logger.warning('Reconnect after a protocol switch failed', e, stackTrace);
      }
      // A connect the user tapped makes that call a no-op, and stands in for it.
      await asyncWhen((_) => _inFlightAction == null);
      return _userConnectEpoch > epochBefore;
    }

    // Swap before persisting: _applyProtocol owns the teardown, and the reaction
    // that setProtocol then fires hits its idempotent guard instead of racing.
    // App-initiated, not user: ReviewPromptStore treats a `user` teardown as a
    // completed session and would ask for a review right after a failed network.
    final picks = _protocolPicks;
    final bool applied;
    try {
      applied = await _applyProtocol(
        protocol,
        reason: VpnDisconnectReason.appInitiated,
        stored: false,
      );
    } catch (e, stackTrace) {
      if (picks == _protocolPicks) {
        rethrow;
      }
      // Overtaken, so it only matters if it rules out later offers.
      _logger.warning('Switching to ${protocol.name} failed after a later pick', e, stackTrace);
      _udpBlockedSuggestionStore.onOpenVpnError(e);
      return ProtocolSwitchOutcome.superseded;
    }
    if (!applied) {
      return ProtocolSwitchOutcome.superseded;
    }
    await _protocolStore.setProtocol(protocol);
    final selected = _protocolStore.protocol;
    if (selected != protocol) {
      // Turned down, e.g. its flag went off while the offer was open.
      final restored = await _applyProtocol(selected, reason: VpnDisconnectReason.appInitiated);
      if (restored && wasConnected) {
        await reconnect();
      }
      return ProtocolSwitchOutcome.superseded;
    }

    final reconnected = !wasConnected || await reconnect();
    // A pick made during the reconnect took over, whether or not the connect landed.
    if (_protocolStore.protocol != protocol) {
      return ProtocolSwitchOutcome.superseded;
    }
    return reconnected ? ProtocolSwitchOutcome.switched : ProtocolSwitchOutcome.notReconnected;
  }

  /// Starts [engine] within a limit, as later picks wait on it.
  Future<void> _startEngine(_Engine engine) async {
    if (_authSessionStore.status != AuthStatus.authenticated) {
      return;
    }
    final name = engine.protocol.name;
    await _repositoryOf(engine).init().timeout(
      _engineStartDeadline,
      onTimeout: () => throw TimeoutException('$name did not start', _engineStartDeadline),
    );
    await _initTunnel(engine).timeout(
      _engineStartDeadline,
      onTimeout: () =>
          throw TimeoutException('$name tunnel check did not return', _engineStartDeadline),
    );
  }

  Future<void> _awaitQueuedApplies() async {
    while (!_protocolApply.isCompleted) {
      await _protocolApply.future;
    }
  }

  /// Waits out queued applies, then applies a pick that none of them did, and again if overtaken.
  Future<void> _catchUpWithPick() async {
    int? tried;
    while (true) {
      await _awaitQueuedApplies();
      final selected = _protocolStore.protocol;
      final caughtUp = selected == _engine.protocol && !_engine.startFailed;
      // Once per pick, or one that keeps failing would never end.
      if (caughtUp || tried == _protocolPicks) {
        return;
      }
      final followed = _followPick(selected, beforeConnect: true);
      tried = _protocolPicks;
      await followed;
    }
  }

  Future<void> _handleAuthStatusChange(AuthStatus status) async {
    if (status == AuthStatus.authenticated) {
      final engine = _engine;
      await _repositoryOf(engine).init();
      try {
        await _initTunnel(engine);
      } catch (e) {
        _logger.handle(e);
      }
    }
  }

  /// Stops at the first step that finds [engine] replaced, as the new one has its own check.
  @action
  Future<void> _initTunnel(_Engine engine) async {
    final isConfigured = await _repositoryOf(engine).isTunnelConfigured();
    if (engine != _engine) {
      return;
    }
    if (isConfigured) {
      await _setupAndListenToConnectionStatus(engine);
    } else if (Platform.isWindows) {
      await setupTunnel();
    }
  }

  Future<void> disposeStore() async {
    if (_inFlightAction != null && !_disposed) {
      _vpnRepository.callOffWaitingStart();
    }
    _disposed = true;
    _connectCalledOff = true;
    if (_inFlightAction != null || _stopping > 0) {
      // When that ends, the intent may already be one of the next session.
      _userIntentsStore.userIntent = null;
    }
    await _connectionStatusStream?.cancel();
    _connectionUpdates.dispose();
    _authReactionDisposer?.call();
    _protocolReactionDisposer?.call();
    _connectedReactionDisposer?.call();
    _subscriptionReactionDisposer?.call();
  }

  // ==================== Tunnel Management ====================

  @action
  /// [trigger] separates the permission-dialog funnel from the Windows
  /// auto-setup paths, which run without a dialog.
  Future<void> setupTunnel({String trigger = tunnelSetupTriggerAuto}) async {
    final engine = _engine;
    try {
      await _repositoryOf(engine).setupTunnel();
      if (engine != _engine) {
        return;
      }
      await _setupAndListenToConnectionStatus(engine);
      _analyticsStore.logTunnelSetupSucceeded(trigger: trigger).ignore();
    } catch (e) {
      if (engine == _engine) {
        _handleTunnelSetupError(e, trigger);
      }
      rethrow;
    }
  }

  void _handleTunnelSetupError(Object e, String trigger) {
    final errorType = tunnelSetupErrorOf(e);

    _analyticsStore
        .logTunnelSetupFailed(reason: errorType.name.toSnakeCase, trigger: trigger)
        .ignore();
    _emitConnectionError(VpnError(errorType));
  }

  /// Stages 1-2 of the `tunnel_*` funnel, kept here with the setup outcome so
  /// the whole funnel is defined in one place.
  void onTunnelPermissionDialogShown() => _analyticsStore.logTunnelPermissionDialogShown().ignore();

  void onTunnelPermissionDecision({required bool accepted}) =>
      _analyticsStore.logTunnelPermissionDecision(accepted: accepted).ignore();

  @action
  Future<void> _setupAndListenToConnectionStatus(_Engine engine) async {
    _connectingLocation = null;
    final status = await _repositoryOf(engine).currentStatus();
    if (engine != _engine) {
      return;
    }
    // Tunnel down at launch — drop any stale connectedAt stamp left by a
    // previous run so a later connect doesn't restore it.
    if (status != VpnConnectionStatus.connected) {
      await _settings.clearConnectedAt();
      _forgetTunnel();
    } else if (_tunnel == null) {
      _tunnel = _settings.tunnelFingerprint();
      _tunnelRestored = _tunnel != null;
    }
    _connectionStatus = status;
    await _listenToConnectionStatusChanges(engine);

    await _recentLocationsStore.future;

    // A tunnel found up may have begun to reconnect since.
    final up =
        _connectionStatus == VpnConnectionStatus.connected ||
        (status == VpnConnectionStatus.connected &&
            _connectionStatus == VpnConnectionStatus.connecting);
    if (engine == _engine && up) {
      // Not awaited: a slow network can hold the lookup for longer than a start may take.
      final lookup = _resolveExistingConnection(engine);
      unawaited(lookup.catchError((Object e) => _logger.warning('IP lookup failed: $e')));
    }
  }

  Future<void> _resolveExistingConnection(_Engine engine) async {
    final location = potentialLocation;
    _connectingLocation = location;
    // What a refresh aims for, since the check below moves the location to the exit's.
    if (_inFlightAction == null) {
      _requestedLocation = location == VPNLocation.closest ? null : location;
    }

    try {
      // Tunnel was already up when the app launched: seed the exhaustion store
      // so refresh-IP presses are tracked this session (no fresh connect fired).
      _ipRefreshExhaustionStore.onConnected(location!);
      await _checkConnectionQuality(
        checkLocation: () {
          _followConnection(_vpnConfig?.id);
          _connectionUpdates.check().ignore();
          return _resolveIPAddress(location, existing: true);
        },
        location: location,
        hash: _vpnConfig?.hash ?? '',
      );
    } catch (e) {
      if (engine == _engine) {
        await _tearDown(reason: VpnDisconnectReason.appInitiated);
      }
    }
  }

  Future<void> _listenToConnectionStatusChanges(_Engine engine) async {
    // A protocol switch re-enters this; without the cancel the old repository's
    // listener stays live and keeps polling the wrong platform channel. Awaited
    // so the old listener can't clobber _connectionStatus after the swap.
    await _connectionStatusStream?.cancel();
    if (engine != _engine) {
      return;
    }
    final stream = _repositoryOf(engine).statusStream();
    _connectionStatusStream = stream.listenSafely(logger: _logger, context: 'Tunnel status', (
      status,
    ) async {
      // Taken before the poll: an answer to one begun before a connect says nothing about it.
      final attempt = _pendingConnect;
      // The stream can deliver a stale non-connected event while the tunnel is
      // already connected (race between the connect handshake and the status
      // stream). Poll the real status and short-circuit so we don't clobber
      // the connected state with a delayed transitional event.
      final checkStatus = await _repositoryOf(engine).currentStatus();
      // The one picked since may have a session of its own, which this says nothing about.
      if (engine != _engine && _engine.listening) {
        return;
      }
      if (checkStatus == VpnConnectionStatus.connected) {
        // The reaction misses it if the status is still `connected` from the last tunnel.
        _tunnelWasUp = true;
        _connectionStatus = checkStatus;
        _settleConnect(attempt);
        return;
      }
      if (status == VpnConnectionStatus.connected) {
        _tunnelWasUp = true;
        _settleConnect(attempt);
      }
      final tornDown =
          status == VpnConnectionStatus.disconnecting || status == VpnConnectionStatus.disconnected;
      // Already starting again (a connect restarted the service): that teardown is stale.
      if (tornDown && checkStatus == VpnConnectionStatus.connecting) {
        _connectionStatus = checkStatus;
        return;
      }
      if (status == VpnConnectionStatus.disconnecting) {
        _dropConnection();
        // A teardown cannot start from `disconnected`, so the event is stale.
        // Writing it re-sticks the UI with nothing left to clear it.
        if (_connectionStatus == VpnConnectionStatus.disconnected) {
          return;
        }
      } else if (status == VpnConnectionStatus.disconnected &&
          (_tunnelWasUp || _connectionStatus == VpnConnectionStatus.connected)) {
        // Not before it was up: Android OpenVPN repeats `disconnected` into the next connect.
        _dropConnection();
      }
      _connectionStatus = status;
    });
    engine
      ..listening = true
      ..startFailed = false;
  }

  /// For a tunnel that went down: nothing that comes for it counts any more.
  void _dropConnection() {
    _connectionUpdates.cancel();
    _vpnConnection = null;
  }

  /// Byte counters from whichever protocol is active — `_vpnRepository` is
  /// swapped on protocol change, so no selection logic is duplicated here.
  Future<TunnelStats?> tunnelStatistics() => _vpnRepository.tunnelStatistics();

  Future<VpnConnectionStatus> checkTunnelStatus() async {
    try {
      return await _vpnRepository.currentStatus().timeout(_engineStartDeadline);
    } on TimeoutException {
      // Not `unknown`, which a connect goes on from.
      rethrow;
    } catch (e, stackTrace) {
      // Polled during teardown, where reporting inline is what pins the main thread.
      _logger.warning('Tunnel status check failed', e, stackTrace);
      return VpnConnectionStatus.unknown;
    }
  }

  // ==================== Connection Management ====================

  /// What [manageConnection] does with this request; null while another action runs.
  ConnectionAction? toggleActionFor({
    VPNLocation? location,
    UserIntent? intent,
    String? targetIp,
    bool refreshIP = false,
  }) => _inFlightAction != null
      ? null
      : _connectionDecisionStore.determineToggleAction(
          currentStatus: _connectionStatus,
          currentLocation: _vpnConnection?.location,
          requestedLocation: location,
          requestedIntent: intent,
          isRefreshIP: refreshIP,
          requestedTargetIp: targetIp,
          currentIp: _vpnConnection?.connectionIP,
        );

  /// [source] is where the user started this from; a refresh is always [ConnectSource.ipRefresh].
  @action
  Future<void> manageConnection({
    VPNLocation? location,
    UserIntent? intent,
    bool isRetrying = false,
    bool refreshIP = false,
    bool isSessionRestore = false,
    String? targetIp,
    ConnectSource? source,
  }) async {
    final action = toggleActionFor(
      location: location,
      intent: intent,
      targetIp: targetIp,
      refreshIP: refreshIP,
    );
    if (action == null) {
      return;
    }
    _inFlightAction = action;
    try {
      switch (action) {
        case ConnectionAction.disconnect:
          await disconnectTunnel(reason: VpnDisconnectReason.user);
          break;

        case ConnectionAction.connect:
        case ConnectionAction.reconnect:
          await _startConnection(
            location: location,
            intent: intent,
            isRetrying: isRetrying,
            refreshIP: refreshIP,
            isSessionRestore: isSessionRestore,
            targetIp: targetIp,
            source: source,
          );
          break;

        case ConnectionAction.refreshIP:
          await _startConnection(refreshIP: true, location: _sessionRetargetLocation);
          break;
      }
    } finally {
      _inFlightAction = null;
    }
  }

  /// Puts the live session through a connect, for settings a running tunnel cannot take.
  /// Logs the tap too, as only it knows what is asked for.
  @action
  Future<void> reconnectSession({required ConnectSource source}) async {
    if (!isConnected || _inFlightAction != null) {
      return;
    }
    // The backend picks the place for a purpose, and another one for each new IP.
    final intent = _requestedLocation == null && !_refreshIPStore.refreshIPConnection
        ? _userIntentsStore.userIntent
        : null;
    final location = intent == null ? _sessionRetargetLocation : null;
    _analyticsStore.logConnect(location, source: source, intent: intent).ignore();
    _inFlightAction = ConnectionAction.reconnect;
    try {
      await _startConnection(
        location: location,
        intent: intent,
        targetIp: _sessionTargetIp,
        isSessionRestore: true,
        source: source,
      );
    } finally {
      _inFlightAction = null;
    }
  }

  /// The favorite IP asked for, unless a refresh or the backend has moved the session off it.
  String? get _sessionTargetIp {
    final ip = _vpnConnection?.connectionIP ?? '';
    return ip.isEmpty || ip == _requestedTargetIp ? _requestedTargetIp : null;
  }

  @action
  Future<void> _startConnection({
    VPNLocation? location,
    bool refreshIP = false,
    bool isRetrying = false,
    bool isSessionRestore = false,
    UserIntent? intent,
    String? targetIp,
    ConnectSource? source,
  }) async {
    _connectCalledOff = _disposed;
    // It would take the new tunnel and the new session for its own.
    while (_stopping > 0) {
      await Future<void>.delayed(_teardownPollInterval);
    }
    _endLeftToStop = false;
    // Restoring a live session is never gated: the tunnel is proof enough, and
    // blocking it would strand a user whose plan changed mid-session.
    final gatePlan = !refreshIP && !isSessionRestore;
    // Ahead of the prerequisites so a gated location costs no permission prompt.
    if (gatePlan) {
      checkPlanSupportsLocation(location);
    }
    await _catchUpWithPick();
    // Labelled with the engine it started on, even if a pick swaps it midway.
    final engine = _engine.protocol;
    try {
      await _validateConnectionPrerequisites();
    } on TunnelCheckFailedException {
      // Already shown through connectionError.
      return;
    } on ApiException catch (e) {
      if (!_connectCalledOff) {
        _failBeforeAttempt(e);
      }
      return;
    }
    if (gatePlan) {
      // The plan is often unknown on the way in, so decide again on the config.
      await awaitPlanResolution();
      checkPlanSupportsLocation(location);
    }
    if (_connectCalledOff) {
      return;
    }
    final previous = _currentRequest();
    try {
      await _prepareConnection(location, intent, refreshIP, targetIp);
    } on ApiException catch (e) {
      if (_connectCalledOff) {
        _handleOperationCancelled();
      } else {
        _restoreRequest(previous);
        _failBeforeAttempt(e);
      }
      return;
    }

    if (_connectingLocation == null && _userIntentsStore.userIntent == null) {
      return;
    }

    _switch = null;
    final startedFrom = refreshIP ? ConnectSource.ipRefresh : source;
    var succeeded = false;
    try {
      await _executeConnection(refreshIP, targetIp: targetIp);
      _logConnectionSuccess(refreshIP, protocol: engine, source: startedFrom, intent: intent);
      succeeded = true;
    } on OperationCancelledException {
      _handleOperationCancelled();
    } catch (e, stackTrace) {
      if (_connectCalledOff) {
        // The teardown may be what made it fail.
        _logger.warning('Connect failed after it was called off', e, stackTrace);
        _handleOperationCancelled();
      } else {
        _handleConnectFailure(e, stackTrace, protocol: engine, source: startedFrom, intent: intent);
      }
    } finally {
      _stopwatch.stop();
      _isSwitching = false;
    }

    final attempt = _switch;
    if (attempt == null) {
      return;
    }
    if (!succeeded && attempt.sessionIntact && !_disposed) {
      // The tunnel still serves the session it had, so the request for another one is void.
      _restoreRequest(previous);
      if (attempt.killed) {
        // No switch replaced that connection, so the notice held back was a real one.
        _handleConnectionKilled();
      } else {
        if (attempt.update case final update?) {
          _applyConnectionUpdate(update, session: _connectionSession).ignore();
        }
        // An end reported during the switch was ignored.
        _connectionUpdates.check().ignore();
      }
    } else if (!succeeded && !_connectCalledOff) {
      // That session is gone, so a tunnel still up serves nothing the app can show.
      _connectionUpdates.cancel();
      await _ensureDisconnected().catchError(
        (Object e) => _logger.warning('Teardown after a failed switch failed: $e'),
      );
    }
    _switch = null;
    _analyticsStore
        .logTunnelSwitch(
          path: attempt.path,
          reason: attempt.reason,
          success: succeeded,
          fetchTime: attempt.fetch.elapsed,
          exposedTime: attempt.exposed.elapsed,
          isRefresh: refreshIP,
          restored: attempt.restored,
          protocol: engine,
        )
        .ignore();
  }

  _ConnectRequest _currentRequest() => (
    requested: _requestedLocation,
    targetIp: _requestedTargetIp,
    connecting: _connectingLocation,
    intent: _userIntentsStore.userIntent,
  );

  void _restoreRequest(_ConnectRequest request) {
    _requestedLocation = request.requested;
    _requestedTargetIp = request.targetIp;
    _connectingLocation = request.connecting;
    _userIntentsStore.userIntent = request.intent;
  }

  /// Shows a step that failed before the attempt; there is no attempt to report.
  void _failBeforeAttempt(ApiException e) {
    _logger.warning('Connect failed before the attempt: $e');
    if (connectFailureOf(e).error case final error?) {
      _emitConnectionError(error);
    }
  }

  Future<void> _validateConnectionPrerequisites() async {
    await checkVpnGuards();

    final bool isConfigured;
    try {
      isConfigured = await _vpnRepository.isTunnelConfigured().timeout(_engineStartDeadline);
    } catch (e, stackTrace) {
      // A check that failed is not a missing configuration. Treating the two
      // alike is what asked users to re-grant permission they already had.
      _logger.warning('Tunnel configuration check failed: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
      _failTunnelCheck();
    }

    if (!isConfigured) {
      if (Platform.isWindows) {
        await setupTunnel();
      } else {
        throw const TunnelSetupRequiredException();
      }
    }
    // Nothing listens to its status, so a tunnel it brought up would not show.
    if (_engine.startFailed) {
      _failTunnelCheck();
    }
  }

  /// Shows the setup error and throws; [_startConnection] stops there, the attempt catches the rest.
  Never _failTunnelCheck() {
    if (!_connectCalledOff) {
      _emitConnectionError(VpnError(VpnErrorType.tunnelSetupFailed));
    }
    throw const TunnelCheckFailedException();
  }

  @action
  Future<void> _prepareConnection(
    VPNLocation? location,
    UserIntent? intent,
    bool refreshIP,
    String? targetIp,
  ) async {
    _userIntentsStore.userIntent = intent;

    if (!refreshIP) {
      _requestedLocation = location == VPNLocation.closest ? null : location;
      _requestedTargetIp = targetIp;
    }

    _connectingLocation = _connectionDecisionStore.determineConnectingLocation(
      requestedLocation: location,
      currentLocation: _vpnConnection?.location,
      isRefreshIP: refreshIP,
      intent: intent,
    );

    if (_connectionDecisionStore.shouldResolveClosestLocation(_connectingLocation)) {
      await _resolveClosestLocation();
    }
  }

  Future<void> _resolveClosestLocation() async {
    _fetchLocationFuture = ObservableFuture(_locationsStore.findClosest(IPType.datacenter));
    final location = await _fetchLocationFuture;
    if (location != null) {
      _connectingLocation = location;
    }
  }

  Future<void> _ensureDisconnected() async {
    if (_connectCalledOff) {
      // After a new sign-in the tunnel is that session's.
      throw OperationCancelledException();
    }
    // Down already or taken down here, the session the tunnel had ends either way.
    _switch?.sessionIntact = false;
    final status = await checkTunnelStatus();
    if (_connectCalledOff) {
      throw OperationCancelledException();
    }
    // One still starting comes up on its own, so it is stopped like one that is up.
    if (status != VpnConnectionStatus.connected && status != VpnConnectionStatus.connecting) {
      return;
    }
    // The connect time never counted the teardown.
    final timed = _stopwatch.isRunning;
    _stopwatch.stop();
    await _tearDown(reason: VpnDisconnectReason.reconnect);
    await _waitForDisconnection();
    if (timed) {
      _stopwatch.start();
    }
  }

  /// Connects anyway once the deadline passes: the platform re-establishes from
  /// whatever state it is in, so giving up beats stranding the toggle.
  Future<void> _waitForDisconnection() async {
    // `timeout` abandons the wait but cannot cancel it; the loop reads this.
    var waiting = true;
    try {
      await Future.doWhile(() async {
        if (await checkTunnelStatus() == VpnConnectionStatus.disconnected) {
          return false;
        }
        await Future<void>.delayed(_teardownPollInterval);
        return waiting;
      }).timeout(_teardownDeadline);
    } on TimeoutException {
      waiting = false;
      _logger.warning(
        'Tunnel still not down after ${_teardownDeadline.inSeconds}s, connecting anyway',
      );
    }
  }

  Future<void> _executeConnection(bool refreshIP, {String? targetIp}) async {
    // It names no session, so landing after the new one would end it.
    await _disconnectNotice;
    _stopwatch
      ..reset()
      ..start();

    await _completeConnection(
      _connectingLocation,
      _userIntentsStore.userIntent,
      refreshIP,
      targetIp: targetIp,
    );
  }

  void _logConnectionSuccess(
    bool refreshIP, {
    required ProtocolType protocol,
    required ConnectSource? source,
    required UserIntent? intent,
  }) {
    _stopwatch.stop();
    if (!refreshIP) {
      _userConnectEpoch++;
    }
    if (_vpnConnection?.location != null) {
      _analyticsStore.logConnectSuccess(
        location: _vpnConnection!.location,
        time: _stopwatch.elapsed,
        isRefresh: refreshIP,
        protocol: protocol,
        source: source,
        intent: intent,
      );
      if (refreshIP) {
        // At the limit the backend keeps the IP, so nothing was used up.
        if ((_vpnConfig?.uniqueIpsTtl ?? 0) <= 0) {
          _ipRefreshExhaustionStore.registerRefresh(connectedIpPoolCount);
        }
      } else {
        _ipRefreshExhaustionStore.onConnected(_requestedLocation ?? _vpnConnection!.location);
      }
    }
  }

  // ==================== Error Handling ====================

  /// One-shot connection failure for the UI to translate + display. The UI
  /// consumes it (via [consumeConnectionError]) after showing. Kept
  /// translation-free here so presentation stays in the view layer.
  @readonly
  VpnError? _connectionError;

  @action
  // ignore: use_setters_to_change_properties
  void _emitConnectionError(VpnError error) => _connectionError = error;

  @action
  void consumeConnectionError() => _connectionError = null;

  void _handleOperationCancelled() {
    if (_backendSession != null) {
      if (_stopping > 0) {
        // It finds out whether there is a tunnel, and fails if it cannot stop it.
        _endLeftToStop = true;
      } else if (vpnStatus == VpnConnectionStatus.disconnected) {
        // A tunnel that stays up keeps its session.
        _endSession();
      }
    }
    if (!_disposed) {
      _userIntentsStore.userIntent = null;
    }
    _logger.info('Operation cancelled by user');
  }

  void _handleConnectFailure(
    Object e,
    StackTrace stackTrace, {
    required ProtocolType protocol,
    required ConnectSource? source,
    required UserIntent? intent,
  }) {
    _pendingConnect = null;
    _userIntentsStore.userIntent = null;
    // A failed tunnel check was shown and logged where it failed.
    if (e is! TunnelCheckFailedException) {
      _logger.handle(e, stackTrace);
      Sentry.captureException(e, stackTrace: stackTrace);
    }
    final (:code, :label, :detail, :error) = connectFailureOf(e);
    if (error != null) {
      _emitConnectionError(error);
    }
    _analyticsStore.logConnectFailure(
      time: _stopwatch.elapsed,
      error: detail,
      errorType: e.runtimeType.toString(),
      errorCode: code,
      errorMessage: label,
      protocol: protocol,
      source: source,
      intent: intent,
    );
  }

  // ==================== Connection Completion ====================

  @action
  Future<void> _completeConnection(
    VPNLocation? location,
    UserIntent? intent,
    bool refreshIP, {
    String? targetIp,
  }) async {
    final sameTunnel = await _fetchNextConfig(
      () => fetchVpnConfiguration(
        location: location,
        intent: intent,
        refreshIP: refreshIP,
        targetIp: targetIp,
      ),
      regionUnmeasured: _regionUnmeasured(location, intent),
    );
    await _recentLocationsStore.future;

    final connectedLocation = await _resolveConnectedLocation(location);
    // Checked last: the tunnel can drop while the config is fetched.
    final keepTunnel = sameTunnel && await checkTunnelStatus() == VpnConnectionStatus.connected;
    if (!keepTunnel) {
      if (sameTunnel) {
        _switch
          ?..path = TunnelSwitchPath.reconnected
          ..reason = TunnelSwitchReason.tunnelDropped;
      }
      // The user is unprotected from here to the connect, so nothing else goes in between.
      await _ensureDisconnected();
      _switch?.exposed.start();
      await _connectToTunnel();
      _switch?.exposed.stop();
    }
    await _finalizeConnection(connectedLocation, requestedLocation: location);
    if (_configUnwanted || _stopping > 0) {
      // The tunnel went down, or goes down now, while its connection was put together.
      _dropConnection();
      throw OperationCancelledException();
    }
    // A kept tunnel has no status transition to count this; a failed IP check ended it.
    if (keepTunnel && _vpnConnection != null) {
      // It stands in for an earlier connect still waiting on its `connected`.
      _pendingConnect = null;
      _connectCompletedEpoch++;
    }

    if (_vpnConnection != null) {
      _followConnection(_vpnConfig!.id);
    }
    unawaited(_udpBlockedCheck());
  }

  /// Fetches through a live tunnel, leaving it up; true when it already runs the config.
  Future<bool> _fetchNextConfig(
    Future<VpnConfig> Function() fetch, {
    required bool regionUnmeasured,
  }) async {
    if (await checkTunnelStatus() != VpnConnectionStatus.connected) {
      _vpnConfig = await fetch();
      return false;
    }
    final attempt = _switch = _TunnelSwitch(restored: _tunnelRestored);

    final unfit = regionUnmeasured
        ? TunnelSwitchReason.regionUnmeasured
        : (_tunnelDegraded ? TunnelSwitchReason.tunnelDegraded : null);
    if (unfit != null || !_remoteConfigStore.switchThroughTunnelEnabled) {
      attempt
        ..path = TunnelSwitchPath.teardownFirst
        ..reason = unfit;
      await _ensureDisconnected();
      _vpnConfig = await attempt.timeFetch(fetch);
      return false;
    }

    _isSwitching = true;
    try {
      _switchFaults.beforeFetch();
      _vpnConfig = await attempt.timeFetch(fetch);
    } on DioException catch (e) {
      if (!_tunnelSuspect(e)) {
        rethrow;
      }
      _logger.warning('Config fetch through the tunnel failed, retrying without it: $e');
      attempt.path = TunnelSwitchPath.fallback;
      await _ensureDisconnected();
      _vpnConfig = await fetch();
      return false;
    }
    // The backend answered with a session, so the one the tunnel had is over.
    attempt.sessionIntact = false;

    final tunnel = _tunnel;
    final sameTunnel = tunnel == _fingerprint(_vpnConfig!, _dnsStore.dnsAddress);
    if (sameTunnel) {
      // Same config: the gateway already moved the exit under the live tunnel.
      attempt.path = TunnelSwitchPath.kept;
    } else {
      attempt
        ..path = TunnelSwitchPath.reconnected
        ..reason = tunnel == null
            ? TunnelSwitchReason.unknownTunnel
            : TunnelSwitchReason.configChanged;
    }
    await _switchFaults.afterAnswer(dropTunnel: _dropTunnel);
    if (sameTunnel) {
      // That connection is over; the target shows until the next one lands.
      _vpnConnection = null;
    }
    return sameTunnel;
  }

  /// No answer, or a censor's in the backend's place, may be the tunnel's fault.
  bool _tunnelSuspect(DioException e) {
    final response = e.response;
    return response == null
        ? e.gotNoAnswer
        : blockedByResponse(response.statusCode ?? 0, response.headers);
  }

  /// A region comes from pings on the user's side, which a live tunnel cannot give.
  bool _regionUnmeasured(VPNLocation? location, UserIntent? intent) =>
      ConnectionRequest(location: location, intent: intent).requiresCluster &&
      !_measuredRegions.containsKey(location?.ipType ?? IPType.datacenter);

  /// The resolver is part of it: a VLESS URI carries none.
  String _fingerprint(VpnConfig config, String dnsAddress) =>
      sha256.convert(utf8.encode('${config.type}\n$dnsAddress\n${config.config}')).toString();

  void _rememberTunnel(String fingerprint) {
    _tunnel = fingerprint;
    _tunnelRestored = false;
    _tunnelDegraded = false;
    _settings.setTunnelFingerprint(fingerprint).ignore();
  }

  void _forgetTunnel() {
    _tunnel = null;
    _tunnelRestored = false;
    _tunnelDegraded = false;
    // A switch forgets twice, and the second write would land inside the gap.
    if (_settings.tunnelFingerprint() != null) {
      _settings.clearTunnelFingerprint().ignore();
    }
  }

  /// Called by the health check, so the next switch does not wait on a tunnel that may be dead.
  void markTunnelDegraded() => _tunnelDegraded = true;

  /// The fault the QA toolbox armed for the next switch, if any.
  TunnelSwitchFault? get armedSwitchFault => _switchFaults.armed;

  /// From the QA toolbox: the next switch made while connected fails this way, once.
  void armSwitchFault(TunnelSwitchFault? fault) {
    if (fault == TunnelSwitchFault.connectHangs) {
      // It fires on a connect, which a tunnel that is kept never makes.
      _forgetTunnel();
    }
    _switchFaults.arm(fault);
  }

  /// From the QA toolbox: the next switch reconnects, as onto a tunnel the app never saw.
  void forgetRunningTunnel() => _forgetTunnel();

  /// For a QA fault: the tunnel goes down the way one dying on its own does, unseen by the store.
  Future<void> _dropTunnel() async {
    // Bounded like any teardown: a platform that never answers would hold the toggle.
    await _vpnRepository.disconnect().timeout(_teardownDeadline, onTimeout: () => true);
    await _waitForDisconnection();
  }

  @visibleForTesting
  Future<VpnConfig> fetchVpnConfiguration({
    required VPNLocation? location,
    required UserIntent? intent,
    required bool refreshIP,
    String? targetIp,
  }) async {
    final request = ConnectionRequest(location: location, intent: intent);

    final closestRegion = request.requiresCluster
        ? await _closestRegion(location?.ipType ?? IPType.datacenter)
        : null;

    IPInfo? realIpInfo;
    try {
      realIpInfo = await _realIPInfo.infoFuture;
    } catch (_) {
      // The origin country is a hint; connect without it like a lookup that found nothing.
    }
    final ipType = request.ipType(_locationsQueryStore.ipType);

    // Reset error tracking when fetching new config
    _isDeviceLimitErrorShown = false;

    if (_connectCalledOff) {
      throw OperationCancelledException();
    }
    final askedForNewIp = refreshIP || _refreshIPStore.refreshIPConnection;
    _configEngine = _engine;
    _fetchConfigFuture = ObservableFuture(
      _vpnRepository.fetchVpnConfig(
        countryOriginate: realIpInfo?.country,
        country: request.country(realIpInfo),
        city: request.city,
        ipType: ipType?.key,
        resetConnection: askedForNewIp,
        userIntent: intent?.key,
        cluster: closestRegion?.id,
        dnsAddress: _dnsStore.dnsAddress,
        targetIp: targetIp,
      ),
    );

    try {
      final config = await _fetchConfigFuture!;
      _backendSession = Object();
      _ipRefreshCooldownStore.onConnectResponse(
        config.uniqueIpsTtl,
        askedForNewIp: askedForNewIp,
        isRefresh: refreshIP,
      );
      return config;
    } on ApiException catch (e) {
      if (e.code == 2332 && location != null) {
        // A targeted (favorite IP) failure means that IP is gone, not the
        // whole country — leave the country lists untouched.
        if (targetIp == null) {
          _unavailableLocationsStore.toggleAvailability(
            VPNLocation(
              id: location.id,
              ipType: location.ipType,
              translations: location.translations,
              countryCode: location.countryCode,
              isAvailable: location.isAvailable,
            ),
            availability: false,
          );
        }
        throw UnavailableLocationException(location, targetIp: targetIp);
      }
      rethrow;
    }
  }

  Future<ConnectionRegion?> _closestRegion(IPType ipType) async {
    final measured = _measuredRegions[ipType];
    // A switch reuses it: measuring again would be through the tunnel or inside the gap.
    if (_switch != null && measured != null) {
      return measured;
    }
    final region = await _locationsService.closestRegion(ipType);
    // Through a tunnel the pings time the exit, so only one taken off it is kept.
    if (region != null && await checkTunnelStatus() == VpnConnectionStatus.disconnected) {
      _measuredRegions[ipType] = region;
    }
    return region;
  }

  Future<VPNLocation> _resolveConnectedLocation(VPNLocation? requestedLocation) async {
    final resolved = await _catalogLocation(
      city: _vpnConfig?.city,
      countryCode: _vpnConfig?.country,
      ipType: _vpnConfig?.ipType == null ? IPType.datacenter : IPType.fromKey(_vpnConfig!.ipType!),
    );

    return resolved ??
        potentialLocation ??
        (throw Exception('Could not find connected location information'));
  }

  /// Resolves a city/country pair from the locations catalog, synthesising a
  /// bare location when the catalog has no entry for it.
  Future<VPNLocation?> _catalogLocation({
    required String? city,
    required String? countryCode,
    required IPType ipType,
  }) async {
    final id = (city == null || city.isEmpty) ? countryCode : city;
    if (id == null || id.isEmpty) {
      return null;
    }

    return await _locationsStore.findById(id, countryCode: countryCode, ipType: ipType) ??
        VPNLocation(id: id, ipType: ipType, translations: const {}, countryCode: countryCode ?? id);
  }

  Future<void> _connectToTunnel() async {
    // A pick made since the checks swaps the engine, and may still be starting it.
    await _awaitQueuedApplies();
    if (_engine.startFailed) {
      _failTunnelCheck();
    }
    if (_configUnwanted) {
      throw OperationCancelledException();
    }
    final config = _vpnConfig!;
    final dnsAddress = _dnsStore.dnsAddress;
    // A pick can swap it while the tunnel starts.
    final repository = _vpnRepository;
    // A connect can fail after the platform took the config, so the old one no longer holds.
    _forgetTunnel();
    _tunnelWasUp = false;
    Future<void> connect() => repository.connect(config: config.config, dnsAddress: dnsAddress);
    final start = _pendingConnect = _latestStart[repository] = Object();
    _startUnanswered = true;
    try {
      // Only a switch that began on a live tunnel can be faulted.
      await (_switch == null
          ? connect()
          : _switchFaults.connect(
              connect,
              isDown: () async => await checkTunnelStatus() == VpnConnectionStatus.disconnected,
            ));
    } finally {
      _startUnanswered = false;
    }
    if (_configUnwanted) {
      if (await _stopTunnel(repository, starting: start)) {
        _connectionStatus = VpnConnectionStatus.disconnected;
      }
      throw OperationCancelledException();
    }
    _rememberTunnel(_fingerprint(config, dnsAddress));
  }

  Future<void> _finalizeConnection(
    VPNLocation connectedLocation, {
    VPNLocation? requestedLocation,
  }) async {
    // Recents remember what was asked for, not the node the backend assigned.
    final recentLocation = _planTargetableLocation(requestedLocation ?? connectedLocation);

    await _checkConnectionQuality(
      checkLocation: () => _updateConnectionIP(connectedLocation),
      location: connectedLocation,
      recentLocation: recentLocation,
      hash: _vpnConfig?.hash ?? '',
    );
  }

  /// Narrows a location the backend chose for us to one the plan can target.
  VPNLocation _planTargetableLocation(VPNLocation location) {
    if (planSupportsLocation(location)) {
      return location;
    }
    return _locationsStore.findParent(location) ?? location;
  }

  /// Where to aim when reusing the live session — an IP refresh or a protocol
  /// switch — narrowed to what the plan can target.
  VPNLocation? get _sessionRetargetLocation {
    final location = _requestedLocation ?? _vpnConnection?.location;
    return location == null ? null : _planTargetableLocation(location);
  }

  Future<void> _updateConnectionIP(VPNLocation connectedLocation) async {
    if (_vpnConfig?.exitIp != null) {
      _vpnConnection = _vpnConnection?.copyWith(connectionIP: _vpnConfig!.exitIp!);
      return;
    }
    await _resolveIPAddress(connectedLocation);
  }

  Future<void> _checkConnectionQuality({
    required Future<void> Function() checkLocation,
    required VPNLocation location,
    required String hash,
    VPNLocation? recentLocation,
  }) async {
    await _recentLocationsStore.add(recentLocation ?? location);
    _connectionSession++;
    _vpnConnection = VpnConnection(
      connectionIP: '',
      location: location,
      sessionId: _vpnConfig?.sessionId,
      hash: hash,
    );
    await checkLocation();
  }

  /// The lookup for an [existing] tunnel can overlap a connect, which it must not tear down.
  Future<void> _resolveIPAddress(VPNLocation? location, {bool existing = false}) async {
    final engine = _engine;
    final session = _connectionSession;
    final start = _latestStart[_vpnRepository];
    final ipAddress = await _externalApiService.getIPAddress();
    if (engine != _engine ||
        session != _connectionSession ||
        start != _latestStart[_vpnRepository]) {
      return;
    }

    if (ipAddress != null && ipAddress.isNotEmpty) {
      _vpnConnection = _vpnConnection?.copyWith(connectionIP: ipAddress);
    } else if (!(existing && _inFlightAction != null) &&
        (_vpnConnection?.connectionIP.isEmpty ?? true) &&
        !(_vpnConnection?.sessionEnded ?? false) &&
        _connectingLocation == location) {
      await _tearDown(reason: VpnDisconnectReason.user);
      _vpnConnection = null;
    }
  }

  // ==================== Disconnection ====================

  /// Also ends a connect that has no tunnel yet, which would bring one up later.
  Future<void> disconnectTunnel({required VpnDisconnectReason reason}) {
    _connectCalledOff = true;
    _callOffs++;
    return _tearDown(reason: reason);
  }

  @action
  Future<void> _tearDown({required VpnDisconnectReason reason}) async {
    if (_disposed) {
      // A tunnel that is up may be that of the next session.
      return;
    }
    if (_connectionStatus == VpnConnectionStatus.connected ||
        _connectionStatus == VpnConnectionStatus.connecting) {
      // The backend knows one for a tunnel found up, too.
      _backendSession ??= Object();
    }
    final session = _backendSession;
    final starting = _pendingConnect;
    // Cleared first: Android can report `connected` while the teardown runs.
    _pendingConnect = null;
    _disconnectReason = reason;
    _forgetTunnel();
    _switch
      ?..sessionIntact = false
      ..exposed.start();
    final teardown = Stopwatch()..start();
    final disconnectSucceeded = await _stopTunnel(_vpnRepository, starting: starting);
    _logger.info('Tunnel teardown took ${teardown.elapsedMilliseconds}ms');
    _connectionUpdates.cancel();
    if (disconnectSucceeded) {
      // The stream's final `disconnected` does not always arrive, and until it
      // does the card stays on "Disconnecting" with the toggle disabled.
      _connectionStatus = VpnConnectionStatus.disconnected;
    }

    // Another stop can have ended it already, or a config for the next one have come.
    final ended = _endLeftToStop || disconnectSucceeded && session == _backendSession;
    if (ended && reason != VpnDisconnectReason.reconnect) {
      _endSession();
    }
  }

  /// Forgets what the session asked for, and tells the backend that it is over.
  void _endSession() {
    _connectingLocation = null;
    _requestedLocation = null;
    _requestedTargetIp = null;
    _endLeftToStop = false;
    if (_disposed) {
      // The rest would hit the next session, if the user has signed in again.
      return;
    }
    _backendSession = null;
    _userIntentsStore.userIntent = null;
    _ipRefreshExhaustionStore.onDisconnected();
    // Best-effort: awaiting it held the UI on "Disconnecting" for its retries.
    _disconnectNotice = _vpnRepository.notifyApiVpnDisconnected().catchError((Object _) {});
  }

  /// Stops the tunnel of [repository]; false if there is none. For one that is still [starting] it
  /// asks until the stop is taken: Apple does not show it at once, and Windows refuses at first.
  /// Throws if Windows goes on refusing, as the tunnel can still come up.
  Future<bool> _stopTunnel(VpnRepository repository, {required Object? starting}) async {
    // `timeout` abandons the wait but cannot cancel it; the loop reads this.
    var waiting = true;
    (Object, StackTrace)? refusal;

    Future<bool> stopStarting() async {
      var looks = 0;
      // The next connect does its own teardown, and may be that of another session.
      while (waiting && looks < _startPolls && _latestStart[repository] == starting) {
        try {
          if (await repository.disconnect()) {
            return true;
          }
          looks++;
        } catch (e, stackTrace) {
          refusal = (e, stackTrace);
        }
        await Future<void>.delayed(_teardownPollInterval);
      }
      return false;
    }

    _stopping++;
    try {
      // The last unbounded await on this path: a platform channel that never
      // answers used to hold _inFlightAction, which drops every later tap.
      return await (starting == null ? repository.disconnect() : stopStarting()).timeout(
        _teardownDeadline,
        onTimeout: () {
          waiting = false;
          _logger.warning('Tunnel teardown did not return in ${_teardownDeadline.inSeconds}s');
          if (refusal case (final error, final stackTrace)) {
            Error.throwWithStackTrace(error, stackTrace);
          }
          // Counted as succeeded, since the user asked for the session to end.
          return true;
        },
      );
    } finally {
      _stopping--;
    }
  }

  // ==================== MQTT & Monitoring ====================

  /// Follows the connection's updates, each checked against the session current now.
  void _followConnection(String? connectionId) {
    final session = _connectionSession;
    _connectionUpdates.follow(
      connectionId,
      onUpdate: (update) => _applyConnectionUpdate(update, session: session),
      onKilled: _handleConnectionKilled,
      onEnded: () => _handleSessionEnded(session),
    );
  }

  @action
  Future<void> _applyConnectionUpdate(
    ConnectionMessageLocation payload, {
    required int session,
  }) async {
    // It may be about the connection a switch is asking for, so it counts only if that is refused.
    if (_isSwitching) {
      _switch?.update = payload;
      return;
    }
    final connection = _vpnConnection;
    if (connection == null || session != _connectionSession) {
      return;
    }

    // The catalog lookup can fail (locations fetch rejected while offline); the
    // renewed IP is still worth applying, so keep the location we already have.
    VPNLocation? resolved;
    try {
      resolved = await _catalogLocation(
        city: payload.city,
        countryCode: payload.country,
        ipType: connection.location.ipType,
      );
    } catch (e) {
      _logger.warning('Could not resolve renewed location, keeping current: $e');
    }

    // Re-read the connection: a disconnect or reconnect during the lookup means
    // this update belongs to a session that no longer exists, while a
    // concurrent update may have advanced the one that does.
    final current = _vpnConnection;
    if (current == null || session != _connectionSession) {
      return;
    }

    // Only a value known on both sides is evidence of a move: connectionIP is
    // empty until the exit IP lands, and sessionId is absent when the connect
    // response omitted it.
    final movedIp = current.connectionIP.isNotEmpty && payload.ip != current.connectionIP;
    final movedSession =
        payload.sessionId != null &&
        current.sessionId != null &&
        payload.sessionId != current.sessionId;
    final describesSameConnection = !movedIp && !movedSession;

    _vpnConnection = current.copyWith(
      connectionIP: payload.ip,
      location: resolved ?? current.location,
      // Optional in the payload; keep the id we already hold.
      sessionId: payload.sessionId ?? current.sessionId,
      // A renewal carries no hash and may have moved us to another provider,
      // so reporting the old one would blame the wrong node. Dropping it on
      // a repeat too would leave every report hash-less for no reason, since
      // nothing changed.
      hash: describesSameConnection ? current.hash : null,
    );

    if (movedIp) {
      _analyticsStore.logEvent(AnalyticsEvent.ipChanged);
    }
  }

  void _handleConnectionKilled() {
    // A switch replaces that connection itself, so the notice counts only if it is refused.
    if (_isSwitching) {
      _switch?.killed = true;
      return;
    }
    _connectionUpdates.cancel();
    _connectionsLimitStore.connectionLimitReached = true;
  }

  /// The tunnel stays up, so nothing leaks before the user reconnects.
  @action
  void _handleSessionEnded(int session) {
    if (session != _connectionSession || _isSwitching) {
      return;
    }
    _connectionUpdates.cancel();
    _vpnConnection = _vpnConnection?.copyWith(sessionEnded: true);
  }

  @action
  Future<void> _udpBlockedCheck() async {
    if (!_udpBlockedSuggestionStore.shouldRunCheck) {
      return;
    }

    try {
      await _vpnRepository.udpBlockedCheck();
    } on TimeoutException catch (e) {
      // No STUN reply within the probe window — the only outcome that actually
      // implicates UDP.
      _udpBlockedSuggestionStore.onUdpBlocked(e.toString());
    } catch (e) {
      // DNS lookup or socket setup failed: the probe never got far enough to
      // say anything about UDP, and the network is likely down entirely.
      _logger.warning('UDP probe inconclusive, not offering a protocol switch: $e');
    }
  }

  // ==================== App Management ====================

  @action
  Future<void> resetApp() async {
    _resetAppFuture = ObservableFuture(_vpnRepository.resetApp());
    await _resetAppFuture;
  }
}

/// An engine as started; a swap makes a new one, so work left from an earlier start can tell.
class _Engine {
  _Engine(this.protocol);

  final ProtocolType protocol;

  /// Whether the store listens to its status; until then, a tunnel it brings up does not show.
  bool listening = false;

  /// Whether it still lacks that listener after a failed start, so a connect starts it again.
  bool startFailed = false;
}

/// A switch that began on a live tunnel: what it did, and whether the old session survived.
class _TunnelSwitch {
  _TunnelSwitch({required this.restored});

  /// Whether the tunnel was one that outlived an app restart.
  final bool restored;

  /// Stays [TunnelSwitchPath.refused] unless the switch goes on past the fetch.
  TunnelSwitchPath path = TunnelSwitchPath.refused;

  TunnelSwitchReason? reason;

  /// False once the old session is gone: the backend issued another, or its tunnel went down.
  bool sessionIntact = true;

  /// Whether a kill notice came for the connection while it was being replaced.
  bool killed = false;

  /// The last exit reported while the connection was being replaced.
  ConnectionMessageLocation? update;

  /// The first config fetch.
  final Stopwatch fetch = Stopwatch();

  /// From the teardown until the next tunnel is up.
  final Stopwatch exposed = Stopwatch();

  Future<T> timeFetch<T>(Future<T> Function() run) async {
    fetch.start();
    try {
      return await run();
    } finally {
      fetch.stop();
    }
  }
}
