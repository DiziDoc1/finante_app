import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/import/import_service.dart';
import '../features/insights/ai_advisor.dart';
import '../features/stats/stats_service.dart';
import '../l10n/l10n.dart';
import 'db/database.dart';
import 'sync/sync_client.dart';
import 'sync/sync_server.dart';

/// PC-ul (Windows/Linux/macOS) ține baza principală și serverul de sincronizare.
final bool isDesktop = Platform.isWindows || Platform.isLinux || Platform.isMacOS;

/// Suprascris în main() cu baza deschisă.
final dbProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());

final syncServerProvider = Provider<SyncServer>((ref) => SyncServer(ref.watch(dbProvider)));
final syncClientProvider = Provider<SyncClient>((ref) => SyncClient(ref.watch(dbProvider)));
final importServiceProvider =
    Provider<ImportService>((ref) => ImportService(ref.watch(dbProvider)));
final aiAdvisorProvider = Provider<AiAdvisor>((ref) => AiAdvisor());

final categoriesProvider =
    StreamProvider<List<Category>>((ref) => ref.watch(dbProvider).watchCategories());
final rulesProvider =
    StreamProvider<List<CategoryRule>>((ref) => ref.watch(dbProvider).watchRules());
final transactionsProvider =
    StreamProvider<List<Txn>>((ref) => ref.watch(dbProvider).watchTransactions());
final budgetsProvider =
    StreamProvider<List<Budget>>((ref) => ref.watch(dbProvider).watchBudgets());

final statsServiceProvider = Provider<StatsService?>((ref) {
  final cats = ref.watch(categoriesProvider).value;
  return cats == null ? null : StatsService(cats);
});

/// Limba interfeței, salvată în baza de date (cheia 'locale').
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => defaultLocale();

  /// Folosit la pornire, înainte de prima afișare.
  void init(Locale l) {
    applyLocale(l);
    state = l;
  }

  Future<void> set(Locale l) async {
    applyLocale(l);
    state = l;
    await ref.read(dbProvider).setValue('locale', l.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

/// Fila selectată în meniul principal (păstrată la schimbarea limbii).
class HomeTab extends Notifier<int> {
  @override
  int build() => 0;
  void set(int i) => state = i;
}

final homeTabProvider = NotifierProvider<HomeTab, int>(HomeTab.new);

/// Luna selectată (comună pentru Panou, Tranzacții, Sfaturi).
class SelectedMonth extends Notifier<DateTime> {
  @override
  DateTime build() => monthStart(DateTime.now());

  /// Sensul ultimei schimbări (+1 înainte, −1 înapoi), pentru animații.
  int direction = 0;

  void _go(DateTime m) {
    direction = m.compareTo(state).sign;
    state = m;
  }

  void set(DateTime m) => _go(monthStart(m));
  void next() => _go(nextMonth(state));
  void previous() => _go(prevMonth(state));
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, DateTime>(SelectedMonth.new);

/// Starea sincronizării pe telefon, afișată în interfață.
class SyncStatus {
  final bool running;
  final String? message;
  final bool error;
  final DateTime? lastOk;
  const SyncStatus({this.running = false, this.message, this.error = false, this.lastOk});
}

class SyncStatusNotifier extends Notifier<SyncStatus> {
  @override
  SyncStatus build() => const SyncStatus();
  void update(SyncStatus s) => state = s;
}

final syncStatusProvider =
    NotifierProvider<SyncStatusNotifier, SyncStatus>(SyncStatusNotifier.new);

/// Modulul deschis: null = panoul central (Acasă), 'finance' sau 'nutrition'.
class AppModule extends Notifier<String?> {
  @override
  String? build() => null;
  void open(String? m) => state = m;
}

final appModuleProvider = NotifierProvider<AppModule, String?>(AppModule.new);

/// Fila selectată în modulul Alimentație.
class NutritionTab extends Notifier<int> {
  @override
  int build() => 0;
  void set(int i) => state = i;
}

final nutritionTabProvider = NotifierProvider<NutritionTab, int>(NutritionTab.new);
