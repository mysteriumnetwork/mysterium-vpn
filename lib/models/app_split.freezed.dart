// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_split.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppSplit {

 SplitTunnelMode get mode; List<String> get apps;
/// Create a copy of AppSplit
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSplitCopyWith<AppSplit> get copyWith => _$AppSplitCopyWithImpl<AppSplit>(this as AppSplit, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppSplit;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSplit&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&const DeepCollectionEquality().equals(other.apps, _this.apps));
}


@override
int get hashCode {
  final _this = this as AppSplit;
  return Object.hash(runtimeType,_this.mode,const DeepCollectionEquality().hash(_this.apps));
}

@override
String toString() {
  final _this = this as AppSplit;
  return 'AppSplit(mode: ${_this.mode}, apps: ${_this.apps})';
}


}

/// @nodoc
abstract mixin class $AppSplitCopyWith<$Res>  {
  factory $AppSplitCopyWith(AppSplit value, $Res Function(AppSplit) _then) = _$AppSplitCopyWithImpl;
@useResult
$Res call({
 SplitTunnelMode mode, List<String> apps
});




}
/// @nodoc
class _$AppSplitCopyWithImpl<$Res>
    implements $AppSplitCopyWith<$Res> {
  _$AppSplitCopyWithImpl(this._self, this._then);

  final AppSplit _self;
  final $Res Function(AppSplit) _then;

/// Create a copy of AppSplit
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? apps = null,}) {
  return _then(AppSplit(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as SplitTunnelMode,apps: null == apps ? _self.apps : apps // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSplit].
extension AppSplitPatterns on AppSplit {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSplit value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSplit() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSplit value)  $default,){
final _that = this;
switch (_that) {
case _AppSplit():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSplit value)?  $default,){
final _that = this;
switch (_that) {
case _AppSplit() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SplitTunnelMode mode,  List<String> apps)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSplit() when $default != null:
return $default(_that.mode,_that.apps);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SplitTunnelMode mode,  List<String> apps)  $default,) {final _that = this;
switch (_that) {
case _AppSplit():
return $default(_that.mode,_that.apps);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SplitTunnelMode mode,  List<String> apps)?  $default,) {final _that = this;
switch (_that) {
case _AppSplit() when $default != null:
return $default(_that.mode,_that.apps);case _:
  return null;

}
}

}

/// @nodoc


class _AppSplit implements AppSplit {
  const _AppSplit({required this.mode, required  List<String> apps}): _apps = apps;
  

@override final  SplitTunnelMode mode;
 final  List<String> _apps;
@override List<String> get apps {
  if (_apps is EqualUnmodifiableListView) return _apps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_apps);
}


/// Create a copy of AppSplit
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSplitCopyWith<_AppSplit> get copyWith => __$AppSplitCopyWithImpl<_AppSplit>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSplit&&(identical(other.mode, mode) || other.mode == mode)&&const DeepCollectionEquality().equals(other.apps, _apps));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mode,const DeepCollectionEquality().hash(_apps));
}

@override
String toString() {
    return 'AppSplit(mode: $mode, apps: $apps)';
}


}

/// @nodoc
abstract mixin class _$AppSplitCopyWith<$Res> implements $AppSplitCopyWith<$Res> {
  factory _$AppSplitCopyWith(_AppSplit value, $Res Function(_AppSplit) _then) = __$AppSplitCopyWithImpl;
@override @useResult
$Res call({
 SplitTunnelMode mode, List<String> apps
});




}
/// @nodoc
class __$AppSplitCopyWithImpl<$Res>
    implements _$AppSplitCopyWith<$Res> {
  __$AppSplitCopyWithImpl(this._self, this._then);

  final _AppSplit _self;
  final $Res Function(_AppSplit) _then;

/// Create a copy of AppSplit
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? apps = null,}) {
  return _then(_AppSplit(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as SplitTunnelMode,apps: null == apps ? _self._apps : apps // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
