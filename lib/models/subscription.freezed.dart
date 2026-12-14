// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Subscription {

 bool get active; String? get id; String? get planId; String? get gateway; DateTime? get activeUntil; bool? get expired; bool? get recurring; bool? get canceled; bool? get paused; bool? get pauseAllowed; bool? get extensionEligible; DateTime? get pausedFrom; DateTime? get pausedUntil; String? get storePlanId; DateTime? get periodStart; ExtraDuration? get extraDuration; OrderSummary? get orderSummary;
/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionCopyWith<Subscription> get copyWith => _$SubscriptionCopyWithImpl<Subscription>(this as Subscription, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Subscription;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Subscription&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.planId, _this.planId) || other.planId == _this.planId)&&(identical(other.gateway, _this.gateway) || other.gateway == _this.gateway)&&(identical(other.activeUntil, _this.activeUntil) || other.activeUntil == _this.activeUntil)&&(identical(other.expired, _this.expired) || other.expired == _this.expired)&&(identical(other.recurring, _this.recurring) || other.recurring == _this.recurring)&&(identical(other.canceled, _this.canceled) || other.canceled == _this.canceled)&&(identical(other.paused, _this.paused) || other.paused == _this.paused)&&(identical(other.pauseAllowed, _this.pauseAllowed) || other.pauseAllowed == _this.pauseAllowed)&&(identical(other.extensionEligible, _this.extensionEligible) || other.extensionEligible == _this.extensionEligible)&&(identical(other.pausedFrom, _this.pausedFrom) || other.pausedFrom == _this.pausedFrom)&&(identical(other.pausedUntil, _this.pausedUntil) || other.pausedUntil == _this.pausedUntil)&&(identical(other.storePlanId, _this.storePlanId) || other.storePlanId == _this.storePlanId)&&(identical(other.periodStart, _this.periodStart) || other.periodStart == _this.periodStart)&&(identical(other.extraDuration, _this.extraDuration) || other.extraDuration == _this.extraDuration)&&(identical(other.orderSummary, _this.orderSummary) || other.orderSummary == _this.orderSummary));
}


@override
int get hashCode {
  final _this = this as Subscription;
  return Object.hash(runtimeType,_this.active,_this.id,_this.planId,_this.gateway,_this.activeUntil,_this.expired,_this.recurring,_this.canceled,_this.paused,_this.pauseAllowed,_this.extensionEligible,_this.pausedFrom,_this.pausedUntil,_this.storePlanId,_this.periodStart,_this.extraDuration,_this.orderSummary);
}

@override
String toString() {
  final _this = this as Subscription;
  return 'Subscription(active: ${_this.active}, id: ${_this.id}, planId: ${_this.planId}, gateway: ${_this.gateway}, activeUntil: ${_this.activeUntil}, expired: ${_this.expired}, recurring: ${_this.recurring}, canceled: ${_this.canceled}, paused: ${_this.paused}, pauseAllowed: ${_this.pauseAllowed}, extensionEligible: ${_this.extensionEligible}, pausedFrom: ${_this.pausedFrom}, pausedUntil: ${_this.pausedUntil}, storePlanId: ${_this.storePlanId}, periodStart: ${_this.periodStart}, extraDuration: ${_this.extraDuration}, orderSummary: ${_this.orderSummary})';
}


}

/// @nodoc
abstract mixin class $SubscriptionCopyWith<$Res>  {
  factory $SubscriptionCopyWith(Subscription value, $Res Function(Subscription) _then) = _$SubscriptionCopyWithImpl;
@useResult
$Res call({
 bool active, String? id, String? planId, String? gateway, DateTime? activeUntil, bool? expired, bool? recurring, bool? canceled, bool? paused, bool? pauseAllowed, bool? extensionEligible, DateTime? pausedFrom, DateTime? pausedUntil, String? storePlanId, DateTime? periodStart, ExtraDuration? extraDuration, OrderSummary? orderSummary
});


$ExtraDurationCopyWith<$Res>? get extraDuration;$OrderSummaryCopyWith<$Res>? get orderSummary;

}
/// @nodoc
class _$SubscriptionCopyWithImpl<$Res>
    implements $SubscriptionCopyWith<$Res> {
  _$SubscriptionCopyWithImpl(this._self, this._then);

  final Subscription _self;
  final $Res Function(Subscription) _then;

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,Object? id = freezed,Object? planId = freezed,Object? gateway = freezed,Object? activeUntil = freezed,Object? expired = freezed,Object? recurring = freezed,Object? canceled = freezed,Object? paused = freezed,Object? pauseAllowed = freezed,Object? extensionEligible = freezed,Object? pausedFrom = freezed,Object? pausedUntil = freezed,Object? storePlanId = freezed,Object? periodStart = freezed,Object? extraDuration = freezed,Object? orderSummary = freezed,}) {
  return _then(Subscription(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,planId: freezed == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String?,gateway: freezed == gateway ? _self.gateway : gateway // ignore: cast_nullable_to_non_nullable
as String?,activeUntil: freezed == activeUntil ? _self.activeUntil : activeUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,expired: freezed == expired ? _self.expired : expired // ignore: cast_nullable_to_non_nullable
as bool?,recurring: freezed == recurring ? _self.recurring : recurring // ignore: cast_nullable_to_non_nullable
as bool?,canceled: freezed == canceled ? _self.canceled : canceled // ignore: cast_nullable_to_non_nullable
as bool?,paused: freezed == paused ? _self.paused : paused // ignore: cast_nullable_to_non_nullable
as bool?,pauseAllowed: freezed == pauseAllowed ? _self.pauseAllowed : pauseAllowed // ignore: cast_nullable_to_non_nullable
as bool?,extensionEligible: freezed == extensionEligible ? _self.extensionEligible : extensionEligible // ignore: cast_nullable_to_non_nullable
as bool?,pausedFrom: freezed == pausedFrom ? _self.pausedFrom : pausedFrom // ignore: cast_nullable_to_non_nullable
as DateTime?,pausedUntil: freezed == pausedUntil ? _self.pausedUntil : pausedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,storePlanId: freezed == storePlanId ? _self.storePlanId : storePlanId // ignore: cast_nullable_to_non_nullable
as String?,periodStart: freezed == periodStart ? _self.periodStart : periodStart // ignore: cast_nullable_to_non_nullable
as DateTime?,extraDuration: freezed == extraDuration ? _self.extraDuration : extraDuration // ignore: cast_nullable_to_non_nullable
as ExtraDuration?,orderSummary: freezed == orderSummary ? _self.orderSummary : orderSummary // ignore: cast_nullable_to_non_nullable
as OrderSummary?,
  ));
}
/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ExtraDurationCopyWith<$Res>? get extraDuration {
    if (_self.extraDuration == null) {
    return null;
  }

  return $ExtraDurationCopyWith<$Res>(_self.extraDuration!, (value) {
    return _then(_self.copyWith(extraDuration: value));
  });
}/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OrderSummaryCopyWith<$Res>? get orderSummary {
    if (_self.orderSummary == null) {
    return null;
  }

  return $OrderSummaryCopyWith<$Res>(_self.orderSummary!, (value) {
    return _then(_self.copyWith(orderSummary: value));
  });
}
}


/// Adds pattern-matching-related methods to [Subscription].
extension SubscriptionPatterns on Subscription {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Subscription value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Subscription() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Subscription value)  $default,){
final _that = this;
switch (_that) {
case _Subscription():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Subscription value)?  $default,){
final _that = this;
switch (_that) {
case _Subscription() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool active,  String? id,  String? planId,  String? gateway,  DateTime? activeUntil,  bool? expired,  bool? recurring,  bool? canceled,  bool? paused,  bool? pauseAllowed,  bool? extensionEligible,  DateTime? pausedFrom,  DateTime? pausedUntil,  String? storePlanId,  DateTime? periodStart,  ExtraDuration? extraDuration,  OrderSummary? orderSummary)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Subscription() when $default != null:
return $default(_that.active,_that.id,_that.planId,_that.gateway,_that.activeUntil,_that.expired,_that.recurring,_that.canceled,_that.paused,_that.pauseAllowed,_that.extensionEligible,_that.pausedFrom,_that.pausedUntil,_that.storePlanId,_that.periodStart,_that.extraDuration,_that.orderSummary);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool active,  String? id,  String? planId,  String? gateway,  DateTime? activeUntil,  bool? expired,  bool? recurring,  bool? canceled,  bool? paused,  bool? pauseAllowed,  bool? extensionEligible,  DateTime? pausedFrom,  DateTime? pausedUntil,  String? storePlanId,  DateTime? periodStart,  ExtraDuration? extraDuration,  OrderSummary? orderSummary)  $default,) {final _that = this;
switch (_that) {
case _Subscription():
return $default(_that.active,_that.id,_that.planId,_that.gateway,_that.activeUntil,_that.expired,_that.recurring,_that.canceled,_that.paused,_that.pauseAllowed,_that.extensionEligible,_that.pausedFrom,_that.pausedUntil,_that.storePlanId,_that.periodStart,_that.extraDuration,_that.orderSummary);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool active,  String? id,  String? planId,  String? gateway,  DateTime? activeUntil,  bool? expired,  bool? recurring,  bool? canceled,  bool? paused,  bool? pauseAllowed,  bool? extensionEligible,  DateTime? pausedFrom,  DateTime? pausedUntil,  String? storePlanId,  DateTime? periodStart,  ExtraDuration? extraDuration,  OrderSummary? orderSummary)?  $default,) {final _that = this;
switch (_that) {
case _Subscription() when $default != null:
return $default(_that.active,_that.id,_that.planId,_that.gateway,_that.activeUntil,_that.expired,_that.recurring,_that.canceled,_that.paused,_that.pauseAllowed,_that.extensionEligible,_that.pausedFrom,_that.pausedUntil,_that.storePlanId,_that.periodStart,_that.extraDuration,_that.orderSummary);case _:
  return null;

}
}

}

/// @nodoc


class _Subscription extends Subscription {
   _Subscription({required this.active, this.id, this.planId, this.gateway, this.activeUntil, this.expired, this.recurring, this.canceled, this.paused, this.pauseAllowed, this.extensionEligible, this.pausedFrom, this.pausedUntil, this.storePlanId, this.periodStart, this.extraDuration, this.orderSummary}): super._();
  

@override final  bool active;
@override final  String? id;
@override final  String? planId;
@override final  String? gateway;
@override final  DateTime? activeUntil;
@override final  bool? expired;
@override final  bool? recurring;
@override final  bool? canceled;
@override final  bool? paused;
@override final  bool? pauseAllowed;
@override final  bool? extensionEligible;
@override final  DateTime? pausedFrom;
@override final  DateTime? pausedUntil;
@override final  String? storePlanId;
@override final  DateTime? periodStart;
@override final  ExtraDuration? extraDuration;
@override final  OrderSummary? orderSummary;

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionCopyWith<_Subscription> get copyWith => __$SubscriptionCopyWithImpl<_Subscription>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Subscription&&(identical(other.active, active) || other.active == active)&&(identical(other.id, id) || other.id == id)&&(identical(other.planId, planId) || other.planId == planId)&&(identical(other.gateway, gateway) || other.gateway == gateway)&&(identical(other.activeUntil, activeUntil) || other.activeUntil == activeUntil)&&(identical(other.expired, expired) || other.expired == expired)&&(identical(other.recurring, recurring) || other.recurring == recurring)&&(identical(other.canceled, canceled) || other.canceled == canceled)&&(identical(other.paused, paused) || other.paused == paused)&&(identical(other.pauseAllowed, pauseAllowed) || other.pauseAllowed == pauseAllowed)&&(identical(other.extensionEligible, extensionEligible) || other.extensionEligible == extensionEligible)&&(identical(other.pausedFrom, pausedFrom) || other.pausedFrom == pausedFrom)&&(identical(other.pausedUntil, pausedUntil) || other.pausedUntil == pausedUntil)&&(identical(other.storePlanId, storePlanId) || other.storePlanId == storePlanId)&&(identical(other.periodStart, periodStart) || other.periodStart == periodStart)&&(identical(other.extraDuration, extraDuration) || other.extraDuration == extraDuration)&&(identical(other.orderSummary, orderSummary) || other.orderSummary == orderSummary));
}


@override
int get hashCode {
    return Object.hash(runtimeType,active,id,planId,gateway,activeUntil,expired,recurring,canceled,paused,pauseAllowed,extensionEligible,pausedFrom,pausedUntil,storePlanId,periodStart,extraDuration,orderSummary);
}

@override
String toString() {
    return 'Subscription(active: $active, id: $id, planId: $planId, gateway: $gateway, activeUntil: $activeUntil, expired: $expired, recurring: $recurring, canceled: $canceled, paused: $paused, pauseAllowed: $pauseAllowed, extensionEligible: $extensionEligible, pausedFrom: $pausedFrom, pausedUntil: $pausedUntil, storePlanId: $storePlanId, periodStart: $periodStart, extraDuration: $extraDuration, orderSummary: $orderSummary)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionCopyWith<$Res> implements $SubscriptionCopyWith<$Res> {
  factory _$SubscriptionCopyWith(_Subscription value, $Res Function(_Subscription) _then) = __$SubscriptionCopyWithImpl;
@override @useResult
$Res call({
 bool active, String? id, String? planId, String? gateway, DateTime? activeUntil, bool? expired, bool? recurring, bool? canceled, bool? paused, bool? pauseAllowed, bool? extensionEligible, DateTime? pausedFrom, DateTime? pausedUntil, String? storePlanId, DateTime? periodStart, ExtraDuration? extraDuration, OrderSummary? orderSummary
});


@override $ExtraDurationCopyWith<$Res>? get extraDuration;@override $OrderSummaryCopyWith<$Res>? get orderSummary;

}
/// @nodoc
class __$SubscriptionCopyWithImpl<$Res>
    implements _$SubscriptionCopyWith<$Res> {
  __$SubscriptionCopyWithImpl(this._self, this._then);

  final _Subscription _self;
  final $Res Function(_Subscription) _then;

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? active = null,Object? id = freezed,Object? planId = freezed,Object? gateway = freezed,Object? activeUntil = freezed,Object? expired = freezed,Object? recurring = freezed,Object? canceled = freezed,Object? paused = freezed,Object? pauseAllowed = freezed,Object? extensionEligible = freezed,Object? pausedFrom = freezed,Object? pausedUntil = freezed,Object? storePlanId = freezed,Object? periodStart = freezed,Object? extraDuration = freezed,Object? orderSummary = freezed,}) {
  return _then(_Subscription(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,planId: freezed == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String?,gateway: freezed == gateway ? _self.gateway : gateway // ignore: cast_nullable_to_non_nullable
as String?,activeUntil: freezed == activeUntil ? _self.activeUntil : activeUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,expired: freezed == expired ? _self.expired : expired // ignore: cast_nullable_to_non_nullable
as bool?,recurring: freezed == recurring ? _self.recurring : recurring // ignore: cast_nullable_to_non_nullable
as bool?,canceled: freezed == canceled ? _self.canceled : canceled // ignore: cast_nullable_to_non_nullable
as bool?,paused: freezed == paused ? _self.paused : paused // ignore: cast_nullable_to_non_nullable
as bool?,pauseAllowed: freezed == pauseAllowed ? _self.pauseAllowed : pauseAllowed // ignore: cast_nullable_to_non_nullable
as bool?,extensionEligible: freezed == extensionEligible ? _self.extensionEligible : extensionEligible // ignore: cast_nullable_to_non_nullable
as bool?,pausedFrom: freezed == pausedFrom ? _self.pausedFrom : pausedFrom // ignore: cast_nullable_to_non_nullable
as DateTime?,pausedUntil: freezed == pausedUntil ? _self.pausedUntil : pausedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,storePlanId: freezed == storePlanId ? _self.storePlanId : storePlanId // ignore: cast_nullable_to_non_nullable
as String?,periodStart: freezed == periodStart ? _self.periodStart : periodStart // ignore: cast_nullable_to_non_nullable
as DateTime?,extraDuration: freezed == extraDuration ? _self.extraDuration : extraDuration // ignore: cast_nullable_to_non_nullable
as ExtraDuration?,orderSummary: freezed == orderSummary ? _self.orderSummary : orderSummary // ignore: cast_nullable_to_non_nullable
as OrderSummary?,
  ));
}

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ExtraDurationCopyWith<$Res>? get extraDuration {
    if (_self.extraDuration == null) {
    return null;
  }

  return $ExtraDurationCopyWith<$Res>(_self.extraDuration!, (value) {
    return _then(_self.copyWith(extraDuration: value));
  });
}/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OrderSummaryCopyWith<$Res>? get orderSummary {
    if (_self.orderSummary == null) {
    return null;
  }

  return $OrderSummaryCopyWith<$Res>(_self.orderSummary!, (value) {
    return _then(_self.copyWith(orderSummary: value));
  });
}
}

// dart format on
