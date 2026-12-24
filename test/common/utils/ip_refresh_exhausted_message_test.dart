import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/utils/ip_refresh_exhausted_message.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

void main() {
  test('a country intent uses the country message', () {
    expect(
      ipRefreshExhaustedMessage(isCountry: true, locationName: 'Germany'),
      S.current.ipRefreshExhaustedCountry('Germany'),
    );
  });

  test('a city intent uses the city message', () {
    expect(
      ipRefreshExhaustedMessage(isCountry: false, locationName: 'Berlin'),
      S.current.ipRefreshExhaustedCity('Berlin'),
    );
  });
}
