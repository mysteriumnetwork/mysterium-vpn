import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/l10n/arb_locale.dart';

void main() {
  const zhTW = Locale('zh', 'TW');
  const zh = Locale('zh');

  group('resolveSupportedLocale', () {
    test('Traditional Chinese devices resolve to zh-TW', () {
      for (final device in const [
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'HK'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        Locale('zh', 'TW'),
        Locale('zh', 'HK'),
        Locale('zh', 'MO'),
      ]) {
        expect(resolveSupportedLocale(device), zhTW, reason: device.toLanguageTag());
      }
    });

    test('Simplified Chinese devices (including explicit Hans in TW/HK/MO) stay on zh', () {
      for (final device in const [
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'HK'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'TW'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'MO'),
        Locale('zh', 'CN'),
        Locale('zh', 'SG'),
        Locale('zh'),
      ]) {
        expect(resolveSupportedLocale(device), zh, reason: device.toLanguageTag());
      }
    });

    test('existing behaviour is unchanged for other locales', () {
      expect(resolveSupportedLocale(const Locale('pt', 'BR')), const Locale('pt', 'BR'));
      expect(resolveSupportedLocale(const Locale('pt', 'PT')), const Locale('pt'));
      expect(resolveSupportedLocale(const Locale('de', 'DE')), const Locale('de'));
      expect(resolveSupportedLocale(const Locale('zz')), kFallbackLocale);
    });
  });

  test('zh-TW keeps its country code when loading S', () async {
    expect(arbLocaleFor(zhTW), zhTW);
    await S.load(zhTW);
    expect(S.current.settings, '設定');
    expect(S.current.locationItemNodeCount(0), '0 個 IP');
    expect(S.current.sendAgain(5), '重新傳送 (5)');
    await S.load(zh);
    expect(S.current.settings, '设置');
  });
}
