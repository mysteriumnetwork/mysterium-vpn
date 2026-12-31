import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';

void main() {
  for (final (sent, expected) in [
    ('city_unavailable', UnavailableReason.city),
    ('target_ip_unavailable', UnavailableReason.favoriteIp),
    ('target_ip_instance', UnavailableReason.favoriteIp),
    ('no_instance', UnavailableReason.location),
    ('a_reason_from_the_future', UnavailableReason.location),
    ('', UnavailableReason.location),
    (null, UnavailableReason.location),
  ]) {
    test('$sent means ${expected.name}', () {
      expect(UnavailableReason.from(sent), expected);
    });
  }
}
