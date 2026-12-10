import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/utils/placeholder_span.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

void main() {
  const bold = TextStyle(fontWeight: FontWeight.w600);

  // Some locales lead with the value; a translation without it would drop it silently.
  test('every locale keeps the value, styled, wherever its sentence puts it', () async {
    addTearDown(() => S.load(const Locale('en')));
    for (final locale in S.delegate.supportedLocales) {
      await S.load(locale);
      final span = placeholderSpan(S.current.ipRefreshLimitReached, '02:17', style: bold);

      final styled = span.children?.cast<TextSpan>().where((child) => child.style != null);
      expect(styled?.single.text, '02:17', reason: '$locale');
      expect(styled?.single.style, bold, reason: '$locale');
      expect(span.toPlainText(), S.current.ipRefreshLimitReached('02:17'), reason: '$locale');
    }
  });

  test('a message without the placeholder comes back unchanged', () {
    final span = placeholderSpan((_) => 'Nothing to fill in', '02:17', style: bold);

    expect(span.toPlainText(), 'Nothing to fill in');
  });
}
