import 'dart:async';

import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:vpn_api/vpn_api.dart' hide Subscription;

part 'subscription_config_store.g.dart';

// ignore: library_private_types_in_public_api
class SubscriptionConfigStore = _SubscriptionConfigStore with _$SubscriptionConfigStore;

abstract class _SubscriptionConfigStore with Store, Disposeable {
  _SubscriptionConfigStore(this._authSessionStore, this._service) {
    _reactions = [
      reaction((_) => _authSessionStore.accessToken, (token) {
        if (token != null) {
          ensureLoaded().ignore();
        }
      }, fireImmediately: true),
    ];
  }

  final AuthSessionStore _authSessionStore;
  final SubscriptionRepository _service;

  late final List<ReactionDisposer> _reactions;

  @readonly
  late ObservableFuture<SubscriptionConfigResponse?> _future = ObservableFuture.value(null);

  Future<SubscriptionConfigResponse?> _fetch() async {
    final config = await _service.fetchSubscriptionConfig();
    _service.clearPendingTransactions().catchError((Object _) {});
    return config;
  }

  /// Fetches unless a config is loaded or loading.
  @action
  Future<SubscriptionConfigResponse?> ensureLoaded() {
    if (_future.value == null && _future.status != FutureStatus.pending) {
      _future = ObservableFuture(_fetch());
    }
    return _future;
  }

  @action
  void mockFailureStatus() {
    _future = ObservableFuture.error(Exception('mock error'));
  }

  @override
  FutureOr<void> dispose() {
    for (final disposer in _reactions) {
      disposer();
    }
  }
}
