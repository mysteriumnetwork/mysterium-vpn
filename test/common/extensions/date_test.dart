import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/extensions/date.dart';

void main() {
  group('Duration.toMinutesSeconds', () {
    test('pads minutes and seconds', () {
      expect(const Duration(seconds: 137).toMinutesSeconds(), '02:17');
      expect(const Duration(seconds: 5).toMinutesSeconds(), '00:05');
      expect(Duration.zero.toMinutesSeconds(), '00:00');
    });

    // A countdown has no hours field, so a full hour stays in minutes.
    test('does not wrap minutes at an hour', () {
      expect(const Duration(hours: 1).toMinutesSeconds(), '60:00');
      expect(const Duration(minutes: 75, seconds: 9).toMinutesSeconds(), '75:09');
    });

    // Rounded up, so a countdown reads 00:00 only once nothing is left.
    test('rounds a partial second up', () {
      expect(const Duration(milliseconds: 136400).toMinutesSeconds(), '02:17');
      expect(const Duration(milliseconds: 1).toMinutesSeconds(), '00:01');
    });

    test('treats a negative duration as zero', () {
      expect(const Duration(seconds: -3).toMinutesSeconds(), '00:00');
    });
  });
}
