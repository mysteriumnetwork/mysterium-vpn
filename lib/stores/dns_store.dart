import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/auth_status.dart';
import 'package:mysterium_vpn/common/enums/blocker_type.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:talker/talker.dart';

part 'dns_store.g.dart';

const _initialMalwareBlockerValue = false;
const _initialNotSafeContentBlockerValue = false;
const _defaultDNSAddress = '1.1.1.1';

class DNSStore = _DNSStore with _$DNSStore;

abstract class _DNSStore with Store {
  _DNSStore(
    this._settings,
    this._remoteConfigStore,
    this._logger,
    this._authSessionStore,
    this._subscriptionStore,
  ) {
    _authReactionDisposer = reaction<AuthStatus>(
      (_) => _authSessionStore.status,
      (status) async {
        if (status == AuthStatus.authenticated) {
          malwareContentBlockerFuture = ObservableFuture(getMalwareContentBlocker());
          notSafeContentBlockerFuture = ObservableFuture(getNotSafeContentBlocker());
        }
      },
      fireImmediately: true,
      equals: (p0, p1) => p0?.name == p1?.name,
    );
  }

  final ConnectionSettingsRepository _settings;
  final RemoteConfigStore _remoteConfigStore;
  final Talker _logger;
  final AuthSessionStore _authSessionStore;
  final SubscriptionStore _subscriptionStore;
  ReactionDisposer? _authReactionDisposer;

  @computed
  bool get malwareContentBlocker =>
      malwareContentBlockerFuture.value ?? _initialMalwareBlockerValue;

  @computed
  bool get notSafeContentBlocker =>
      notSafeContentBlockerFuture.value ?? _initialNotSafeContentBlockerValue;

  @observable
  ObservableFuture<bool> malwareContentBlockerFuture = ObservableFuture.value(
    _initialMalwareBlockerValue,
  );

  @observable
  ObservableFuture<bool> notSafeContentBlockerFuture = ObservableFuture.value(
    _initialNotSafeContentBlockerValue,
  );

  @computed
  BlockerType get blockerType {
    if (notSafeContentBlocker) {
      return BlockerType.nsfwAndMalware;
    }
    if (malwareContentBlocker) {
      return BlockerType.malware;
    }
    return BlockerType.none;
  }

  @computed
  bool get hideNotSafeContentBlocker =>
      _remoteConfigStore.hideNotSafeContentBlocker || !_subscriptionStore.malwareBlockingAllowed;

  @computed
  bool get hideMalwareContentBlocker =>
      _remoteConfigStore.hideMalwareBlocker || !_subscriptionStore.malwareBlockingAllowed;

  /// The one the tunnel's DNS server applies. Unlike [blockerType] it leaves out a picked
  /// one that is not available, as on a plan without it.
  @computed
  BlockerType get appliedBlocker {
    if (!hideNotSafeContentBlocker && notSafeContentBlocker) {
      return BlockerType.nsfwAndMalware;
    }
    if (!hideMalwareContentBlocker && malwareContentBlocker) {
      return BlockerType.malware;
    }
    return BlockerType.none;
  }

  @computed
  String get dnsAddress => switch (appliedBlocker) {
    BlockerType.nsfwAndMalware => _remoteConfigStore.notSafeContentBlockerDnsAddress,
    BlockerType.malware => _remoteConfigStore.malwareBlockerDnsAddress,
    BlockerType.none => _defaultDNSAddress,
  };

  @action
  Future<bool> getMalwareContentBlocker() =>
      malwareContentBlockerFuture = ObservableFuture(_getAndSetMalwareBlockerContent());

  @action
  Future<bool> getNotSafeContentBlocker() =>
      notSafeContentBlockerFuture = ObservableFuture(_getAndSetNotSafeContentBlocker());

  @action
  Future<bool> _getAndSetMalwareBlockerContent() async {
    try {
      return await _settings.malwareContentBlocker();
    } catch (e, stack) {
      _logger.handle(e, stack);
      return false;
    }
  }

  @action
  Future<bool> _getAndSetNotSafeContentBlocker() async {
    try {
      return await _settings.notSafeContentBlocker();
    } catch (e, stack) {
      _logger.handle(e, stack);
      return false;
    }
  }

  @action
  Future<void> toggleMalwareBlocker() async {
    await _settings.setMalwareContentBlocker(value: !malwareContentBlocker);
    malwareContentBlockerFuture = ObservableFuture.value(!malwareContentBlocker);
  }

  @action
  Future<void> toggleNotSafeContentBlocker() async {
    final value = !notSafeContentBlocker;
    if (value) {
      await _settings.setMalwareContentBlocker(value: value);
      malwareContentBlockerFuture = ObservableFuture.value(value);
    }
    await _settings.setNotSafeContentBlocker(value: value);
    notSafeContentBlockerFuture = ObservableFuture.value(value);
  }

  // Call on log out or app termination
  Future<void> disposeStore() async {
    _authReactionDisposer?.call();
  }
}
