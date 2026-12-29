// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vpn_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VpnConfig {

 String get id; String get config; String get hash; String? get exitIp; String? get sessionId; String? get ipType; String? get country; String? get city; String? get type; int? get uniqueIpsTtl; AppSplit get split;
/// Create a copy of VpnConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VpnConfigCopyWith<VpnConfig> get copyWith => _$VpnConfigCopyWithImpl<VpnConfig>(this as VpnConfig, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as VpnConfig;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VpnConfig&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.config, _this.config) || other.config == _this.config)&&(identical(other.hash, _this.hash) || other.hash == _this.hash)&&(identical(other.exitIp, _this.exitIp) || other.exitIp == _this.exitIp)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.ipType, _this.ipType) || other.ipType == _this.ipType)&&(identical(other.country, _this.country) || other.country == _this.country)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.uniqueIpsTtl, _this.uniqueIpsTtl) || other.uniqueIpsTtl == _this.uniqueIpsTtl)&&(identical(other.split, _this.split) || other.split == _this.split));
}


@override
int get hashCode {
  final _this = this as VpnConfig;
  return Object.hash(runtimeType,_this.id,_this.config,_this.hash,_this.exitIp,_this.sessionId,_this.ipType,_this.country,_this.city,_this.type,_this.uniqueIpsTtl,_this.split);
}

@override
String toString() {
  final _this = this as VpnConfig;
  return 'VpnConfig(id: ${_this.id}, config: ${_this.config}, hash: ${_this.hash}, exitIp: ${_this.exitIp}, sessionId: ${_this.sessionId}, ipType: ${_this.ipType}, country: ${_this.country}, city: ${_this.city}, type: ${_this.type}, uniqueIpsTtl: ${_this.uniqueIpsTtl}, split: ${_this.split})';
}


}

/// @nodoc
abstract mixin class $VpnConfigCopyWith<$Res>  {
  factory $VpnConfigCopyWith(VpnConfig value, $Res Function(VpnConfig) _then) = _$VpnConfigCopyWithImpl;
@useResult
$Res call({
 String id, String config, String hash, String? exitIp, String? sessionId, String? ipType, String? country, String? city, String? type, int? uniqueIpsTtl, AppSplit split
});


$AppSplitCopyWith<$Res> get split;

}
/// @nodoc
class _$VpnConfigCopyWithImpl<$Res>
    implements $VpnConfigCopyWith<$Res> {
  _$VpnConfigCopyWithImpl(this._self, this._then);

  final VpnConfig _self;
  final $Res Function(VpnConfig) _then;

/// Create a copy of VpnConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? config = null,Object? hash = null,Object? exitIp = freezed,Object? sessionId = freezed,Object? ipType = freezed,Object? country = freezed,Object? city = freezed,Object? type = freezed,Object? uniqueIpsTtl = freezed,Object? split = null,}) {
  return _then(VpnConfig(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as String,hash: null == hash ? _self.hash : hash // ignore: cast_nullable_to_non_nullable
as String,exitIp: freezed == exitIp ? _self.exitIp : exitIp // ignore: cast_nullable_to_non_nullable
as String?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,ipType: freezed == ipType ? _self.ipType : ipType // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,uniqueIpsTtl: freezed == uniqueIpsTtl ? _self.uniqueIpsTtl : uniqueIpsTtl // ignore: cast_nullable_to_non_nullable
as int?,split: null == split ? _self.split : split // ignore: cast_nullable_to_non_nullable
as AppSplit,
  ));
}
/// Create a copy of VpnConfig
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AppSplitCopyWith<$Res> get split {
  
  return $AppSplitCopyWith<$Res>(_self.split, (value) {
    return _then(_self.copyWith(split: value));
  });
}
}


/// Adds pattern-matching-related methods to [VpnConfig].
extension VpnConfigPatterns on VpnConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VpnConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VpnConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VpnConfig value)  $default,){
final _that = this;
switch (_that) {
case _VpnConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VpnConfig value)?  $default,){
final _that = this;
switch (_that) {
case _VpnConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String config,  String hash,  String? exitIp,  String? sessionId,  String? ipType,  String? country,  String? city,  String? type,  int? uniqueIpsTtl,  AppSplit split)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VpnConfig() when $default != null:
return $default(_that.id,_that.config,_that.hash,_that.exitIp,_that.sessionId,_that.ipType,_that.country,_that.city,_that.type,_that.uniqueIpsTtl,_that.split);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String config,  String hash,  String? exitIp,  String? sessionId,  String? ipType,  String? country,  String? city,  String? type,  int? uniqueIpsTtl,  AppSplit split)  $default,) {final _that = this;
switch (_that) {
case _VpnConfig():
return $default(_that.id,_that.config,_that.hash,_that.exitIp,_that.sessionId,_that.ipType,_that.country,_that.city,_that.type,_that.uniqueIpsTtl,_that.split);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String config,  String hash,  String? exitIp,  String? sessionId,  String? ipType,  String? country,  String? city,  String? type,  int? uniqueIpsTtl,  AppSplit split)?  $default,) {final _that = this;
switch (_that) {
case _VpnConfig() when $default != null:
return $default(_that.id,_that.config,_that.hash,_that.exitIp,_that.sessionId,_that.ipType,_that.country,_that.city,_that.type,_that.uniqueIpsTtl,_that.split);case _:
  return null;

}
}

}

/// @nodoc


class _VpnConfig implements VpnConfig {
  const _VpnConfig({required this.id, required this.config, required this.hash, this.exitIp, this.sessionId, this.ipType, this.country, this.city, this.type, this.uniqueIpsTtl, this.split = AppSplit.none});
  

@override final  String id;
@override final  String config;
@override final  String hash;
@override final  String? exitIp;
@override final  String? sessionId;
@override final  String? ipType;
@override final  String? country;
@override final  String? city;
@override final  String? type;
@override final  int? uniqueIpsTtl;
@override@JsonKey() final  AppSplit split;

/// Create a copy of VpnConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VpnConfigCopyWith<_VpnConfig> get copyWith => __$VpnConfigCopyWithImpl<_VpnConfig>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VpnConfig&&(identical(other.id, id) || other.id == id)&&(identical(other.config, config) || other.config == config)&&(identical(other.hash, hash) || other.hash == hash)&&(identical(other.exitIp, exitIp) || other.exitIp == exitIp)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.ipType, ipType) || other.ipType == ipType)&&(identical(other.country, country) || other.country == country)&&(identical(other.city, city) || other.city == city)&&(identical(other.type, type) || other.type == type)&&(identical(other.uniqueIpsTtl, uniqueIpsTtl) || other.uniqueIpsTtl == uniqueIpsTtl)&&(identical(other.split, split) || other.split == split));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,config,hash,exitIp,sessionId,ipType,country,city,type,uniqueIpsTtl,split);
}

@override
String toString() {
    return 'VpnConfig(id: $id, config: $config, hash: $hash, exitIp: $exitIp, sessionId: $sessionId, ipType: $ipType, country: $country, city: $city, type: $type, uniqueIpsTtl: $uniqueIpsTtl, split: $split)';
}


}

/// @nodoc
abstract mixin class _$VpnConfigCopyWith<$Res> implements $VpnConfigCopyWith<$Res> {
  factory _$VpnConfigCopyWith(_VpnConfig value, $Res Function(_VpnConfig) _then) = __$VpnConfigCopyWithImpl;
@override @useResult
$Res call({
 String id, String config, String hash, String? exitIp, String? sessionId, String? ipType, String? country, String? city, String? type, int? uniqueIpsTtl, AppSplit split
});


@override $AppSplitCopyWith<$Res> get split;

}
/// @nodoc
class __$VpnConfigCopyWithImpl<$Res>
    implements _$VpnConfigCopyWith<$Res> {
  __$VpnConfigCopyWithImpl(this._self, this._then);

  final _VpnConfig _self;
  final $Res Function(_VpnConfig) _then;

/// Create a copy of VpnConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? config = null,Object? hash = null,Object? exitIp = freezed,Object? sessionId = freezed,Object? ipType = freezed,Object? country = freezed,Object? city = freezed,Object? type = freezed,Object? uniqueIpsTtl = freezed,Object? split = null,}) {
  return _then(_VpnConfig(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as String,hash: null == hash ? _self.hash : hash // ignore: cast_nullable_to_non_nullable
as String,exitIp: freezed == exitIp ? _self.exitIp : exitIp // ignore: cast_nullable_to_non_nullable
as String?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,ipType: freezed == ipType ? _self.ipType : ipType // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,uniqueIpsTtl: freezed == uniqueIpsTtl ? _self.uniqueIpsTtl : uniqueIpsTtl // ignore: cast_nullable_to_non_nullable
as int?,split: null == split ? _self.split : split // ignore: cast_nullable_to_non_nullable
as AppSplit,
  ));
}

/// Create a copy of VpnConfig
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AppSplitCopyWith<$Res> get split {
  
  return $AppSplitCopyWith<$Res>(_self.split, (value) {
    return _then(_self.copyWith(split: value));
  });
}
}

// dart format on
