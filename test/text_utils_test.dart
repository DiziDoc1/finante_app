import 'package:finante_app/core/text_utils.dart';
import 'package:finante_app/features/categories/categorizer.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeMerchant', () {
    final cases = {
      'LINELLA 118': 'Linella',
      'KAUFLAND 1140 C(51)': 'Kaufland',
      'ROMPETROL PECO 86': 'Rompetrol',
      'Spotify P48BD8B581': 'Spotify',
      'GOOGLE*TELEGRAM': 'Telegram',
      'NOW OIL RETAIL SRL': 'Now Oil',
      'glovoapp com': 'Glovoapp',
      'L197': 'L197',
      'Achitare prin QR MIA\nCodru Creativ S.r.l.': 'Codru Creativ',
      'MAIB AUTOSPALATORIE\nMO': 'Maib Autospalatorie',
      'Tasty kebab': 'Tasty Kebab',
    };
    cases.forEach((input, expected) {
      test(input.replaceAll('\n', ' / '), () => expect(normalizeMerchant(input), expected));
    });
  });

  group('parseLocaleAmount', () {
    final cases = {
      '81,63': 81.63,
      '81.63': 81.63,
      '1 234,56': 1234.56,
      '1.234,56': 1234.56,
      '1,234.56': 1234.56,
      '1 100.00': 1100.00,
      '-399.43': -399.43,
      '1,234': 1234.0,
      '5': 5.0,
    };
    cases.forEach((input, expected) {
      test(input, () => expect(parseLocaleAmount(input), expected));
    });
    test('text invalid', () => expect(parseLocaleAmount('abc'), isNull));
  });

  group('Categorizer', () {
    final c = Categorizer.defaults();
    String cat(String d, [double amount = -10]) =>
        c.categorize(description: d, amount: amount);

    test('cuvinte întregi: NOW nu se potrivește în KNOWLEDGE', () {
      expect(cat('NOW'), Cat.fuel);
      expect(cat('KNOWLEDGE CENTER'), Cat.other);
    });
    test('fără diacritice și majuscule', () {
      expect(cat('Spălătorie auto'), Cat.carService);
      expect(cat('farmacia familiei'), Cat.care);
    });
    test('regex-uri: L197 și credite', () {
      expect(cat('L197'), Cat.food);
      expect(cat('Achitare Dob. Sold Rest.'), Cat.credit);
      expect(cat('Achitare Dobanda\nRestanta'), Cat.credit);
    });
    test('fallback: venit pentru sume pozitive, Altele pentru cheltuieli', () {
      expect(cat('Ceva necunoscut', 100), Cat.income);
      expect(cat('Ceva necunoscut', -100), Cat.other);
    });
    test('regula utilizatorului bate regula implicită', () {
      final custom = Categorizer([
        ...[
          for (final r in defaultRules)
            MatchRule(
                pattern: r.pattern,
                isRegex: r.isRegex,
                categoryId: r.categoryId,
                priority: r.priority)
        ],
        MatchRule(
            pattern: 'FOXY', isRegex: false, categoryId: Cat.gambling, priority: 60, fromUser: true),
      ]);
      expect(custom.categorize(description: 'FOXY', amount: -82), Cat.gambling);
    });
  });
}
