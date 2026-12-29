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
  Computed<ProtocolType>? _$protocolComputed;

  @override
  ProtocolType get protocol => (_$protocolComputed ??= Computed<ProtocolType>(
    () => super.protocol,
    name: '_SplitTunnelStore.protocol',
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
  Computed<Set<String>>? _$selectedComputed;

  @override
  Set<String> get selected => (_$selectedComputed ??= Computed<Set<String>>(
    () => super.selected,
    name: '_SplitTunnelStore.selected',
  )).value;
  Computed<Set<String>>? _$selectedInstalledComputed;

  @override
  Set<String> get selectedInstalled => (_$selectedInstalledComputed ??= Computed<Set<String>>(
    () => super.selectedInstalled,
    name: '_SplitTunnelStore.selectedInstalled',
  )).value;
  Computed<bool>? _$isForPicksOnlyComputed;

  @override
  bool get isForPicksOnly => (_$isForPicksOnlyComputed ??= Computed<bool>(
    () => super.isForPicksOnly,
    name: '_SplitTunnelStore.isForPicksOnly',
  )).value;
  Computed<AppSplit>? _$_wantedComputed;

  @override
  AppSplit get _wanted => (_$_wantedComputed ??= Computed<AppSplit>(
    () => super._wanted,
    name: '_SplitTunnelStore._wanted',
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

  late final _$_modeAtom = Atom(name: '_SplitTunnelStore._mode', context: context);

  SplitTunnelMode get mode {
    _$_modeAtom.reportRead();
    return super._mode;
  }

  @override
  SplitTunnelMode get _mode => mode;

  @override
  set _mode(SplitTunnelMode value) {
    _$_modeAtom.reportWrite(value, super._mode, () {
      super._mode = value;
    });
  }

  late final _$_picksAtom = Atom(name: '_SplitTunnelStore._picks', context: context);

  @override
  Map<SplitTunnelMode, Set<String>> get _picks {
    _$_picksAtom.reportRead();
    return super._picks;
  }

  @override
  set _picks(Map<SplitTunnelMode, Set<String>> value) {
    _$_picksAtom.reportWrite(value, super._picks, () {
      super._picks = value;
    });
  }

  late final _$_programsAtom = Atom(name: '_SplitTunnelStore._programs', context: context);

  @override
  Map<String, List<String>>? get _programs {
    _$_programsAtom.reportRead();
    return super._programs;
  }

  @override
  set _programs(Map<String, List<String>>? value) {
    _$_programsAtom.reportWrite(value, super._programs, () {
      super._programs = value;
    });
  }

  late final _$_checkFailedAtom = Atom(name: '_SplitTunnelStore._checkFailed', context: context);

  @override
  bool get _checkFailed {
    _$_checkFailedAtom.reportRead();
    return super._checkFailed;
  }

  @override
  set _checkFailed(bool value) {
    _$_checkFailedAtom.reportWrite(value, super._checkFailed, () {
      super._checkFailed = value;
    });
  }

  late final _$_appliedAtom = Atom(name: '_SplitTunnelStore._applied', context: context);

  AppSplit get applied {
    _$_appliedAtom.reportRead();
    return super._applied;
  }

  @override
  AppSplit get _applied => applied;

  bool __appliedIsInitialized = false;

  @override
  set _applied(AppSplit value) {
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

  late final _$setModeAsyncAction = AsyncAction('_SplitTunnelStore.setMode', context: context);

  @override
  Future<void> setMode(SplitTunnelMode mode) {
    return _$setModeAsyncAction.run(() => super.setMode(mode));
  }

  late final _$toggleAppAsyncAction = AsyncAction('_SplitTunnelStore.toggleApp', context: context);

  @override
  Future<void> toggleApp(String id) {
    return _$toggleAppAsyncAction.run(() => super.toggleApp(id));
  }

  late final _$addAppAsyncAction = AsyncAction('_SplitTunnelStore.addApp', context: context);

  @override
  Future<bool?> addApp() {
    return _$addAppAsyncAction.run(() => super.addApp());
  }

  late final _$loadAppsAsyncAction = AsyncAction('_SplitTunnelStore.loadApps', context: context);

  @override
  Future<void> loadApps() {
    return _$loadAppsAsyncAction.run(() => super.loadApps());
  }

  late final _$_loadAppsAsyncAction = AsyncAction('_SplitTunnelStore._loadApps', context: context);

  @override
  Future<List<InstalledApp>> _loadApps() {
    return _$_loadAppsAsyncAction.run(() => super._loadApps());
  }

  late final _$_checkPicksAsyncAction = AsyncAction(
    '_SplitTunnelStore._checkPicks',
    context: context,
  );

  @override
  Future<void> _checkPicks() {
    return _$_checkPicksAsyncAction.run(() => super._checkPicks());
  }

  late final _$_SplitTunnelStoreActionController = ActionController(
    name: '_SplitTunnelStore',
    context: context,
  );

  @override
  void onTunnelStart(AppSplit split) {
    final _$actionInfo = _$_SplitTunnelStoreActionController.startAction(
      name: '_SplitTunnelStore.onTunnelStart',
    );
    try {
      return super.onTunnelStart(split);
    } finally {
      _$_SplitTunnelStoreActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isAvailable: ${isAvailable},
protocol: ${protocol},
isProtocolSupported: ${isProtocolSupported},
isOn: ${isOn},
selected: ${selected},
selectedInstalled: ${selectedInstalled},
isForPicksOnly: ${isForPicksOnly},
needsReconnect: ${needsReconnect}
    ''';
  }
}
