import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/features/categories/categorizer.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:finante_app/features/import/maib_statement_parser.dart';
import 'package:flutter_test/flutter_test.dart';

// Sume fictive.
void main() {
  test('depunerea la bancomat e transfer, retragerea e numerar', () {
    final c = Categorizer.defaults();
    expect(merchantForStatement('ATM MAIB REC FF', amount: 1500), 'Depunere numerar ATM');
    expect(merchantForStatement('ATM MAIB REC FF', amount: -1500), 'Retragere numerar ATM');
    expect(c.categorize(description: 'ATM MAIB REC FF', amount: 1500), Cat.transfer);
    expect(c.categorize(description: 'ATM MAIB REC FF', amount: -1500), Cat.cash);
  });

  test('migrarea v4 corectează depunerile deja importate', () async {
    final db = AppDatabase(NativeDatabase.memory(), isServer: true);
    await db.saveTransaction(TransactionsCompanion.insert(
      id: 'atm1',
      date: DateTime(2026, 12, 7),
      amount: 1500,
      description: 'ATM MAIB REC FF',
      merchant: 'Retragere numerar ATM',
      categoryId: const Value(Cat.cash),
      source: 'statement',
      updatedAt: 0,
    ));
    await db.fixAtmDeposits();
    final t = (await db.transactionsBetween(DateTime(2026, 12), DateTime(2027))).single;
    expect(t.merchant, 'Depunere numerar ATM');
    expect(t.categoryId, Cat.transfer);
  });
}
