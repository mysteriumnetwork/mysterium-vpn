// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_config_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$SubscriptionConfigStore on _SubscriptionConfigStore, Store {
  late final _$_futureAtom = Atom(name: '_SubscriptionConfigStore._future', context: context);

  ObservableFuture<SubscriptionConfigResponse?> get future {
    _$_futureAtom.reportRead();
    return super._future;
  }

  @override
  ObservableFuture<SubscriptionConfigResponse?> get _future => future;

  bool __futureIsInitialized = false;

  @override
  set _future(ObservableFuture<SubscriptionConfigResponse?> value) {
    _$_futureAtom.reportWrite(value, __futureIsInitialized ? super._future : null, () {
      super._future = value;
      __futureIsInitialized = true;
    });
  }

  late final _$_SubscriptionConfigStoreActionController = ActionController(
    name: '_SubscriptionConfigStore',
    context: context,
  );

  @override
  Future<SubscriptionConfigResponse?> ensureLoaded() {
    final _$actionInfo = _$_SubscriptionConfigStoreActionController.startAction(
      name: '_SubscriptionConfigStore.ensureLoaded',
    );
    try {
      return super.ensureLoaded();
    } finally {
      _$_SubscriptionConfigStoreActionController.endAction(_$actionInfo);
    }
  }

  @override
  void mockFailureStatus() {
    final _$actionInfo = _$_SubscriptionConfigStoreActionController.startAction(
      name: '_SubscriptionConfigStore.mockFailureStatus',
    );
    try {
      return super.mockFailureStatus();
    } finally {
      _$_SubscriptionConfigStoreActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''

    ''';
  }
}
