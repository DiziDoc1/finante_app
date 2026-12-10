import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Limbile disponibile în aplicație, în ordinea afișată în Setări.
const appLocales = [Locale('ro'), Locale('ru'), Locale('en')];

/// Numele fiecărei limbi, scris în limba respectivă.
const localeNames = {'ro': 'Română', 'ru': 'Русский', 'en': 'English'};

AppLocalizations _current = lookupAppLocalizations(const Locale('ro'));

/// Textele în limba curentă. Se poate folosi și în cod fără `BuildContext`
/// (formatare, sfaturi, statistici). Interfața se reconstruiește complet la
/// schimbarea limbii, deci valoarea e mereu actuală.
AppLocalizations get tr => _current;

/// Codul limbii curente: 'ro', 'ru' sau 'en'.
String get currentLang => _current.localeName;

void applyLocale(Locale locale) {
  _current = lookupAppLocalizations(locale);
  Intl.defaultLocale = locale.languageCode;
}

/// Limba sistemului, dacă e una suportată; altfel română.
Locale defaultLocale() {
  final sys = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return appLocales.firstWhere((l) => l.languageCode == sys,
      orElse: () => appLocales.first);
}
