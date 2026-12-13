import '../../core/text_utils.dart';
import '../categories/defaults.dart';

/// Recunoașterea transferurilor între cardurile și conturile utilizatorului.
///
/// Un transfer propriu nu e nici venit, nici cheltuială: ambele capete
/// (ieșirea de pe un card și intrarea pe celălalt) devin [Cat.transfer].

/// Un capăt al unui transfer: `card:1234` sau `acct:22500000001`.
typedef Endpoint = String;

Endpoint cardEnd(String last4) => 'card:$last4';
Endpoint accountEnd(String number) => 'acct:$number';

/// De unde și unde au mers banii, după textul din extras sau notificare.
class TransferEnds {
  final Endpoint? from;
  final Endpoint? to;
  const TransferEnds(this.from, this.to);

  @override
  String toString() => '$from → $to';
}

// „435696***6954”, „***6954”, „****6954”, „••••6954”.
const _mask = r'(?:\d{0,6}\s?[*•]{2,}\s?)?(\d{4})\b';
final _fromCard = RegExp('DE PE CARD(?:UL)?\\s*$_mask');
final _fromAcct = RegExp(r'DE PE CONT(?:UL)?\s*(\d{6,})');
final _toCard = RegExp('(?:PE|CATRE) CARD(?:UL)?\\s*$_mask');
final _toAcct = RegExp(r'(?:PE|CATRE) CONT(?:UL)?\s*(\d{6,})');

/// Capetele unui rând. [cardLast4] e cardul pe care l-a trecut banca sau
/// parserul; folosit doar când textul nu spune altceva.
TransferEnds transferEnds(String description, double amount, String? cardLast4) {
  var s = stripDiacritics(description).toUpperCase();
  Endpoint? from, to;
  final fc = _fromCard.firstMatch(s);
  final fa = _fromAcct.firstMatch(s);
  if (fc != null) {
    from = cardEnd(fc.group(1)!);
    s = s.replaceRange(fc.start, fc.end, ' ');
  } else if (fa != null) {
    from = accountEnd(fa.group(1)!);
    s = s.replaceRange(fa.start, fa.end, ' ');
  }
  final tc = _toCard.firstMatch(s);
  final ta = _toAcct.firstMatch(s);
  if (tc != null) {
    to = cardEnd(tc.group(1)!);
  } else if (ta != null) {
    to = accountEnd(ta.group(1)!);
  }
  final own = cardLast4 == null ? null : cardEnd(cardLast4);
  if (own != null) {
    // Partea nespusă din text e cardul rândului (dacă nu e chiar celălalt capăt).
    if (amount < 0 && from == null && to != own) from = own;
    if (amount > 0 && to == null && from != own) to = own;
  }
  return TransferEnds(from, to);
}

/// Categoriile între care se caută transferurile proprii.
const _transferLike = {Cat.transfer, Cat.sent, Cat.received};

/// Un rând văzut de algoritm (independent de baza de date, ca să fie testabil).
class OwnTransferRow {
  final String id;
  final DateTime date;
  final double amount;
  final String description;
  final String? cardLast4;
  final String? categoryId;
  final bool locked;

  const OwnTransferRow({
    required this.id,
    required this.date,
    required this.amount,
    required this.description,
    required this.cardLast4,
    required this.categoryId,
    required this.locked,
  });
}

/// Rândurile (id-uri) care trebuie să devină [Cat.transfer], fiindcă sunt
/// mutări de bani între capetele din [own].
///
/// - un rând care numește un card/cont propriu ca celălalt capăt
///   („către cardul ***6895”, „de pe cardul ***6954”);
/// - o ieșire și o intrare cu aceeași sumă, la cel mult 2 zile distanță, când
///   ieșirea a mers chiar pe cardul intrării, intrarea vine de pe cardul
///   ieșirii, sau pleacă de pe un capăt propriu și ajung pe altul.
///
/// O ieșire și o intrare pe același card fără alt capăt numit (de ex. un
/// transfer anulat și returnat) nu sunt atinse. Rândurile cu categorie aleasă
/// manual nu se schimbă.
Set<String> findOwnTransfers(List<OwnTransferRow> rows, Set<Endpoint> own) {
  final result = <String>{};
  if (own.isEmpty) return result;
  final ends = {
    for (final r in rows) r.id: transferEnds(r.description, r.amount, r.cardLast4)
  };
  final candidates = [
    for (final r in rows)
      if (!r.locked && _transferLike.contains(r.categoryId) && r.amount != 0) r
  ];

  bool isOwn(Endpoint? e) => e != null && own.contains(e);

  // 1. Un singur rând care numește ambele capete proprii sau celălalt capăt propriu.
  for (final r in candidates) {
    if (r.categoryId == Cat.transfer) continue;
    final e = ends[r.id]!;
    final other = r.amount < 0 ? e.to : e.from;
    final self = r.amount < 0 ? e.from : e.to;
    if (isOwn(other) && other != self) result.add(r.id);
  }

  // 2. Perechi ieșire / intrare.
  final outs = candidates.where((r) => r.amount < 0).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final ins = candidates.where((r) => r.amount > 0).toList();
  final paired = <String>{};
  for (final o in outs) {
    final eo = ends[o.id]!;
    OwnTransferRow? best;
    var bestDiff = const Duration(days: 3);
    for (final i in ins) {
      if (paired.contains(i.id)) continue;
      if ((i.amount + o.amount).abs() >= 0.011) continue;
      final diff = i.date.difference(o.date).abs();
      if (diff > const Duration(days: 2)) continue;
      if (o.categoryId == Cat.transfer && i.categoryId == Cat.transfer) continue;
      final ei = ends[i.id]!;
      final match = (eo.to != null && eo.to == ei.to && isOwn(ei.to)) ||
          (ei.from != null && ei.from == eo.from && isOwn(eo.from)) ||
          (isOwn(eo.from) && isOwn(ei.to) && eo.from != ei.to);
      if (!match) continue;
      if (diff < bestDiff) {
        best = i;
        bestDiff = diff;
      }
    }
    if (best != null) {
      paired.add(best.id);
      if (o.categoryId != Cat.transfer) result.add(o.id);
      if (best.categoryId != Cat.transfer) result.add(best.id);
    }
  }
  return result;
}

/// Cardurile și conturile proprii care se pot afla dintr-un rând de extras:
/// cardul unei plăți din secțiunea „Cardul” și cardul de pe care pleacă un
/// transfer („de pe cardul …”).
Set<Endpoint> ownEndsFromStatementRow(
    {required String description, required String section, String? cardLast4}) {
  final out = <Endpoint>{};
  final s = stripDiacritics(description).toUpperCase();
  if (section == 'card' && cardLast4 != null) out.add(cardEnd(cardLast4));
  final fc = _fromCard.firstMatch(s);
  if (fc != null && s.contains('IESIRE')) {
    out.add(cardEnd(fc.group(1)!));
  }
  return out;
}
