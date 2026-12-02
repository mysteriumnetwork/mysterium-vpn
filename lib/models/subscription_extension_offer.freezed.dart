// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_extension_offer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SubscriptionExtensionOffer {

 int get days;/// Amount as the backend states it, without a currency.
 String get price; String get currency;
/// Create a copy of SubscriptionExtensionOffer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionExtensionOfferCopyWith<SubscriptionExtensionOffer> get copyWith => _$SubscriptionExtensionOfferCopyWithImpl<SubscriptionExtensionOffer>(this as SubscriptionExtensionOffer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubscriptionExtensionOffer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionExtensionOffer&&(identical(other.days, _this.days) || other.days == _this.days)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.currency, _this.currency) || other.currency == _this.currency));
}


@override
int get hashCode {
  final _this = this as SubscriptionExtensionOffer;
  return Object.hash(runtimeType,_this.days,_this.price,_this.currency);
}

@override
String toString() {
  final _this = this as SubscriptionExtensionOffer;
  return 'SubscriptionExtensionOffer(days: ${_this.days}, price: ${_this.price}, currency: ${_this.currency})';
}


}

/// @nodoc
abstract mixin class $SubscriptionExtensionOfferCopyWith<$Res>  {
  factory $SubscriptionExtensionOfferCopyWith(SubscriptionExtensionOffer value, $Res Function(SubscriptionExtensionOffer) _then) = _$SubscriptionExtensionOfferCopyWithImpl;
@useResult
$Res call({
 int days, String price, String currency
});




}
/// @nodoc
class _$SubscriptionExtensionOfferCopyWithImpl<$Res>
    implements $SubscriptionExtensionOfferCopyWith<$Res> {
  _$SubscriptionExtensionOfferCopyWithImpl(this._self, this._then);

  final SubscriptionExtensionOffer _self;
  final $Res Function(SubscriptionExtensionOffer) _then;

/// Create a copy of SubscriptionExtensionOffer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? days = null,Object? price = null,Object? currency = null,}) {
  return _then(SubscriptionExtensionOffer(
days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SubscriptionExtensionOffer].
extension SubscriptionExtensionOfferPatterns on SubscriptionExtensionOffer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubscriptionExtensionOffer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubscriptionExtensionOffer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubscriptionExtensionOffer value)  $default,){
final _that = this;
switch (_that) {
case _SubscriptionExtensionOffer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubscriptionExtensionOffer value)?  $default,){
final _that = this;
switch (_that) {
case _SubscriptionExtensionOffer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int days,  String price,  String currency)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubscriptionExtensionOffer() when $default != null:
return $default(_that.days,_that.price,_that.currency);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int days,  String price,  String currency)  $default,) {final _that = this;
switch (_that) {
case _SubscriptionExtensionOffer():
return $default(_that.days,_that.price,_that.currency);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int days,  String price,  String currency)?  $default,) {final _that = this;
switch (_that) {
case _SubscriptionExtensionOffer() when $default != null:
return $default(_that.days,_that.price,_that.currency);case _:
  return null;

}
}

}

/// @nodoc


class _SubscriptionExtensionOffer extends SubscriptionExtensionOffer {
   _SubscriptionExtensionOffer({required this.days, required this.price, required this.currency}): super._();
  

@override final  int days;
/// Amount as the backend states it, without a currency.
@override final  String price;
@override final  String currency;

/// Create a copy of SubscriptionExtensionOffer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionExtensionOfferCopyWith<_SubscriptionExtensionOffer> get copyWith => __$SubscriptionExtensionOfferCopyWithImpl<_SubscriptionExtensionOffer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubscriptionExtensionOffer&&(identical(other.days, days) || other.days == days)&&(identical(other.price, price) || other.price == price)&&(identical(other.currency, currency) || other.currency == currency));
}


@override
int get hashCode {
    return Object.hash(runtimeType,days,price,currency);
}

@override
String toString() {
    return 'SubscriptionExtensionOffer(days: $days, price: $price, currency: $currency)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionExtensionOfferCopyWith<$Res> implements $SubscriptionExtensionOfferCopyWith<$Res> {
  factory _$SubscriptionExtensionOfferCopyWith(_SubscriptionExtensionOffer value, $Res Function(_SubscriptionExtensionOffer) _then) = __$SubscriptionExtensionOfferCopyWithImpl;
@override @useResult
$Res call({
 int days, String price, String currency
});




}
/// @nodoc
class __$SubscriptionExtensionOfferCopyWithImpl<$Res>
    implements _$SubscriptionExtensionOfferCopyWith<$Res> {
  __$SubscriptionExtensionOfferCopyWithImpl(this._self, this._then);

  final _SubscriptionExtensionOffer _self;
  final $Res Function(_SubscriptionExtensionOffer) _then;

/// Create a copy of SubscriptionExtensionOffer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? days = null,Object? price = null,Object? currency = null,}) {
  return _then(_SubscriptionExtensionOffer(
days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
