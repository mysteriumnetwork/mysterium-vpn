// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diagnostics_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$DiagnosticsStore on _DiagnosticsStore, Store {
  Computed<List<DiagnosticCheck>>? _$checksComputed;

  @override
  List<DiagnosticCheck> get checks => (_$checksComputed ??= Computed<List<DiagnosticCheck>>(
    () => super.checks,
    name: '_DiagnosticsStore.checks',
  )).value;
  Computed<DiagnosticStatus>? _$statusComputed;

  @override
  DiagnosticStatus get status => (_$statusComputed ??= Computed<DiagnosticStatus>(
    () => super.status,
    name: '_DiagnosticsStore.status',
  )).value;

  late final _$_isRunningAtom = Atom(name: '_DiagnosticsStore._isRunning', context: context);

  bool get isRunning {
    _$_isRunningAtom.reportRead();
    return super._isRunning;
  }

  @override
  bool get _isRunning => isRunning;

  @override
  set _isRunning(bool value) {
    _$_isRunningAtom.reportWrite(value, super._isRunning, () {
      super._isRunning = value;
    });
  }

  late final _$runAsyncAction = AsyncAction('_DiagnosticsStore.run', context: context);

  @override
  Future<void> run() {
    return _$runAsyncAction.run(() => super.run());
  }

  @override
  String toString() {
    return '''
checks: ${checks},
status: ${status}
    ''';
  }
}
