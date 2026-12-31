import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/stores/analytics/analytics_store.dart';
import 'package:mysterium_vpn/stores/auth/auth_session_store.dart';
import 'package:mysterium_vpn/stores/remote_config/remote_config_store.dart';
import 'package:mysterium_vpn/stores/vpn_protocol_store.dart';

part 'udp_blocked_suggestion_store.g.dart';

/// Only in the error's text: openvpn_dart wraps the platform exception that carries it.
const _tapDriverMissing = 'TAP_DRIVER_REQUIRED';

class UdpBlockedSuggestionStore = _UdpBlockedSuggestionStore with _$UdpBlockedSuggestionStore;

/// Decides whether a blocked-UDP result is worth acting on, raises a one-shot
/// notice asking the user to move off WireGuard, and owns the whole
/// `dpi_protocol_fallback_*` funnel so it is defined in one place.
abstract class _UdpBlockedSuggestionStore with Store {
  _UdpBlockedSuggestionStore(
    this._remoteConfigStore,
    this._protocolStore,
    this._authSessionStore,
    this._analyticsStore,
  );

  final RemoteConfigStore _remoteConfigStore;
  final VpnProtocolStore _protocolStore;
  final AuthSessionStore _authSessionStore;
  final AnalyticsStore _analyticsStore;

  /// Whether the STUN probe is worth running. Only on WireGuard — the
  /// suggestion moves users off it, so elsewhere a result would carry no action.
  @computed
  bool get shouldRunCheck =>
      _remoteConfigStore.shouldCheckUdp && _protocolStore.protocol == ProtocolType.wireguard;

  /// What to offer in place of WireGuard: VLESS, or OpenVPN where VLESS is off.
  /// Null when the settings protocol picker offers neither, so the suggestion
  /// can never propose something the user couldn't also do by hand.
  ProtocolType? get fallbackProtocol {
    if (!_protocolStore.isProtocolPickerAvailable || !_authSessionStore.isAuthenticated) {
      return null;
    }
    if (_protocolStore.availableProtocols.contains(ProtocolType.vless)) {
      return ProtocolType.vless;
    }
    return _openVpnUnusable ? null : ProtocolType.openvpn;
  }

  /// Bumped once per blocked-UDP detection worth acting on. A counter, not a
  /// flag: a bool set while Home is unmounted stays true, and because the
  /// view's reaction does not fire immediately on remount, the next detection
  /// would re-assign true, produce no MobX change, and silently wedge the
  /// feature for the rest of the session. Every detection is a new value here.
  @observable
  int suggestionEpoch = 0;

  /// Set once OpenVPN turned out to have no driver, which fails every later switch too.
  bool _openVpnUnusable = false;

  @action
  void onUdpBlocked(String error) {
    final suggest = fallbackProtocol != null;
    // Raw detection — logged even when the fallback is unavailable, so the
    // blocked-network rate stays measurable independently of the remote flag.
    _analyticsStore.logEvent(
      AnalyticsEvent.udpBlocked,
      parameters: {'error': error, 'suggested': suggest},
    );
    if (!suggest) {
      return;
    }
    _analyticsStore.logEvent(
      AnalyticsEvent.dpiProtocolFallbackTriggered,
      parameters: {'error': error, 'from_protocol': ProtocolType.wireguard.name},
    );
    suggestionEpoch++;
  }

  void onDialogShown() => _analyticsStore.logEvent(AnalyticsEvent.dpiProtocolFallbackDialogShown);

  void onDecision({required bool accepted}) => _analyticsStore.logEvent(
    accepted
        ? AnalyticsEvent.dpiProtocolFallbackAccepted
        : AnalyticsEvent.dpiProtocolFallbackDeclined,
  );

  void onFallbackOutcome(ProtocolSwitchOutcome outcome, {required ProtocolType protocol}) {
    // The user or a flag took it elsewhere, which says nothing about the fallback.
    if (outcome == ProtocolSwitchOutcome.superseded) {
      return;
    }
    _logOutcome(protocol, reconnected: outcome == ProtocolSwitchOutcome.switched);
  }

  void onFallbackError(Object error, {required ProtocolType protocol}) {
    onOpenVpnError(error);
    _logOutcome(protocol, reconnected: false, error: error);
  }

  /// Enough on its own for a fallback that a later pick overtook, which has no outcome to log.
  void onOpenVpnError(Object error) {
    if (error.toString().contains(_tapDriverMissing)) {
      _openVpnUnusable = true;
    }
  }

  void _logOutcome(ProtocolType protocol, {required bool reconnected, Object? error}) =>
      _analyticsStore.logEvent(
        reconnected
            ? AnalyticsEvent.dpiProtocolFallbackSucceeded
            : AnalyticsEvent.dpiProtocolFallbackFailed,
        parameters: {
          'protocol': protocol.name,
          'reconnected': reconnected,
          if (error != null) 'error': error.toString(),
        },
      );
}
