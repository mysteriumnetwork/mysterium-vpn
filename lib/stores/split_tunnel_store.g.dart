// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'split_tunnel_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$SplitTunnelStore on _SplitTunnelStore, Store {
  Computed<bool>? _$isAvailableComputed;

  @override
  bool get isAvailable => (_$isAvailableComputed ??= Computed<bool>(
    () => super.isAvailable,
    name: '_SplitTunnelStore.isAvailable',
  )).value;
  Computed<bool>? _$isProtocolSupportedComputed;

  @override
  bool get isProtocolSupported => (_$isProtocolSupportedComputed ??= Computed<bool>(
    () => super.isProtocolSupported,
    name: '_SplitTunnelStore.isProtocolSupported',
  )).value;
  Computed<bool>? _$isOnComputed;

  @override
  bool get isOn =>
      (_$isOnComputed ??= Computed<bool>(() => super.isOn, name: '_SplitTunnelStore.isOn')).value;
  Computed<Set<String>>? _$selectedInstalledComputed;

  @override
  Set<String> get selectedInstalled => (_$selectedInstalledComputed ??= Computed<Set<String>>(
    () => super.selectedInstalled,
    name: '_SplitTunnelStore.selectedInstalled',
  )).value;
  Computed<bool>? _$needsReconnectComputed;

  @override
  bool get needsReconnect => (_$needsReconnectComputed ??= Computed<bool>(
    () => super.needsReconnect,
    name: '_SplitTunnelStore.needsReconnect',
  )).value;

  late final _$_loadedAtom = Atom(name: '_SplitTunnelStore._loaded', context: context);

  bool get loaded {
    _$_loadedAtom.reportRead();
    return super._loaded;
  }

  @override
  bool get _loaded => loaded;

  @override
  set _loaded(bool value) {
    _$_loadedAtom.reportWrite(value, super._loaded, () {
      super._loaded = value;
    });
  }

  late final _$_enabledAtom = Atom(name: '_SplitTunnelStore._enabled', context: context);

  bool get enabled {
    _$_enabledAtom.reportRead();
    return super._enabled;
  }

  @override
  bool get _enabled => enabled;

  @override
  set _enabled(bool value) {
    _$_enabledAtom.reportWrite(value, super._enabled, () {
      super._enabled = value;
    });
  }

  late final _$_selectedAtom = Atom(name: '_SplitTunnelStore._selected', context: context);

  Set<String> get selected {
    _$_selectedAtom.reportRead();
    return super._selected;
  }

  @override
  Set<String> get _selected => selected;

  @override
  set _selected(Set<String> value) {
    _$_selectedAtom.reportWrite(value, super._selected, () {
      super._selected = value;
    });
  }

  late final _$_uninstalledAtom = Atom(name: '_SplitTunnelStore._uninstalled', context: context);

  Set<String> get uninstalled {
    _$_uninstalledAtom.reportRead();
    return super._uninstalled;
  }

  @override
  Set<String> get _uninstalled => uninstalled;

  @override
  set _uninstalled(Set<String> value) {
    _$_uninstalledAtom.reportWrite(value, super._uninstalled, () {
      super._uninstalled = value;
    });
  }

  late final _$_appliedAtom = Atom(name: '_SplitTunnelStore._applied', context: context);

  Set<String> get applied {
    _$_appliedAtom.reportRead();
    return super._applied;
  }

  @override
  Set<String> get _applied => applied;

  bool __appliedIsInitialized = false;

  @override
  set _applied(Set<String> value) {
    _$_appliedAtom.reportWrite(value, __appliedIsInitialized ? super._applied : null, () {
      super._applied = value;
      __appliedIsInitialized = true;
    });
  }

  late final _$_appsFutureAtom = Atom(name: '_SplitTunnelStore._appsFuture', context: context);

  ObservableFuture<List<InstalledApp>>? get appsFuture {
    _$_appsFutureAtom.reportRead();
    return super._appsFuture;
  }

  @override
  ObservableFuture<List<InstalledApp>>? get _appsFuture => appsFuture;

  @override
  set _appsFuture(ObservableFuture<List<InstalledApp>>? value) {
    _$_appsFutureAtom.reportWrite(value, super._appsFuture, () {
      super._appsFuture = value;
    });
  }

  late final _$_restoreAsyncAction = AsyncAction('_SplitTunnelStore._restore', context: context);

  @override
  Future<void> _restore() {
    return _$_restoreAsyncAction.run(() => super._restore());
  }

  late final _$_forgetAsyncAction = AsyncAction('_SplitTunnelStore._forget', context: context);

  @override
  Future<void> _forget() {
    return _$_forgetAsyncAction.run(() => super._forget());
  }

  late final _$setEnabledAsyncAction = AsyncAction(
    '_SplitTunnelStore.setEnabled',
    context: context,
  );

  @override
  Future<void> setEnabled({required bool value}) {
    return _$setEnabledAsyncAction.run(() => super.setEnabled(value: value));
  }

  late final _$toggleAppAsyncAction = AsyncAction('_SplitTunnelStore.toggleApp', context: context);

  @override
  Future<void> toggleApp(String packageName) {
    return _$toggleAppAsyncAction.run(() => super.toggleApp(packageName));
  }

  late final _$loadAppsAsyncAction = AsyncAction('_SplitTunnelStore.loadApps', context: context);

  @override
  Future<void> loadApps() {
    return _$loadAppsAsyncAction.run(() => super.loadApps());
  }

  late final _$_checkInstalledAsyncAction = AsyncAction(
    '_SplitTunnelStore._checkInstalled',
    context: context,
  );

  @override
  Future<Set<String>> _checkInstalled() {
    return _$_checkInstalledAsyncAction.run(() => super._checkInstalled());
  }

  late final _$_SplitTunnelStoreActionController = ActionController(
    name: '_SplitTunnelStore',
    context: context,
  );

  @override
  void onTunnelStart(List<String> packages) {
    final _$actionInfo = _$_SplitTunnelStoreActionController.startAction(
      name: '_SplitTunnelStore.onTunnelStart',
    );
    try {
      return super.onTunnelStart(packages);
    } finally {
      _$_SplitTunnelStoreActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isAvailable: ${isAvailable},
isProtocolSupported: ${isProtocolSupported},
isOn: ${isOn},
selectedInstalled: ${selectedInstalled},
needsReconnect: ${needsReconnect}
    ''';
  }
}
