import '../../core/text_utils.dart';
import 'defaults.dart';

/// O regulă pregătită pentru potrivire (independentă de baza de date, ca să
/// poată fi testată ușor).
class MatchRule {
  final String pattern;
  final bool isRegex;
  final String categoryId;
  final int priority;
  final bool fromUser;
  late final RegExp _re;

  MatchRule({
    required this.pattern,
    required this.isRegex,
    required this.categoryId,
    required this.priority,
    this.fromUser = false,
  }) {
    if (isRegex) {
      _re = RegExp(pattern, caseSensitive: false);
    } else {
      final p = RegExp.escape(matchForm(pattern));
      _re = RegExp('(^| )$p( |\$)');
    }
  }

  /// Regulile utilizatorului bat întotdeauna regulile implicite.
  int get effectivePriority => priority + (fromUser ? 1000 : 0);

  bool matches(String normalized) {
    try {
      return _re.hasMatch(normalized);
    } catch (_) {
      return false;
    }
  }
}

class Categorizer {
  final List<MatchRule> _rules;

  Categorizer(List<MatchRule> rules)
      : _rules = [...rules]..sort((a, b) {
          final p = b.effectivePriority.compareTo(a.effectivePriority);
          if (p != 0) return p;
          // La prioritate egală, pattern-ul mai lung (mai specific) câștigă.
          return b.pattern.length.compareTo(a.pattern.length);
        });

  factory Categorizer.defaults() => Categorizer([
        for (final r in defaultRules)
          MatchRule(
              pattern: r.pattern,
              isRegex: r.isRegex,
              categoryId: r.categoryId,
              priority: r.priority),
      ]);

  /// Alege categoria pentru o tranzacție. Caută întâi în descriere, apoi în
  /// numele comerciantului. Dacă nu se potrivește nimic: venit pentru sume
  /// pozitive, „Altele” pentru cheltuieli.
  String categorize({
    required String description,
    String? merchant,
    required double amount,
  }) {
    final texts = <String>{
      matchForm(description),
      if (merchant != null) matchForm(merchant),
    };
    for (final rule in _rules) {
      for (final t in texts) {
        if (rule.matches(t)) {
          // Numerar depus la bancomat: banii tăi, mutați în cont (transfer),
          // nu o cheltuială negativă.
          if (rule.categoryId == Cat.cash && amount > 0) return Cat.transfer;
          return rule.categoryId;
        }
      }
    }
    return amount > 0 ? Cat.income : Cat.other;
  }

  /// Ce regulă s-ar aplica (pentru a explica utilizatorului alegerea).
  MatchRule? explain(String description, {String? merchant}) {
    final texts = {
      matchForm(description),
      if (merchant != null) matchForm(merchant),
    };
    for (final rule in _rules) {
      if (texts.any(rule.matches)) return rule;
    }
    return null;
  }
}
