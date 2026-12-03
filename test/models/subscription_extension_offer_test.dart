import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/models/models.dart';

void main() {
  group('SubscriptionExtensionOffer.formattedPrice', () {
    test('prefixes a dollar price with its symbol', () {
      final offer = SubscriptionExtensionOffer(days: 7, price: '4.62', currency: 'USD');

      expect(offer.formattedPrice, r'$4.62');
    });

    test('matches the currency code whatever its case', () {
      final offer = SubscriptionExtensionOffer(days: 7, price: '4.62', currency: 'usd');

      expect(offer.formattedPrice, r'$4.62');
    });

    test('falls back to the code for a currency without a known symbol', () {
      final offer = SubscriptionExtensionOffer(days: 7, price: '4.10', currency: 'eur');

      expect(offer.formattedPrice, '4.10 EUR');
    });
  });
}
