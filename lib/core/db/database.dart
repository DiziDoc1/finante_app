import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../features/categories/categorizer.dart';
import '../../features/categories/defaults.dart';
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
  int get schemaVersion => 4;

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
    });
    return changed;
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
  /// extras: aceeași sumă și dată la ±3 zile.
  Future<Txn?> findNotificationMatch(
      DateTime date, double amount, double originalAmount) async {
    final from = date.subtract(const Duration(days: 3));
    final to = date.add(const Duration(days: 4));
    final candidates = await (select(transactions)
          ..where((t) =>
              t.deleted.equals(false) &
              t.source.equals('notification') &
              t.date.isBiggerOrEqualValue(from) &
              t.date.isSmallerThanValue(to)))
        .get();
    Txn? best;
    var bestDiff = 1 << 30;
    for (final c in candidates) {
      final same = (c.amount - amount).abs() < 0.011 ||
          (c.originalAmount != null &&
              (c.originalAmount! - originalAmount).abs() < 0.011);
      if (!same) continue;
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
  // Sincronizare
  // ---------------------------------------------------------------------------

  /// Rândurile modificate pe telefon și netrimise încă.
  Future<SyncBundle> dirtyRows() async => SyncBundle(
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
  Future<SyncBundle> changedSince(int since) async => SyncBundle(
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
        return applied;
      });
}

/// Un pachet de rânduri pentru sincronizare.
class SyncBundle {
  final List<Category> categories;
  final List<CategoryRule> rules;
  final List<Txn> transactions;
  final List<Budget> budgets;

  const SyncBundle({
    this.categories = const [],
    this.rules = const [],
    this.transactions = const [],
    this.budgets = const [],
  });

  bool get isEmpty =>
      categories.isEmpty && rules.isEmpty && transactions.isEmpty && budgets.isEmpty;

  int get length =>
      categories.length + rules.length + transactions.length + budgets.length;

  /// Cea mai mare ștampilă de server din pachet.
  int get maxServerStamp {
    var m = 0;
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
      );
}

/// Ce rămâne în jurnal dintr-o notificare nerecunoscută: doar o amprentă a
/// textului (pentru dubluri), nu textul. Notificările care nu sunt plăți (de
/// ex. mesaje de la bancă) nu se păstrează.
String redactedNotificationBody(String text) =>
    'sha1:${sha1.convert(utf8.encode(text))}';

bool isRedactedNotificationBody(String body) => body.startsWith('sha1:');
