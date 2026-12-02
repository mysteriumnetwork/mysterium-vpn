import 'package:freezed_annotation/freezed_annotation.dart';

part 'subscription_extension_offer.freezed.dart';

/// A one-off paid extension of the current period, e.g. 7 more days for $4.62.
@freezed
abstract class SubscriptionExtensionOffer with _$SubscriptionExtensionOffer {
  factory SubscriptionExtensionOffer({
    required int days,

    /// Amount as the backend states it, without a currency.
    required String price,
    required String currency,
  }) = _SubscriptionExtensionOffer;

  SubscriptionExtensionOffer._();

  String get formattedPrice => switch (currency.toLowerCase()) {
    'usd' => '\$$price',
    _ => '$price ${currency.toUpperCase()}',
  };
}
