import 'package:drift/drift.dart';

/// Coloane comune pentru toate tabelele sincronizate între telefon și PC.
///
/// * [updatedAt]       – momentul ultimei modificări (ms, ceasul dispozitivului
///                       care a făcut modificarea). Folosit pentru
///                       "last write wins".
/// * [serverUpdatedAt] – ștampila pusă de serverul de pe PC când a salvat
///                       rândul. Telefonul trage modificările cu
///                       `since=<ultima ștampilă>`.
/// * [dirty]           – doar pe telefon: rândul trebuie trimis la PC.
/// * [deleted]         – ștergere logică (ca să se propage și pe celălalt
///                       dispozitiv).
mixin SyncColumns on Table {
  IntColumn get updatedAt => integer()();
  IntColumn get serverUpdatedAt => integer().withDefault(const Constant(0))();
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
}

/// Categorii (arbore pe 2 niveluri: categorie → subcategorie).
@DataClassName('Category')
class Categories extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();

  /// expense | income | transfer. Doar `expense` intră în statistica
  /// cheltuielilor.
  TextColumn get kind => text().withDefault(const Constant('expense'))();
  IntColumn get color => integer().withDefault(const Constant(0xFF9E9E9E))();
  TextColumn get icon => text().withDefault(const Constant('category'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tranzacții. [amount] este semnat, în valuta contului (negativ = ieșire).
@DataClassName('Txn')
class Transactions extends Table with SyncColumns {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  RealColumn get amount => real()();
  TextColumn get currency => text().withDefault(const Constant('MDL'))();
  RealColumn get originalAmount => real().nullable()();
  TextColumn get originalCurrency => text().nullable()();
  RealColumn get fee => real().withDefault(const Constant(0))();

  /// Descrierea brută (din extras / notificare).
  TextColumn get description => text()();

  /// Comerciant normalizat, pentru afișare și grupare.
  TextColumn get merchant => text()();
  TextColumn get cardLast4 => text().nullable()();
  TextColumn get categoryId => text().nullable()();

  /// true dacă utilizatorul a ales categoria manual (nu o mai schimbăm
  /// automat).
  BoolColumn get categoryLocked =>
      boolean().withDefault(const Constant(false))();

  /// statement | notification | manual
  TextColumn get source => text()();
  TextColumn get externalHash => text().nullable()();
  RealColumn get balanceAfter => real().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Reguli de categorizare: dacă descrierea conține [pattern] → [categoryId].
@DataClassName('CategoryRule')
class CategoryRules extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get pattern => text()();
  BoolColumn get isRegex => boolean().withDefault(const Constant(false))();
  TextColumn get categoryId => text()();
  IntColumn get priority => integer().withDefault(const Constant(50))();

  /// true = creată de utilizator (are prioritate peste regulile implicite).
  BoolColumn get fromUser => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Bugete lunare pe categorii (opționale) – folosite de sfaturi.
@DataClassName('Budget')
class Budgets extends Table with SyncColumns {
  TextColumn get categoryId => text()();
  RealColumn get monthlyLimit => real()();

  @override
  Set<Column> get primaryKey => {categoryId};
}

/// Jurnal local cu notificările bancare primite (doar pe telefon).
/// Păstrat pentru diagnostic și pentru a putea re-parsa dacă se schimbă
/// formatul notificărilor.
@DataClassName('RawNotification')
class RawNotifications extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get packageName => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  IntColumn get postedAt => integer()();
  TextColumn get transactionId => text().nullable()();
  TextColumn get status => text()(); // parsed | ignored | duplicate
}

/// Setări simple cheie → valoare (locale fiecărui dispozitiv).
@DataClassName('KeyValue')
class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// ---------------------------------------------------------------------------
// Alimentație (sincronizat)
// ---------------------------------------------------------------------------

/// Alimente adăugate de utilizator (cele incluse în aplicație stau în
/// assets/foods_ro.json). Valorile sunt la 100 g.
@DataClassName('Food')
class Foods extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get kcal => real()();
  RealColumn get protein => real().withDefault(const Constant(0))();
  RealColumn get fat => real().withDefault(const Constant(0))();
  RealColumn get carbs => real().withDefault(const Constant(0))();

  /// Porția obișnuită, ex. „buc.” = 55 g.
  TextColumn get unitName => text().nullable()();
  RealColumn get unitGrams => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Ce s-a mâncat: o linie pe aliment. Numele și valorile sunt copiate în
/// momentul adăugării, ca istoricul să nu se schimbe dacă alimentul e editat.
@DataClassName('FoodEntry')
class FoodEntries extends Table with SyncColumns {
  TextColumn get id => text()();

  /// Ziua (miezul nopții, ora locală).
  DateTimeColumn get date => dateTime()();

  /// breakfast | lunch | dinner | snack
  TextColumn get meal => text()();
  TextColumn get foodId => text()();
  TextColumn get name => text()();
  RealColumn get grams => real()();
  RealColumn get kcal => real()();
  RealColumn get protein => real().withDefault(const Constant(0))();
  RealColumn get fat => real().withDefault(const Constant(0))();
  RealColumn get carbs => real().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Greutatea, o valoare pe zi (id = „w-AAAA-LL-ZZ”).
@DataClassName('BodyWeight')
class BodyWeights extends Table with SyncColumns {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  RealColumn get kg => real()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Profilul pentru ținta de calorii (un singur rând, id = „me”).
@DataClassName('NutritionProfile')
class NutritionProfiles extends Table with SyncColumns {
  TextColumn get id => text()();

  /// male | female
  TextColumn get sex => text()();
  IntColumn get birthYear => integer()();
  RealColumn get heightCm => real()();

  /// Factor de activitate: 1.2 (sedentar) … 1.725 (foarte activ).
  RealColumn get activity => real().withDefault(const Constant(1.2))();
  RealColumn get targetKg => real().nullable()();

  /// Ritm dorit de slăbire, kg pe săptămână (0 = menținere).
  RealColumn get paceKg => real().withDefault(const Constant(0.5))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cardurile și conturile utilizatorului (id = `card:1234` / `acct:2250…`).
/// Banii mutați între ele sunt transferuri proprii, nu venituri.
@DataClassName('OwnAccount')
class OwnAccounts extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get label => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
