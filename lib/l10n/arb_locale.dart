import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

/// Single source of truth for the locales the app supports — the set `S` was
/// generated for. Drives the language picker, locale persistence, and loading.
List<Locale> get supportedLocales => S.delegate.supportedLocales;

/// Matches a device or persisted locale to a supported one: exact tag, then
/// language + region (zh-Hant-TW -> zh-TW), then language only, then the default.
/// Traditional Chinese (Hant script, or TW/HK/MO region) prefers zh-TW over zh;
/// an explicit Simplified script (zh-Hans-*) always stays on zh.
Locale resolveSupportedLocale(Locale source) {
  final region = _matchRegion(source);
  bool sameLanguage(Locale e) => e.languageCode == source.languageCode;
  return supportedLocales.firstWhereOrNull((e) => e.toLanguageTag() == source.toLanguageTag()) ??
      supportedLocales.firstWhereOrNull((e) => sameLanguage(e) && e.countryCode == region) ??
      supportedLocales.firstWhereOrNull(sameLanguage) ??
      kFallbackLocale;
}

String? _matchRegion(Locale locale) {
  if (locale.languageCode != 'zh') {
    return locale.countryCode;
  }
  if (locale.scriptCode == 'Hans') {
    return null;
  }
  if (locale.scriptCode == 'Hant' || const {'TW', 'HK', 'MO'}.contains(locale.countryCode)) {
    return 'TW';
  }
  return locale.countryCode;
}

/// Resolves a (possibly country-coded) app locale to the locale `S` should load:
/// keeps the country code only when a dedicated ARB exists (e.g. pt-BR), else
/// falls back to the languageCode.
Locale arbLocaleFor(Locale locale) {
  if (locale.countryCode == null) {
    return locale;
  }
  final full = Locale(locale.languageCode, locale.countryCode);
  return supportedLocales.contains(full) ? full : Locale(locale.languageCode);
}

Locale? _loadedArbLocale;

/// The app's active locale, kept in sync with `S.current` by [loadLocalizations].
/// Prefer this over `Localizations.localeOf` for display-time locale reads that
/// must match `S.current` — `Localizations` can lag or differ per context on a
/// switch, yielding stale values (e.g. location names).
Locale activeLocale = kFallbackLocale;

/// Bumped after an over-the-air translation update so the widget tree rebuilds
/// and re-reads `S.current` — `S.load` alone doesn't notify Flutter.
final localizationRevision = ValueNotifier<int>(0);

/// Loads `S` for [locale] (resolved via [arbLocaleFor]), skipping when that ARB
/// locale is already active. Pass [force] after an OTA update to reload the same
/// locale with refreshed translations.
Future<void> loadLocalizations(Locale locale, {bool force = false}) async {
  activeLocale = locale;
  final target = arbLocaleFor(locale);
  if (!force && target == _loadedArbLocale) {
    return;
  }
  _loadedArbLocale = target;
  await S.load(target);
}
