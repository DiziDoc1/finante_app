import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../features/categories/categorizer.dart';
import '../../features/categories/defaults.dart';
import '../../features/import/own_transfers.dart';
import '../text_utils.dart';
import 'tables.dart';

part 'database.g.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

@DriftDatabase(tables: [
  Categories,
  Transactions,
  CategoryRules,
  Budgets,
  RawNotifications,
  KeyValues,
  Foods,
  FoodEntries,
  BodyWeights,
  NutritionProfiles,
  OwnAccounts,
])
class AppDatabase extends _$AppDatabase {
  /// true pe PC (sursa de adevăr), false pe telefon.
  final bool isServer;

  /// Ceasul dispozitivului (înlocuit în teste ca să simuleze un ceas greșit).
  final DateTime Function() clock;

  AppDatabase(super.e, {required this.isServer, this.clock = DateTime.now});

  /// Ceas PC − ceas telefon, în ms, măsurat la fiecare sincronizare (vezi
  /// [setClockOffset]). Pe PC e 0: ora PC-ului e referința pentru toate
  /// modificările, ca să poată fi comparate între ele.
  int clockOffsetMs = 0;

  Future<void> loadClockOffset() async {
    clockOffsetMs = isServer ? 0 : int.tryParse(await getValue('clock_offset_ms') ?? '') ?? 0;
  }

  Future<void> setClockOffset(int ms) async {
    if (isServer) return;
    clockOffsetMs = ms;
    await setValue('clock_offset_ms', '$ms');
  }

  /// Momentul unei modificări locale, în ceasul PC-ului, și mereu după
  /// versiunea pe care o înlocuiește ([previous] = `updatedAt` al rândului
  /// existent). O modificare făcută peste o versiune o bate întotdeauna, oricât
  /// de greșit ar fi ceasul unui dispozitiv; doar două modificări făcute
  /// independent pe PC și pe telefon se compară după oră.
  @visibleForTesting
  int editStamp(int? previous) {
    final now = clock().millisecondsSinceEpoch + clockOffsetMs;
    return previous == null || now > previous ? now : previous + 1;
  }

  /// Deschide baza de date în folderul de date al aplicației
  /// (Windows: %APPDATA%\Finante\Finante\finante.sqlite, după CompanyName/ProductName din Runner.rc).
  factory AppDatabase.open({required bool isServer}) => AppDatabase(
        driftDatabase(
          name: 'finante',
          native: const DriftNativeOptions(
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
        isServer: isServer,
      );

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedDefaults();
        },
        onUpgrade: (m, from, to) async {
          // v2: venituri pe subcategorii (Salariu, Transferuri primite) și
          // „Trimise altor persoane”; regulile P2P își schimbă categoria.
          if (from < 2) await upgradeDefaultsToV2();
          // v3: textul notificărilor nerecunoscute nu se mai păstrează.
          if (from < 3) await redactIgnoredNotifications();
          // v4: depunerile de numerar la bancomat sunt transferuri.
          if (from < 4) {
            await fixAtmDeposits();
            await dropGooglePlayServicesFromNotifications();
          }
          // v5: modulul Alimentație.
          if (from < 5) {
            await m.createTable(foods);
            await m.createTable(foodEntries);
            await m.createTable(bodyWeights);
            await m.createTable(nutritionProfiles);
          }
          // v6: cardurile proprii; transferurile între ele nu mai sunt venituri,
          // iar dublurile rămase din importuri se curăță o dată.
          if (from < 6) {
            await m.createTable(ownAccounts);
            await seedOwnAccountsFromStatements();
          }
          // v7: plățile cu alte carduri (de ex. Revolut prin Google Wallet)
          // nu se socotesc; analiza curăță și ce a rămas din versiunile vechi.
          if (from < 7) await reconcile();
        },
      );

  /// Google Play Services nu mai e urmărit: trimite și alerte de cont și
  /// coduri, nu plăți. Îl scoate și din lista salvată de utilizator.
  Future<void> dropGooglePlayServicesFromNotifications() async {
    final raw = await getValue('notif_packages');
    if (raw == null) return;
    final list = [for (final p in jsonDecode(raw) as List) p as String];
    if (list.remove('com.google.android.gms')) {
      await setValue('notif_packages', jsonEncode(list));
    }
  }

  /// Depunerile de numerar la bancomat (rânduri „ATM …” cu sumă pozitivă)
  /// fuseseră numite „Retragere numerar ATM” și puse la Numerar (cheltuieli).
  Future<void> fixAtmDeposits() async {
    final rows = await (select(transactions)
          ..where((t) =>
              t.merchant.equals('Retragere numerar ATM') &
              t.amount.isBiggerThanValue(0)))
        .get();
    for (final t in rows) {
      await saveTransaction(t.toCompanion(false).copyWith(
            merchant: const Value('Depunere numerar ATM'),
          ));
    }
    await recategorizeAll();
  }

  /// Șterge textul notificărilor nerecunoscute deja salvate (inclusiv cele din
  /// modul diagnostic), păstrând doar amprenta pentru dubluri.
  Future<void> redactIgnoredNotifications() async {
    final rows = await (select(rawNotifications)
          ..where((n) => n.status.equals('ignored')))
        .get();
    for (final r in rows) {
      if (isRedactedNotificationBody(r.body)) continue;
      await (update(rawNotifications)..where((n) => n.id.equals(r.id))).write(
          RawNotificationsCompanion(
              title: const Value(''), body: Value(redactedNotificationBody(r.body))));
    }
  }

  /// Adaugă categoriile/regulile implicite noi, scoate regulile implicite
  /// înlocuite (nu pe cele ale utilizatorului) și recategorisește
  /// tranzacțiile necategorisite manual.
  Future<void> upgradeDefaultsToV2() async {
    final old = await (select(categoryRules)
          ..where((r) => r.fromUser.equals(false) & r.deleted.equals(false)))
        .get();
    for (final r in old) {
      final replaced = replacedDefaultRules
          .any((x) => x.$1 == r.pattern && x.$2 == r.categoryId);
      if (replaced) {
        await saveRule(r.toCompanion(false).copyWith(deleted: const Value(true)));
      }
    }
    await seedDefaults();
    // Regulile implicite care și-au schimbat doar prioritatea (ex. COMISION,
    // ca să bată „MAIB P2P” pe rândurile de comision).
    final byId = {for (final d in defaultRules) d.id: d};
    final current = await (select(categoryRules)
          ..where((r) => r.fromUser.equals(false) & r.deleted.equals(false)))
        .get();
    for (final r in current) {
      final d = byId[r.id];
      if (d != null && d.priority != r.priority) {
        await saveRule(r.toCompanion(false).copyWith(priority: Value(d.priority)));
      }
    }
    await recategorizeAll();
  }

  Future<void> seedDefaults() async {
    await batch((b) {
      b.insertAll(
        categories,
        [
          for (final c in defaultCategories)
            CategoriesCompanion.insert(
              id: c.id,
              name: c.name,
              parentId: Value(c.parentId),
              kind: Value(c.kind),
              color: Value(c.color),
              icon: Value(c.icon),
              sortOrder: Value(c.sortOrder),
              updatedAt: 0,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
      b.insertAll(
        categoryRules,
        [
          for (final r in defaultRules)
            CategoryRulesCompanion.insert(
              id: r.id,
              pattern: r.pattern,
              isRegex: Value(r.isRegex),
              categoryId: r.categoryId,
              priority: Value(r.priority),
              updatedAt: 0,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Ștampile de sincronizare
  // ---------------------------------------------------------------------------

  int _lastStamp = 0;

  /// Ștampilă strict crescătoare (ms), folosită pe PC.
  int nextStamp() {
    final now = clock().millisecondsSinceEpoch;
    _lastStamp = now > _lastStamp ? now : _lastStamp + 1;
    return _lastStamp;
  }

  Future<void> initStamp() async {
    final q = await customSelect(
      'SELECT MAX(m) AS m FROM ('
      'SELECT MAX(server_updated_at) AS m FROM transactions UNION ALL '
      'SELECT MAX(server_updated_at) FROM categories UNION ALL '
      'SELECT MAX(server_updated_at) FROM category_rules UNION ALL '
      'SELECT MAX(server_updated_at) FROM budgets)',
    ).getSingleOrNull();
    _lastStamp = q?.data['m'] as int? ?? 0;
  }

  /// Valori pentru coloanele de sincronizare la o modificare locală.
  ({int updatedAt, Value<int> serverUpdatedAt, bool dirty}) _touch(int? previous) => (
        updatedAt: editStamp(previous),
        serverUpdatedAt: isServer ? Value(nextStamp()) : const Value.absent(),
        dirty: !isServer,
      );

  // ---------------------------------------------------------------------------
  // Categorii
  // ---------------------------------------------------------------------------

  Stream<List<Category>> watchCategories() => (select(categories)
        ..where((c) => c.deleted.equals(false))
        ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
      .watch();

  Future<List<Category>> allCategories() => (select(categories)
        ..where((c) => c.deleted.equals(false))
        ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
      .get();

  Future<void> saveCategory(CategoriesCompanion c) async {
    final prev = c.id.present
        ? await (select(categories)..where((x) => x.id.equals(c.id.value))).getSingleOrNull()
        : null;
    final t = _touch(prev?.updatedAt);
    await into(categories).insertOnConflictUpdate(c.copyWith(
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  /// Șterge o categorie: tranzacțiile și regulile ei trec la categoria
  /// părinte (sau la „Altele”).
  Future<void> deleteCategory(Category c) => transaction(() async {
        final fallback = c.parentId ?? Cat.other;
        final children = await (select(categories)
              ..where((x) => x.parentId.equals(c.id)))
            .get();
        for (final ch in children) {
          await deleteCategory(ch);
        }
        final txns = await (select(transactions)
              ..where((t) => t.categoryId.equals(c.id)))
            .get();
        for (final t in txns) {
          await saveTransaction(
              t.toCompanion(false).copyWith(categoryId: Value(fallback)));
        }
        final rules = await (select(categoryRules)
              ..where((r) => r.categoryId.equals(c.id)))
            .get();
        for (final r in rules) {
          await saveRule(r.toCompanion(false).copyWith(deleted: const Value(true)));
        }
        await saveCategory(
            c.toCompanion(false).copyWith(deleted: const Value(true)));
      });

  // ---------------------------------------------------------------------------
  // Reguli
  // ---------------------------------------------------------------------------

  Stream<List<CategoryRule>> watchRules() => (select(categoryRules)
        ..where((r) => r.deleted.equals(false))
        ..orderBy([
          (r) => OrderingTerm(expression: r.fromUser, mode: OrderingMode.desc),
          (r) => OrderingTerm(expression: r.priority, mode: OrderingMode.desc),
          (r) => OrderingTerm(expression: r.pattern),
        ]))
      .watch();

  Future<List<CategoryRule>> allRules() =>
      (select(categoryRules)..where((r) => r.deleted.equals(false))).get();

  Future<void> saveRule(CategoryRulesCompanion r) async {
    final prev = r.id.present
        ? await (select(categoryRules)..where((x) => x.id.equals(r.id.value))).getSingleOrNull()
        : null;
    final t = _touch(prev?.updatedAt);
    await into(categoryRules).insertOnConflictUpdate(r.copyWith(
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  Future<Categorizer> categorizer() async {
    final rules = await allRules();
    return Categorizer([
      for (final r in rules)
        MatchRule(
          pattern: r.pattern,
          isRegex: r.isRegex,
          categoryId: r.categoryId,
          priority: r.priority,
          fromUser: r.fromUser,
        ),
    ]);
  }

  /// Creează o regulă de utilizator „pattern → categorie” (sau o
  /// actualizează dacă există deja una pentru același text).
  Future<void> rememberMerchant(String pattern, String categoryId) async {
    final existing = await (select(categoryRules)
          ..where((r) =>
              r.pattern.equals(pattern) &
              r.fromUser.equals(true) &
              r.deleted.equals(false)))
        .getSingleOrNull();
    await saveRule(CategoryRulesCompanion(
      id: Value(existing?.id ?? newId()),
      pattern: Value(pattern),
      isRegex: const Value(false),
      categoryId: Value(categoryId),
      priority: const Value(60),
      fromUser: const Value(true),
      deleted: const Value(false),
    ));
  }

  /// Re-aplică regulile pe toate tranzacțiile necategorisite manual.
  /// Întoarce numărul de tranzacții schimbate.
  Future<int> recategorizeAll() async {
    final cat = await categorizer();
    final list = await (select(transactions)
          ..where((t) =>
              t.deleted.equals(false) & t.categoryLocked.equals(false)))
        .get();
    var changed = 0;
    await transaction(() async {
      for (final t in list) {
        final c = cat.categorize(
            description: t.description, merchant: t.merchant, amount: t.amount);
        if (c != t.categoryId) {
          changed++;
          await saveTransaction(
              t.toCompanion(false).copyWith(categoryId: Value(c)));
        }
      }
      // Regulile pun „P2P de intrare” la venituri: transferurile între
      // cardurile proprii se recunosc din nou după ele.
      await reconcileOwnTransfers();
    });
    return changed;
  }

  // ---------------------------------------------------------------------------
  // Cardurile și conturile proprii, transferuri între ele, dubluri
  // ---------------------------------------------------------------------------

  Stream<List<OwnAccount>> watchOwnAccounts() => (select(ownAccounts)
        ..where((a) => a.deleted.equals(false))
        ..orderBy([(a) => OrderingTerm(expression: a.id)]))
      .watch();

  Future<Set<Endpoint>> ownEndpoints() async => {
        for (final a in await (select(ownAccounts)..where((a) => a.deleted.equals(false))).get())
          a.id
      };

  /// Marchează (sau nu) [id] (`card:1234` / `acct:…`) ca fiind al utilizatorului.
  Future<void> setOwnAccount(Endpoint id, {required bool own}) async {
    final prev = await (select(ownAccounts)..where((a) => a.id.equals(id))).getSingleOrNull();
    final t = _touch(prev?.updatedAt);
    await into(ownAccounts).insertOnConflictUpdate(OwnAccountsCompanion(
      id: Value(id),
      label: Value(prev?.label),
      deleted: Value(!own),
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  /// Adaugă capetele aflate dintr-un extras. Unul scos de utilizator din
  /// listă nu revine. Întoarce câte s-au adăugat.
  Future<int> learnOwnAccounts(Iterable<Endpoint> ids) async {
    var added = 0;
    for (final id in ids.toSet()) {
      final prev = await (select(ownAccounts)..where((a) => a.id.equals(id))).getSingleOrNull();
      if (prev != null) continue;
      await setOwnAccount(id, own: true);
      added++;
    }
    return added;
  }

  /// La actualizarea la v6: cardurile din extrasele deja importate.
  Future<void> seedOwnAccountsFromStatements() async {
    final rows = await (select(transactions)
          ..where((t) => t.deleted.equals(false) & t.source.equals('statement')))
        .get();
    final ids = <Endpoint>{};
    for (final r in rows) {
      final f = matchForm(r.description);
      // Plățile din secțiunea „Cardul” nu pomenesc alt card sau cont.
      final section = RegExp(r'\b(CARD|CARDUL|CONT|CONTUL)\b').hasMatch(f) ? 'account' : 'card';
      ids.addAll(ownEndsFromStatementRow(
          description: r.description, section: section, cardLast4: r.cardLast4));
    }
    await learnOwnAccounts(ids);
  }

  /// Pune la „Transfer între conturile tale” mutările de bani între cardurile
  /// și conturile proprii (vezi [findOwnTransfers]). Întoarce câte rânduri
  /// s-au schimbat.
  Future<int> reconcileOwnTransfers({DateTime? from, DateTime? to}) async {
    final own = await ownEndpoints();
    if (own.isEmpty) return 0;
    final q = select(transactions)..where((t) => t.deleted.equals(false));
    if (from != null) {
      q.where((t) => t.date.isBiggerOrEqualValue(from.subtract(const Duration(days: 3))));
    }
    if (to != null) {
      q.where((t) => t.date.isSmallerThanValue(to.add(const Duration(days: 3))));
    }
    final rows = await q.get();
    final ids = findOwnTransfers([
      for (final r in rows)
        OwnTransferRow(
          id: r.id,
          date: r.date,
          amount: r.amount,
          description: r.description,
          cardLast4: r.cardLast4,
          categoryId: r.categoryId,
          locked: r.categoryLocked,
        )
    ], own);
    var changed = 0;
    for (final r in rows) {
      if (!ids.contains(r.id)) continue;
      await saveTransaction(r.toCompanion(false).copyWith(categoryId: const Value(Cat.transfer)));
      changed++;
    }
    return changed;
  }

  /// Același rând de extras importat de două ori (de ex. pe telefon și pe
  /// PC înainte de sincronizare): rămâne unul singur, același pe ambele
  /// dispozitive (cel cu id-ul cel mai mic).
  Future<int> collapseDuplicateImports() async {
    final rows = await (select(transactions)
          ..where((t) => t.deleted.equals(false) & t.externalHash.isNotNull()))
        .get();
    final byHash = <String, List<Txn>>{};
    for (final r in rows) {
      byHash.putIfAbsent(r.externalHash!, () => []).add(r);
    }
    var removed = 0;
    for (final g in byHash.values) {
      if (g.length < 2) continue;
      g.sort((a, b) => a.id.compareTo(b.id));
      final keep = g.first;
      final locked = g.where((x) => x.categoryLocked).firstOrNull;
      if (!keep.categoryLocked && locked != null) {
        await saveTransaction(keep.toCompanion(false).copyWith(
            categoryId: Value(locked.categoryId), categoryLocked: const Value(true)));
      }
      for (final d in g.skip(1)) {
        await deleteTransaction(d);
        removed++;
      }
    }
    return removed;
  }

  /// Notificările rămase lângă rândul lor din extras (de ex. extrasul a
  /// fost importat pe PC înainte ca telefonul să-și trimită notificările):
  /// rămâne rândul din extras, cu categoria aleasă manual și nota.
  Future<int> mergeLeftoverNotifications({DateTime? from, DateTime? to}) async {
    final own = await ownEndpoints();
    final q = select(transactions)
      ..where((t) => t.deleted.equals(false) & t.source.equals('notification'));
    if (from != null) q.where((t) => t.date.isBiggerOrEqualValue(from.subtract(const Duration(days: 3))));
    if (to != null) q.where((t) => t.date.isSmallerThanValue(to.add(const Duration(days: 3))));
    var merged = 0;
    for (final n in await q.get()) {
      final s = await findStatementMatch(n.date, n.amount,
          originalAmount: n.originalAmount,
          originalCurrency: n.originalCurrency,
          cardLast4: n.cardLast4,
          own: own);
      if (s == null) continue;
      if ((n.categoryLocked && !s.categoryLocked) || (n.note != null && s.note == null)) {
        await saveTransaction(s.toCompanion(false).copyWith(
          categoryId: n.categoryLocked && !s.categoryLocked ? Value(n.categoryId) : null,
          categoryLocked: n.categoryLocked && !s.categoryLocked ? const Value(true) : null,
          note: s.note == null ? Value(n.note) : null,
        ));
      }
      await deleteTransaction(n);
      merged++;
    }
    return merged;
  }

  /// „Analizează și corectează”: dubluri de import, notificări deja acoperite
  /// de extras, transferuri între conturile proprii. Fără interval = tot.
  Future<ReconcileResult> reconcile({DateTime? from, DateTime? to}) =>
      transaction(() async {
        final foreign = await removeForeignCardNotifications();
        final dups = await collapseDuplicateImports();
        final merged = await mergeLeftoverNotifications(from: from, to: to);
        final own = await reconcileOwnTransfers(from: from, to: to);
        return ReconcileResult(
            duplicates: dups + merged, ownTransfers: own, foreignRemoved: foreign);
      });

  // Alte carduri (de ex. Revolut plătit prin Google Wallet): nu se socotesc.

  static const _foreignKey = 'foreign_cards';

  /// Cardurile străine văzute în notificări, fiecare cu rândurile scoase din
  /// cauza lui (ca să poată fi readuse dacă utilizatorul spune că e al lui).
  Stream<Map<String, List<String>>> watchForeignCards() =>
      watchValue(_foreignKey).map(_decodeForeign);

  Future<Map<String, List<String>>> foreignCards() async =>
      _decodeForeign(await getValue(_foreignKey));

  static Map<String, List<String>> _decodeForeign(String? raw) => raw == null
      ? {}
      : {
          for (final e in (jsonDecode(raw) as Map).entries)
            e.key as String: [for (final x in e.value as List) x as String]
        };

  /// Notează cardul [last4] ca străin (și rândul [removedId] scos din cauza lui).
  Future<void> noteForeignCard(String last4, [String? removedId]) async {
    final m = await foreignCards();
    final ids = m.putIfAbsent(last4, () => []);
    if (removedId != null && !ids.contains(removedId)) ids.add(removedId);
    await setValue(_foreignKey, jsonEncode(m));
  }

  /// O plată cu un card care nu e în lista cardurilor proprii (când lista
  /// are cel puțin un card) nu se socotește.
  static bool isForeignCard(String? last4, Set<Endpoint> own) =>
      last4 != null &&
      own.any((e) => e.startsWith('card:')) &&
      !own.contains(cardEnd(last4));

  /// Scoate plățile din notificări făcute cu alte carduri. Transferurile maib
  /// și categoriile alese manual rămân.
  Future<int> removeForeignCardNotifications() async {
    final own = await ownEndpoints();
    if (!own.any((e) => e.startsWith('card:'))) return 0;
    final rows = await (select(transactions)
          ..where((t) =>
              t.deleted.equals(false) &
              t.source.equals('notification') &
              t.categoryLocked.equals(false) &
              t.cardLast4.isNotNull()))
        .get();
    var removed = 0;
    for (final r in rows) {
      if (!isForeignCard(r.cardLast4, own)) continue;
      final f = matchForm(r.description);
      if (f.startsWith('P2P ') || f.startsWith('A2A ')) continue;
      await deleteTransaction(r);
      await noteForeignCard(r.cardLast4!, r.id);
      removed++;
    }
    return removed;
  }

  /// Utilizatorul spune că [last4] e cardul lui: intră în listă, iar plățile
  /// scoase din cauza lui revin.
  Future<void> acceptForeignCard(String last4) async {
    final m = await foreignCards();
    final ids = m.remove(last4) ?? const <String>[];
    await setOwnAccount(cardEnd(last4), own: true);
    for (final id in ids) {
      final r = await (select(transactions)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (r != null && r.deleted) {
        await saveTransaction(r.toCompanion(false).copyWith(deleted: const Value(false)));
      }
    }
    await setValue(_foreignKey, m.isEmpty ? null : jsonEncode(m));
    await reconcileOwnTransfers();
  }

  // ---------------------------------------------------------------------------
  // Tranzacții
  // ---------------------------------------------------------------------------

  Stream<List<Txn>> watchTransactions({DateTime? from, DateTime? to}) {
    final q = select(transactions)..where((t) => t.deleted.equals(false));
    if (from != null) q.where((t) => t.date.isBiggerOrEqualValue(from));
    if (to != null) q.where((t) => t.date.isSmallerThanValue(to));
    q.orderBy([
      (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
      (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
    ]);
    return q.watch();
  }

  Future<List<Txn>> transactionsBetween(DateTime from, DateTime to) =>
      (select(transactions)
            ..where((t) =>
                t.deleted.equals(false) &
                t.date.isBiggerOrEqualValue(from) &
                t.date.isSmallerThanValue(to)))
          .get();

  Future<DateTime?> firstTransactionDate() async {
    final row = await (selectOnly(transactions)
          ..addColumns([transactions.date.min()])
          ..where(transactions.deleted.equals(false)))
        .getSingleOrNull();
    return row?.read(transactions.date.min());
  }

  Future<DateTime?> latestTransactionDate() async {
    final row = await (selectOnly(transactions)
          ..addColumns([transactions.date.max()])
          ..where(transactions.deleted.equals(false)))
        .getSingleOrNull();
    return row?.read(transactions.date.max());
  }

  Future<void> saveTransaction(TransactionsCompanion c) async {
    final prev = c.id.present
        ? await (select(transactions)..where((x) => x.id.equals(c.id.value))).getSingleOrNull()
        : null;
    final t = _touch(prev?.updatedAt);
    await into(transactions).insertOnConflictUpdate(c.copyWith(
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  Future<void> deleteTransaction(Txn t) => saveTransaction(
      t.toCompanion(false).copyWith(deleted: const Value(true)));

  /// Tranzacția (inclusiv una ștearsă) cu acest hash de import, dacă există.
  Future<Txn?> txnByHash(String hash) => (select(transactions)
        ..where((t) => t.externalHash.equals(hash))
        ..limit(1))
      .getSingleOrNull();

  /// Caută o tranzacție venită din notificare care corespunde unei linii din
  /// extras (sau unei alte notificări): vezi [_findSameOperation]; data
  /// notificării la −3/+4 zile de [date].
  Future<Txn?> findNotificationMatch(DateTime date, double amount, double? originalAmount,
          {String? originalCurrency, String? cardLast4, Set<Endpoint> own = const {}}) =>
      _findSameOperation('notification', date.subtract(const Duration(days: 3)),
          date.add(const Duration(days: 4)), date, amount,
          originalAmount: originalAmount,
          originalCurrency: originalCurrency,
          cardLast4: cardLast4,
          own: own);

  /// Rândul din extras al unei operațiuni văzute întâi ca notificare la
  /// momentul [date]: rândul din extras e datat cu ziua operațiunii, deci
  /// doar aceeași zi (o plată identică de ieri e altă plată). Comisioanele
  /// nu contează.
  Future<Txn?> findStatementMatch(DateTime date, double amount,
          {double? originalAmount,
          String? originalCurrency,
          String? cardLast4,
          Set<Endpoint> own = const {}}) =>
      _findSameOperation('statement', DateTime(date.year, date.month, date.day),
          DateTime(date.year, date.month, date.day + 1), date, amount,
          originalAmount: originalAmount,
          originalCurrency: originalCurrency,
          cardLast4: cardLast4,
          own: own);

  /// Aceeași operațiune: același semn, aceeași sumă (sau aceeași sumă în
  /// aceeași valută) și același card, când ambele rânduri au câte un card
  /// propriu. Dintre potriviri, cea mai apropiată în timp de [date].
  Future<Txn?> _findSameOperation(String source, DateTime from, DateTime to,
      DateTime date, double amount,
      {double? originalAmount,
      String? originalCurrency,
      String? cardLast4,
      required Set<Endpoint> own}) async {
    final candidates = await (select(transactions)
          ..where((t) =>
              t.deleted.equals(false) &
              t.source.equals(source) &
              t.date.isBiggerOrEqualValue(from) &
              t.date.isSmallerThanValue(to)))
        .get();
    bool sameAmount(Txn c) {
      if (c.amount.sign != amount.sign) return false;
      if ((c.amount - amount).abs() < 0.011) return true;
      if (originalAmount == null || c.originalAmount == null) return false;
      if ((c.originalAmount! - originalAmount).abs() >= 0.011) return false;
      return originalCurrency == null ||
          c.originalCurrency == null ||
          originalCurrency == c.originalCurrency;
    }

    bool sameCard(Txn c) =>
        c.cardLast4 == null ||
        cardLast4 == null ||
        c.cardLast4 == cardLast4 ||
        // Google Wallet arată cifrele cardului virtual, nu ale celui real.
        !own.contains(cardEnd(c.cardLast4!)) ||
        !own.contains(cardEnd(cardLast4));

    Txn? best;
    var bestDiff = 1 << 30;
    for (final c in candidates) {
      if (!sameAmount(c) || !sameCard(c)) continue;
      if (source == 'statement' && matchForm(c.description).startsWith('COMISION')) continue;
      final diff = c.date.difference(date).inMinutes.abs();
      if (diff < bestDiff) {
        best = c;
        bestDiff = diff;
      }
    }
    return best;
  }

  // ---------------------------------------------------------------------------
  // Bugete
  // ---------------------------------------------------------------------------

  Stream<List<Budget>> watchBudgets() =>
      (select(budgets)..where((b) => b.deleted.equals(false))).watch();

  Future<List<Budget>> allBudgets() =>
      (select(budgets)..where((b) => b.deleted.equals(false))).get();

  Future<void> saveBudget(String categoryId, double? limit) async {
    final prev = await (select(budgets)..where((x) => x.categoryId.equals(categoryId)))
        .getSingleOrNull();
    final t = _touch(prev?.updatedAt);
    await into(budgets).insertOnConflictUpdate(BudgetsCompanion(
      categoryId: Value(categoryId),
      monthlyLimit: Value(limit ?? 0),
      deleted: Value(limit == null || limit <= 0),
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  // ---------------------------------------------------------------------------
  // Notificări brute (jurnal)
  // ---------------------------------------------------------------------------

  Future<int> logNotification(RawNotificationsCompanion n) =>
      into(rawNotifications).insert(n);

  /// Jurnalul de notificări nu crește la nesfârșit: cele nerecunoscute
  /// (inclusiv cele de la alte aplicații, salvate în modul diagnostic) se
  /// șterg după [ignoredFor], toate celelalte după [keepFor].
  Future<int> pruneRawNotifications({
    Duration ignoredFor = const Duration(days: 7),
    Duration keepFor = const Duration(days: 90),
    DateTime? now,
  }) {
    final t = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return (delete(rawNotifications)
          ..where((n) =>
              (n.status.equals('ignored') &
                  n.postedAt.isSmallerThanValue(t - ignoredFor.inMilliseconds)) |
              n.postedAt.isSmallerThanValue(t - keepFor.inMilliseconds)))
        .go();
  }

  Future<bool> notificationSeen(String pkg, int postedAt, String body) async {
    final r = await (select(rawNotifications)
          ..where((n) =>
              n.packageName.equals(pkg) &
              n.postedAt.equals(postedAt) &
              n.body.isIn([body, redactedNotificationBody(body)]))
          ..limit(1))
        .getSingleOrNull();
    return r != null;
  }

  Stream<List<RawNotification>> watchRecentNotifications() =>
      (select(rawNotifications)
            ..orderBy([
              (n) => OrderingTerm(expression: n.postedAt, mode: OrderingMode.desc)
            ])
            ..limit(50))
          .watch();

  // ---------------------------------------------------------------------------
  // Setări cheie/valoare
  // ---------------------------------------------------------------------------

  Future<String?> getValue(String key) async =>
      (await (select(keyValues)..where((k) => k.key.equals(key)))
              .getSingleOrNull())
          ?.value;

  Stream<String?> watchValue(String key) =>
      (select(keyValues)..where((k) => k.key.equals(key)))
          .watchSingleOrNull()
          .map((r) => r?.value);

  Future<void> setValue(String key, String? value) async {
    if (value == null) {
      await (delete(keyValues)..where((k) => k.key.equals(key))).go();
    } else {
      await into(keyValues)
          .insertOnConflictUpdate(KeyValuesCompanion.insert(key: key, value: value));
    }
  }

  // ---------------------------------------------------------------------------
  // Alimentație
  // ---------------------------------------------------------------------------

  Stream<List<Food>> watchFoods() => (select(foods)
        ..where((f) => f.deleted.equals(false))
        ..orderBy([(f) => OrderingTerm(expression: f.name)]))
      .watch();

  Future<List<Food>> allFoods() =>
      (select(foods)..where((f) => f.deleted.equals(false))).get();

  Future<void> saveFood(FoodsCompanion c) async {
    final prev = c.id.present
        ? await (select(foods)..where((x) => x.id.equals(c.id.value))).getSingleOrNull()
        : null;
    final t = _touch(prev?.updatedAt);
    await into(foods).insertOnConflictUpdate(c.copyWith(
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  /// Liniile din jurnal pentru zilele [from, to).
  Stream<List<FoodEntry>> watchFoodEntries(DateTime from, DateTime to) =>
      (select(foodEntries)
            ..where((e) =>
                e.deleted.equals(false) &
                e.date.isBiggerOrEqualValue(from) &
                e.date.isSmallerThanValue(to)))
          .watch();

  Future<List<FoodEntry>> foodEntriesBetween(DateTime from, DateTime to) =>
      (select(foodEntries)
            ..where((e) =>
                e.deleted.equals(false) &
                e.date.isBiggerOrEqualValue(from) &
                e.date.isSmallerThanValue(to)))
          .get();

  Future<void> saveFoodEntry(FoodEntriesCompanion c) async {
    final prev = c.id.present
        ? await (select(foodEntries)..where((x) => x.id.equals(c.id.value)))
            .getSingleOrNull()
        : null;
    final t = _touch(prev?.updatedAt);
    await into(foodEntries).insertOnConflictUpdate(c.copyWith(
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  Future<void> deleteFoodEntry(FoodEntry e) =>
      saveFoodEntry(e.toCompanion(false).copyWith(deleted: const Value(true)));

  Stream<List<BodyWeight>> watchWeights() => (select(bodyWeights)
        ..where((w) => w.deleted.equals(false))
        ..orderBy([(w) => OrderingTerm(expression: w.date)]))
      .watch();

  Future<List<BodyWeight>> allWeights() => (select(bodyWeights)
        ..where((w) => w.deleted.equals(false))
        ..orderBy([(w) => OrderingTerm(expression: w.date)]))
      .get();

  /// O singură valoare pe zi: a doua din aceeași zi o înlocuiește pe prima.
  Future<void> saveWeight(DateTime day, double kg) async {
    final d = DateTime(day.year, day.month, day.day);
    final id = 'w-${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final prev =
        await (select(bodyWeights)..where((x) => x.id.equals(id))).getSingleOrNull();
    final t = _touch(prev?.updatedAt);
    await into(bodyWeights).insertOnConflictUpdate(BodyWeightsCompanion(
      id: Value(id),
      date: Value(d),
      kg: Value(kg),
      deleted: const Value(false),
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  Future<void> deleteWeight(BodyWeight w) async {
    final t = _touch(w.updatedAt);
    await into(bodyWeights).insertOnConflictUpdate(w.toCompanion(false).copyWith(
          deleted: const Value(true),
          updatedAt: Value(t.updatedAt),
          serverUpdatedAt: t.serverUpdatedAt,
          dirty: Value(t.dirty),
        ));
  }

  Stream<NutritionProfile?> watchProfile() => (select(nutritionProfiles)
        ..where((p) => p.id.equals('me') & p.deleted.equals(false)))
      .watchSingleOrNull();

  Future<NutritionProfile?> profile() => (select(nutritionProfiles)
        ..where((p) => p.id.equals('me') & p.deleted.equals(false)))
      .getSingleOrNull();

  Future<void> saveProfile(NutritionProfilesCompanion c) async {
    final prev = await (select(nutritionProfiles)..where((x) => x.id.equals('me')))
        .getSingleOrNull();
    final t = _touch(prev?.updatedAt);
    await into(nutritionProfiles).insertOnConflictUpdate(c.copyWith(
      id: const Value('me'),
      updatedAt: Value(t.updatedAt),
      serverUpdatedAt: t.serverUpdatedAt,
      dirty: Value(t.dirty),
    ));
  }

  // ---------------------------------------------------------------------------
  // Sincronizare
  // ---------------------------------------------------------------------------

  /// Tabelele de alimentație și cardurile proprii (toate au cheia `id`) se
  /// sincronizează generic.
  List<TableInfo<Table, Object?>> get _genericTables =>
      [foods, foodEntries, bodyWeights, nutritionProfiles, ownAccounts];

  GeneratedColumn<T> _col<T extends Object>(TableInfo<Table, Object?> t, String name) =>
      t.columnsByName[name]! as GeneratedColumn<T>;

  Future<List<List<Object?>>> _nutritionRows(
          Expression<bool> Function(TableInfo<Table, Object?> t) where) async =>
      [
        for (final t in _genericTables)
          await (select(t)..where((_) => where(t))).get(),
      ];

  SyncBundle _withNutrition(SyncBundle b, List<List<Object?>> n) => b.copyWith(
        foods: n[0].cast<Food>(),
        foodEntries: n[1].cast<FoodEntry>(),
        weights: n[2].cast<BodyWeight>(),
        profiles: n[3].cast<NutritionProfile>(),
        ownAccounts: n[4].cast<OwnAccount>(),
      );

  /// Rândurile modificate pe telefon și netrimise încă.
  Future<SyncBundle> dirtyRows() async => _withNutrition(
      await _dirtyFinanceRows(),
      await _nutritionRows((t) => _col<bool>(t, 'dirty').equals(true)));

  Future<SyncBundle> _dirtyFinanceRows() async => SyncBundle(
        categories:
            await (select(categories)..where((x) => x.dirty.equals(true))).get(),
        rules: await (select(categoryRules)..where((x) => x.dirty.equals(true)))
            .get(),
        transactions:
            await (select(transactions)..where((x) => x.dirty.equals(true)))
                .get(),
        budgets:
            await (select(budgets)..where((x) => x.dirty.equals(true))).get(),
      );

  Future<void> markClean(SyncBundle b) => transaction(() async {
        final n = b.nutritionLists;
        for (var i = 0; i < n.length; i++) {
          final t = _genericTables[i];
          for (final r in n[i]) {
            final row = r as dynamic;
            await customUpdate(
              'UPDATE ${t.actualTableName} SET dirty = 0 WHERE id = ? AND updated_at = ?',
              variables: [Variable<String>(row.id as String), Variable<int>(row.updatedAt as int)],
              updates: {t},
            );
          }
        }
        for (final r in b.categories) {
          await (update(categories)
                ..where((x) => x.id.equals(r.id) & x.updatedAt.equals(r.updatedAt)))
              .write(const CategoriesCompanion(dirty: Value(false)));
        }
        for (final r in b.rules) {
          await (update(categoryRules)
                ..where((x) => x.id.equals(r.id) & x.updatedAt.equals(r.updatedAt)))
              .write(const CategoryRulesCompanion(dirty: Value(false)));
        }
        for (final r in b.transactions) {
          await (update(transactions)
                ..where((x) => x.id.equals(r.id) & x.updatedAt.equals(r.updatedAt)))
              .write(const TransactionsCompanion(dirty: Value(false)));
        }
        for (final r in b.budgets) {
          await (update(budgets)
                ..where((x) =>
                    x.categoryId.equals(r.categoryId) &
                    x.updatedAt.equals(r.updatedAt)))
              .write(const BudgetsCompanion(dirty: Value(false)));
        }
      });

  /// Pe PC: tot ce s-a schimbat după ștampila [since].
  Future<SyncBundle> changedSince(int since) async => _withNutrition(
      await _financeChangedSince(since),
      await _nutritionRows(
          (t) => _col<int>(t, 'server_updated_at').isBiggerThanValue(since)));

  Future<SyncBundle> _financeChangedSince(int since) async => SyncBundle(
        categories: await (select(categories)
              ..where((x) => x.serverUpdatedAt.isBiggerThanValue(since)))
            .get(),
        rules: await (select(categoryRules)
              ..where((x) => x.serverUpdatedAt.isBiggerThanValue(since)))
            .get(),
        transactions: await (select(transactions)
              ..where((x) => x.serverUpdatedAt.isBiggerThanValue(since)))
            .get(),
        budgets: await (select(budgets)
              ..where((x) => x.serverUpdatedAt.isBiggerThanValue(since)))
            .get(),
      );

  /// Aplică rânduri venite de pe celălalt dispozitiv („last write wins”).
  ///
  /// Pe PC fiecare rând acceptat primește o ștampilă nouă. Pe telefon,
  /// un rând modificat local și netrimis (dirty) nu e suprascris de o
  /// versiune mai veche.
  Future<int> applyRemote(SyncBundle b) => transaction(() async {
        var applied = 0;
        bool wins(int localUpdated, bool localDirty, int remoteUpdated) {
          if (isServer) return remoteUpdated >= localUpdated;
          return !localDirty || remoteUpdated >= localUpdated;
        }

        for (final r in b.categories) {
          final l = await (select(categories)..where((x) => x.id.equals(r.id)))
              .getSingleOrNull();
          if (l != null && !wins(l.updatedAt, l.dirty, r.updatedAt)) continue;
          await into(categories).insertOnConflictUpdate(r.copyWith(
              dirty: false,
              serverUpdatedAt: isServer ? nextStamp() : r.serverUpdatedAt));
          applied++;
        }
        for (final r in b.rules) {
          final l = await (select(categoryRules)..where((x) => x.id.equals(r.id)))
              .getSingleOrNull();
          if (l != null && !wins(l.updatedAt, l.dirty, r.updatedAt)) continue;
          await into(categoryRules).insertOnConflictUpdate(r.copyWith(
              dirty: false,
              serverUpdatedAt: isServer ? nextStamp() : r.serverUpdatedAt));
          applied++;
        }
        for (final r in b.transactions) {
          final l = await (select(transactions)..where((x) => x.id.equals(r.id)))
              .getSingleOrNull();
          if (l != null && !wins(l.updatedAt, l.dirty, r.updatedAt)) continue;
          await into(transactions).insertOnConflictUpdate(r.copyWith(
              dirty: false,
              serverUpdatedAt: isServer ? nextStamp() : r.serverUpdatedAt));
          applied++;
        }
        for (final r in b.budgets) {
          final l = await (select(budgets)
                ..where((x) => x.categoryId.equals(r.categoryId)))
              .getSingleOrNull();
          if (l != null && !wins(l.updatedAt, l.dirty, r.updatedAt)) continue;
          await into(budgets).insertOnConflictUpdate(r.copyWith(
              dirty: false,
              serverUpdatedAt: isServer ? nextStamp() : r.serverUpdatedAt));
          applied++;
        }
        final n = b.nutritionLists;
        for (var i = 0; i < n.length; i++) {
          final t = _genericTables[i];
          for (final r in n[i]) {
            final row = r as dynamic;
            final l = await (select(t)
                  ..where((_) => _col<String>(t, 'id').equals(row.id as String)))
                .getSingleOrNull() as dynamic;
            if (l != null &&
                !wins(l.updatedAt as int, l.dirty as bool, row.updatedAt as int)) {
              continue;
            }
            // copyWith păstrează tipul rândului (Food, FoodEntry…), cerut de drift.
            final Insertable<Object?> copy = row.copyWith(
                dirty: false,
                serverUpdatedAt: isServer ? nextStamp() : row.serverUpdatedAt as int);
            await into(t).insertOnConflictUpdate(copy);
            applied++;
          }
        }
        return applied;
      });
}

/// Un pachet de rânduri pentru sincronizare.
class SyncBundle {
  final List<Category> categories;
  final List<CategoryRule> rules;
  final List<Txn> transactions;
  final List<Budget> budgets;
  final List<Food> foods;
  final List<FoodEntry> foodEntries;
  final List<BodyWeight> weights;
  final List<NutritionProfile> profiles;
  final List<OwnAccount> ownAccounts;

  const SyncBundle({
    this.categories = const [],
    this.rules = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.foods = const [],
    this.foodEntries = const [],
    this.weights = const [],
    this.profiles = const [],
    this.ownAccounts = const [],
  });

  SyncBundle copyWith({
    List<Food>? foods,
    List<FoodEntry>? foodEntries,
    List<BodyWeight>? weights,
    List<NutritionProfile>? profiles,
    List<OwnAccount>? ownAccounts,
  }) =>
      SyncBundle(
        categories: categories,
        rules: rules,
        transactions: transactions,
        budgets: budgets,
        foods: foods ?? this.foods,
        foodEntries: foodEntries ?? this.foodEntries,
        weights: weights ?? this.weights,
        profiles: profiles ?? this.profiles,
        ownAccounts: ownAccounts ?? this.ownAccounts,
      );

  /// Listele sincronizate generic (alimentație, carduri proprii), în ordinea
  /// `_genericTables`.
  List<List<Object?>> get nutritionLists => [foods, foodEntries, weights, profiles, ownAccounts];

  bool get isEmpty => length == 0;

  int get length =>
      categories.length +
      rules.length +
      transactions.length +
      budgets.length +
      foods.length +
      foodEntries.length +
      weights.length +
      profiles.length +
      ownAccounts.length;

  /// Cea mai mare ștampilă de server din pachet.
  int get maxServerStamp {
    var m = 0;
    for (final list in nutritionLists) {
      for (final r in list) {
        final s = (r as dynamic).serverUpdatedAt as int;
        if (s > m) m = s;
      }
    }
    for (final r in categories) {
      if (r.serverUpdatedAt > m) m = r.serverUpdatedAt;
    }
    for (final r in rules) {
      if (r.serverUpdatedAt > m) m = r.serverUpdatedAt;
    }
    for (final r in transactions) {
      if (r.serverUpdatedAt > m) m = r.serverUpdatedAt;
    }
    for (final r in budgets) {
      if (r.serverUpdatedAt > m) m = r.serverUpdatedAt;
    }
    return m;
  }

  Map<String, dynamic> toJson() => {
        'categories': [for (final r in categories) r.toJson()],
        'rules': [for (final r in rules) r.toJson()],
        'transactions': [for (final r in transactions) r.toJson()],
        'budgets': [for (final r in budgets) r.toJson()],
        'foods': [for (final r in foods) r.toJson()],
        'foodEntries': [for (final r in foodEntries) r.toJson()],
        'weights': [for (final r in weights) r.toJson()],
        'profiles': [for (final r in profiles) r.toJson()],
        'ownAccounts': [for (final r in ownAccounts) r.toJson()],
      };

  factory SyncBundle.fromJson(Map<String, dynamic> j) => SyncBundle(
        categories: [
          for (final r in (j['categories'] as List? ?? const []))
            Category.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        rules: [
          for (final r in (j['rules'] as List? ?? const []))
            CategoryRule.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        transactions: [
          for (final r in (j['transactions'] as List? ?? const []))
            Txn.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        budgets: [
          for (final r in (j['budgets'] as List? ?? const []))
            Budget.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        foods: [
          for (final r in (j['foods'] as List? ?? const []))
            Food.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        foodEntries: [
          for (final r in (j['foodEntries'] as List? ?? const []))
            FoodEntry.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        weights: [
          for (final r in (j['weights'] as List? ?? const []))
            BodyWeight.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        profiles: [
          for (final r in (j['profiles'] as List? ?? const []))
            NutritionProfile.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        ownAccounts: [
          for (final r in (j['ownAccounts'] as List? ?? const []))
            OwnAccount.fromJson(Map<String, dynamic>.from(r as Map))
        ],
      );
}

/// Ce rămâne în jurnal dintr-o notificare nerecunoscută: doar o amprentă a
/// textului (pentru dubluri), nu textul. Notificările care nu sunt plăți (de
/// ex. mesaje de la bancă) nu se păstrează.
String redactedNotificationBody(String text) =>
    'sha1:${sha1.convert(utf8.encode(text))}';

bool isRedactedNotificationBody(String body) => body.startsWith('sha1:');

/// Ce a corectat [AppDatabase.reconcile].
class ReconcileResult {
  /// Rânduri dublate scoase (importuri repetate, notificări acoperite de extras).
  final int duplicates;

  /// Rânduri trecute la „Transfer între conturile tale”.
  final int ownTransfers;

  /// Plăți din notificări făcute cu alte carduri, scoase din socoteală.
  final int foreignRemoved;

  const ReconcileResult({this.duplicates = 0, this.ownTransfers = 0, this.foreignRemoved = 0});

  bool get isEmpty => duplicates == 0 && ownTransfers == 0 && foreignRemoved == 0;
}
