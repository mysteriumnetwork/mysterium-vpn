// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'diagnostic_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DiagnosticResult {

 DiagnosticFinding get finding; Duration? get latency;/// Why a check failed, for the report only.
 String? get error;
/// Create a copy of DiagnosticResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DiagnosticResultCopyWith<DiagnosticResult> get copyWith => _$DiagnosticResultCopyWithImpl<DiagnosticResult>(this as DiagnosticResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DiagnosticResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DiagnosticResult&&(identical(other.finding, _this.finding) || other.finding == _this.finding)&&(identical(other.latency, _this.latency) || other.latency == _this.latency)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as DiagnosticResult;
  return Object.hash(runtimeType,_this.finding,_this.latency,_this.error);
}

@override
String toString() {
  final _this = this as DiagnosticResult;
  return 'DiagnosticResult(finding: ${_this.finding}, latency: ${_this.latency}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $DiagnosticResultCopyWith<$Res>  {
  factory $DiagnosticResultCopyWith(DiagnosticResult value, $Res Function(DiagnosticResult) _then) = _$DiagnosticResultCopyWithImpl;
@useResult
$Res call({
 DiagnosticFinding finding, Duration? latency, String? error
});




}
/// @nodoc
class _$DiagnosticResultCopyWithImpl<$Res>
    implements $DiagnosticResultCopyWith<$Res> {
  _$DiagnosticResultCopyWithImpl(this._self, this._then);

  final DiagnosticResult _self;
  final $Res Function(DiagnosticResult) _then;

/// Create a copy of DiagnosticResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? finding = null,Object? latency = freezed,Object? error = freezed,}) {
  return _then(DiagnosticResult(
null == finding ? _self.finding : finding // ignore: cast_nullable_to_non_nullable
as DiagnosticFinding,latency: freezed == latency ? _self.latency : latency // ignore: cast_nullable_to_non_nullable
as Duration?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DiagnosticResult].
extension DiagnosticResultPatterns on DiagnosticResult {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DiagnosticResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DiagnosticResult() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DiagnosticResult value)  $default,){
final _that = this;
switch (_that) {
case _DiagnosticResult():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DiagnosticResult value)?  $default,){
final _that = this;
switch (_that) {
case _DiagnosticResult() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DiagnosticFinding finding,  Duration? latency,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DiagnosticResult() when $default != null:
return $default(_that.finding,_that.latency,_that.error);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DiagnosticFinding finding,  Duration? latency,  String? error)  $default,) {final _that = this;
switch (_that) {
case _DiagnosticResult():
return $default(_that.finding,_that.latency,_that.error);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DiagnosticFinding finding,  Duration? latency,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _DiagnosticResult() when $default != null:
return $default(_that.finding,_that.latency,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _DiagnosticResult extends DiagnosticResult {
  const _DiagnosticResult(this.finding, {this.latency, this.error}): super._();
  

@override final  DiagnosticFinding finding;
@override final  Duration? latency;
/// Why a check failed, for the report only.
@override final  String? error;

/// Create a copy of DiagnosticResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DiagnosticResultCopyWith<_DiagnosticResult> get copyWith => __$DiagnosticResultCopyWithImpl<_DiagnosticResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DiagnosticResult&&(identical(other.finding, finding) || other.finding == finding)&&(identical(other.latency, latency) || other.latency == latency)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,finding,latency,error);
}

@override
String toString() {
    return 'DiagnosticResult(finding: $finding, latency: $latency, error: $error)';
}


}

/// @nodoc
abstract mixin class _$DiagnosticResultCopyWith<$Res> implements $DiagnosticResultCopyWith<$Res> {
  factory _$DiagnosticResultCopyWith(_DiagnosticResult value, $Res Function(_DiagnosticResult) _then) = __$DiagnosticResultCopyWithImpl;
@override @useResult
$Res call({
 DiagnosticFinding finding, Duration? latency, String? error
});




}
/// @nodoc
class __$DiagnosticResultCopyWithImpl<$Res>
    implements _$DiagnosticResultCopyWith<$Res> {
  __$DiagnosticResultCopyWithImpl(this._self, this._then);

  final _DiagnosticResult _self;
  final $Res Function(_DiagnosticResult) _then;

/// Create a copy of DiagnosticResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? finding = null,Object? latency = freezed,Object? error = freezed,}) {
  return _then(_DiagnosticResult(
null == finding ? _self.finding : finding // ignore: cast_nullable_to_non_nullable
as DiagnosticFinding,latency: freezed == latency ? _self.latency : latency // ignore: cast_nullable_to_non_nullable
as Duration?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
