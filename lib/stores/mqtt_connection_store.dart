import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/observers/background_duration_observer.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/analytics/analytics_store.dart';
import 'package:talker/talker.dart';

/// Owns the MQTT connection: closed while hidden on mobile, kept open on desktop.
class MqttConnectionStore with WidgetsBindingObserver, BackgroundDurationObserver, Disposeable {
  MqttConnectionStore({
    required MQTTService mqtt,
    required AnalyticsStore analytics,
    required Talker logger,
    bool? closesInBackground,
  }) : _mqtt = mqtt,
       _analytics = analytics,
       _logger = logger,
       _closesInBackground = closesInBackground ?? isMobile();

  static const _firstRetry = Duration(seconds: 5);
  static const _maxRetry = Duration(seconds: 60);

  final MQTTService _mqtt;
  final AnalyticsStore _analytics;
  final Talker _logger;
  final bool _closesInBackground;

  /// Whether a live connection is wanted. A handshake can settle *after* the
  /// backgrounding that asked for shutdown, and stopping mid-handshake cannot
  /// cancel one already in flight — so the intent is re-read once it lands.
  bool _wantConnected = false;

  /// The in-flight connect, so a resume arriving mid-handshake joins it rather
  /// than opening a second connection.
  Future<void>? _connecting;

  /// Set when a shutdown lands mid-handshake. The client cannot cancel one, and
  /// `stop()` clears the handler it needs to finish, so what settles afterwards
  /// is void rather than merely failed — and a resume must not accept it.
  bool _attemptVoided = false;

  /// Retries a failed connect, and watches the client's own reconnect, which can end silently.
  Timer? _retry;
  Duration _retryDelay = _firstRetry;

  /// Drops nobody asked for, and when the current foreground run began.
  /// Reported once per foreground period rather than once per flap: every
  /// event is a platform hop on the main thread.
  int _unwantedDrops = 0;

  /// Last state the broker reported, so a drop is counted on the transition.
  bool _connected = false;
  DateTime? _foregroundSince;

  /// [lifecycleState] defaults to the binding's. Injectable because a plain
  /// `test()` cannot drive the binding's lifecycle state.
  Future<void> init({AppLifecycleState? lifecycleState}) async {
    final state = lifecycleState ?? WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
    _mqtt.onConnectionChanged = handleConnectionChanged;
    // Registration replays no lifecycle callback, and deferred init can land
    // after the app is already backgrounded — connecting then holds a socket
    // open until a full cycle completes.
    seedBackgroundState(state);
    if (state == null || state == AppLifecycleState.resumed) {
      _foregroundSince = clock();
    }
    if (!_closesInBackground || !_isHidden(state)) {
      await connect();
    }
  }

  static bool _isHidden(AppLifecycleState? state) =>
      state == AppLifecycleState.hidden ||
      state == AppLifecycleState.paused ||
      state == AppLifecycleState.detached;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Not on inactive: that is also the notification shade, app switcher or an unfocused window.
    if (_closesInBackground && _wantConnected && _isHidden(state)) {
      disconnect();
    }
  }

  @override
  void onLeftForeground() => _reportDrops();

  @override
  void onReturnedToForeground(Duration backgroundedFor) {
    _foregroundSince = clock();
    unawaited(connect());
  }

  @visibleForTesting
  Future<void> connect() async {
    _wantConnected = true;
    // Live or auto-reconnecting: the client recovers by itself. An attempt in flight is joined.
    if (_connecting == null && _mqtt.isOpen) {
      return;
    }
    _retry?.cancel();
    await (_connecting ??= _start());
    // Retried once: joining a voided attempt and stopping there would leave
    // MQTT down for the whole foreground period, since nothing else retries.
    if (_wantConnected && _attemptVoided) {
      await (_connecting ??= _start());
    }
    // The intent can have flipped while the handshake ran, and the stop it
    // asked for was a no-op against a client that had not connected yet.
    if (!_wantConnected) {
      disconnect();
    }
  }

  Future<void> _start() async {
    // A void left by an attempt that settled while hidden must not void this one.
    _attemptVoided = false;
    try {
      await _mqtt.start();
      if (!_attemptVoided) {
        _retryDelay = _firstRetry;
      }
    } catch (e, stack) {
      if (!_attemptVoided) {
        // Once per outage: the retry would repeat it every minute.
        if (_retryDelay == _firstRetry) {
          _logger.warning('MQTT connect failed', e, stack);
        }
        _scheduleRetry();
      }
    } finally {
      _connecting = null;
    }
  }

  void _scheduleRetry() {
    if (!_wantConnected || (_retry?.isActive ?? false)) {
      return;
    }
    final delay = _retryDelay;
    _retryDelay = delay * 2 > _maxRetry ? _maxRetry : delay * 2;
    _retry = Timer(delay, _onRetryDue);
  }

  void _onRetryDue() {
    // Still reconnecting by itself: check again later rather than race it.
    if (_mqtt.isOpen && !_connected) {
      _scheduleRetry();
    } else {
      unawaited(connect());
    }
  }

  @visibleForTesting
  void disconnect() {
    _wantConnected = false;
    _retry?.cancel();
    _retryDelay = _firstRetry;
    if (_connecting != null) {
      _attemptVoided = true;
    }
    try {
      _mqtt.stop();
    } catch (e, stack) {
      _logger.warning('MQTT disconnect failed', e, stack);
    }
  }

  /// Counts drops rather than reconnects: `onConnected` fires on auto-reconnects
  /// too, so counting those would also tally every deliberate open.
  ///
  /// Only connected-to-disconnected transitions count, so a retry sequence that
  /// signals more than once still reads as the single drop that started it.
  @visibleForTesting
  void handleConnectionChanged({required bool connected}) {
    if (!connected && _connected && _wantConnected && _foregroundSince != null) {
      _unwantedDrops++;
    }
    _connected = connected;
    if (connected) {
      _retry?.cancel();
      _retryDelay = _firstRetry;
    } else {
      // A broker DISCONNECT or a rejected reconnect ends the client's recovery without a callback.
      _scheduleRetry();
    }
  }

  void _reportDrops() {
    final since = _foregroundSince;
    _foregroundSince = null;
    if (_unwantedDrops == 0) {
      return;
    }
    _analytics.logEvent(
      AnalyticsEvent.mqttReconnects,
      parameters: {
        'count': _unwantedDrops,
        'foreground_seconds': since == null ? 0 : clock().difference(since).inSeconds,
      },
    );
    _unwantedDrops = 0;
  }

  @override
  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    _mqtt.onConnectionChanged = null;
    _reportDrops();
    disconnect();
  }
}
