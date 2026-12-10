/// Categoriile și regulile cu care pornește aplicația.
///
/// Totul poate fi modificat din Setări → Categorii / Reguli. Id-urile sunt
/// fixe, ca telefonul și PC-ul să aibă aceleași categorii de la început.
library;

import '../../core/db/database.dart';
import '../../l10n/l10n.dart';

final _defaultNames = {for (final c in defaultCategories) c.id: c.name};

extension CategoryLabel on Category {
  /// Numele afișat: categoriile implicite nemodificate se traduc în limba
  /// aleasă; cele create sau redenumite de utilizator rămân cum sunt.
  String get label =>
      _defaultNames[id] == name ? defaultCategoryLabel(id) ?? name : name;

  /// Numele salvat în baza de date pentru textul introdus în formular:
  /// dacă utilizatorul a lăsat traducerea neschimbată, păstrăm originalul.
  String nameFromInput(String input) => input == label ? name : input;
}

String? defaultCategoryLabel(String id) => switch (id) {
      Cat.sport => tr.catSport,
      Cat.auto => tr.catAuto,
      Cat.fuel => tr.catFuel,
      Cat.parts => tr.catParts,
      Cat.carService => tr.catCarService,
      Cat.food => tr.catFood,
      Cat.fun => tr.catFun,
      Cat.restaurants => tr.catRestaurants,
      Cat.gambling => tr.catGambling,
      Cat.streaming => tr.catStreaming,
      Cat.bills => tr.catBills,
      Cat.other => tr.catOther,
      Cat.shopping => tr.catShopping,
      Cat.care => tr.catCare,
      Cat.cash => tr.catCash,
      Cat.credit => tr.catCredit,
      Cat.income => tr.catIncome,
      Cat.salary => tr.catSalary,
      Cat.received => tr.catReceived,
      Cat.transfer => tr.catTransfer,
      Cat.sent => tr.catSent,
      _ => null,
    };

class DefaultCategory {
  final String id;
  final String name;
  final String? parentId;
  final String kind;
  final int color;
  final String icon;
  final int sortOrder;
  const DefaultCategory(this.id, this.name,
      {this.parentId,
      this.kind = 'expense',
      required this.color,
      required this.icon,
      required this.sortOrder});
}

class DefaultRule {
  final String pattern;
  final String categoryId;
  final int priority;
  final bool isRegex;
  const DefaultRule(this.pattern, this.categoryId,
      {this.priority = 50, this.isRegex = false});

  String get id => 'def_${categoryId}_${pattern.hashCode.toUnsigned(32)}';
}

class Cat {
  static const sport = 'sport';
  static const auto = 'auto';
  static const fuel = 'auto_fuel';
  static const parts = 'auto_parts';
  static const carService = 'auto_service';
  static const food = 'food';
  static const fun = 'fun';
  static const restaurants = 'fun_restaurants';
  static const gambling = 'fun_gambling';
  static const streaming = 'fun_streaming';
  static const bills = 'bills';
  static const other = 'other';
  static const shopping = 'other_shopping';
  static const care = 'other_care';
  static const cash = 'other_cash';
  static const credit = 'other_credit';
  static const income = 'income';
  static const salary = 'income_salary';
  static const received = 'income_received';
  static const transfer = 'transfer';
  static const sent = 'transfer_sent';
}

const defaultCategories = <DefaultCategory>[
  DefaultCategory(Cat.sport, 'Sport',
      color: 0xFF43A047, icon: 'sport', sortOrder: 10),
  DefaultCategory(Cat.auto, 'Automobil',
      color: 0xFF1E88E5, icon: 'car', sortOrder: 20),
  DefaultCategory(Cat.fuel, 'Combustibil',
      parentId: Cat.auto, color: 0xFF1565C0, icon: 'fuel', sortOrder: 21),
  DefaultCategory(Cat.parts, 'Piese / Accesorii',
      parentId: Cat.auto, color: 0xFF42A5F5, icon: 'parts', sortOrder: 22),
  DefaultCategory(Cat.carService, 'Spălătorie / Service',
      parentId: Cat.auto, color: 0xFF90CAF9, icon: 'wash', sortOrder: 23),
  DefaultCategory(Cat.food, 'Produse',
      color: 0xFFFB8C00, icon: 'cart', sortOrder: 30),
  DefaultCategory(Cat.fun, 'Divertisment',
      color: 0xFF8E24AA, icon: 'fun', sortOrder: 40),
  DefaultCategory(Cat.restaurants, 'Restaurante & Cafenele',
      parentId: Cat.fun, color: 0xFFAB47BC, icon: 'restaurant', sortOrder: 41),
  DefaultCategory(Cat.gambling, 'Jocuri de noroc',
      parentId: Cat.fun, color: 0xFF6A1B9A, icon: 'casino', sortOrder: 42),
  DefaultCategory(Cat.streaming, 'Streaming & Aplicații',
      parentId: Cat.fun, color: 0xFFCE93D8, icon: 'tv', sortOrder: 43),
  DefaultCategory(Cat.bills, 'Facturi & Abonamente',
      color: 0xFF00897B, icon: 'bill', sortOrder: 50),
  DefaultCategory(Cat.other, 'Altele',
      color: 0xFF757575, icon: 'category', sortOrder: 90),
  DefaultCategory(Cat.shopping, 'Cumpărături (haine, cărți, online)',
      parentId: Cat.other, color: 0xFF9E9E9E, icon: 'bag', sortOrder: 91),
  DefaultCategory(Cat.care, 'Sănătate & Îngrijire',
      parentId: Cat.other, color: 0xFFBDBDBD, icon: 'care', sortOrder: 92),
  DefaultCategory(Cat.cash, 'Numerar (ATM)',
      parentId: Cat.other, color: 0xFF616161, icon: 'cash', sortOrder: 93),
  DefaultCategory(Cat.credit, 'Credite & Comisioane',
      parentId: Cat.other, color: 0xFFE53935, icon: 'bank', sortOrder: 94),
  DefaultCategory(Cat.income, 'Venituri',
      kind: 'income', color: 0xFF2E7D32, icon: 'income', sortOrder: 100),
  DefaultCategory(Cat.salary, 'Salariu',
      parentId: Cat.income, kind: 'income', color: 0xFF1B5E20, icon: 'salary', sortOrder: 101),
  DefaultCategory(Cat.received, 'Transferuri primite',
      parentId: Cat.income, kind: 'income', color: 0xFF66BB6A, icon: 'received', sortOrder: 102),
  // „Transferuri” = mutări între conturile tale: nu sunt nici venit, nici
  // cheltuială. „Trimise altor persoane” se arată separat în statistici.
  DefaultCategory(Cat.transfer, 'Transferuri',
      kind: 'transfer', color: 0xFF546E7A, icon: 'transfer', sortOrder: 110),
  DefaultCategory(Cat.sent, 'Trimise altor persoane',
      parentId: Cat.transfer, kind: 'transfer', color: 0xFF78909C, icon: 'send', sortOrder: 111),
];

/// Reguli implicite înlocuite într-o versiune nouă (pattern → categoria veche).
/// Migrarea bazei de date le șterge, ca noile reguli să le ia locul.
const replacedDefaultRules = <(String, String)>[
  ('P2P DE IESIRE', Cat.transfer),
  ('P2P DE INTRARE', Cat.transfer),
];

/// Reguli implicite. Textul se compară fără diacritice și cu majuscule;
/// un pattern simplu trebuie să apară ca *cuvânt* întreg (ex. "NOW" nu se
/// potrivește în "KNOWLEDGE").
const defaultRules = <DefaultRule>[
  // --- Operațiuni de cont MAIB (prioritate mare) ---
  // A2A = între conturile/cardurile tale; P2P și MIA = cu alte persoane.
  DefaultRule(r'\bSALARI', Cat.salary, priority: 110, isRegex: true),
  DefaultRule('A2A DE INTRARE', Cat.transfer, priority: 100),
  DefaultRule('A2A DE IESIRE', Cat.transfer, priority: 100),
  DefaultRule('P2P DE IESIRE', Cat.sent, priority: 100),
  DefaultRule('P2P DE INTRARE', Cat.received, priority: 100),
  DefaultRule('TRANSFER MIA DE INTRARE', Cat.received, priority: 100),
  DefaultRule('TRANSFER MIA DE IESIRE', Cat.sent, priority: 100),
  // Transfer de pe card din aplicație; retururile au același text, așa că
  // stă la „trimise” (un retur scade suma trimisă).
  DefaultRule('MAIB P2P', Cat.sent, priority: 100),
  DefaultRule('CASHBACK', Cat.income, priority: 100),
  DefaultRule(r'^ACHITARE (CREDIT|DOBANDA|DOB|PENALITATE)\b', Cat.credit,
      priority: 100, isRegex: true),
  // Peste regulile de transfer: comisionul unui „MAIB P2P” e tot comision.
  DefaultRule('COMISION', Cat.credit, priority: 105),
  DefaultRule(r'^ATM\b', Cat.cash, priority: 90, isRegex: true),

  // --- Combustibil ---
  DefaultRule('NOW', Cat.fuel),
  DefaultRule('NOW OIL', Cat.fuel),
  DefaultRule('ROMPETROL', Cat.fuel),
  DefaultRule('PETROM', Cat.fuel),
  DefaultRule('LUKOIL', Cat.fuel),
  DefaultRule('BEMOL', Cat.fuel),
  DefaultRule('TIREX', Cat.fuel),
  DefaultRule('VENTO', Cat.fuel),
  DefaultRule('AVANTE', Cat.fuel),
  DefaultRule('PECO', Cat.fuel, priority: 40),

  // --- Spălătorie / Service auto ---
  DefaultRule('AUTOSPALATORIE', Cat.carService),
  DefaultRule('SPALATORIE', Cat.carService),
  DefaultRule('CAR WASH', Cat.carService),
  DefaultRule('VULCANIZARE', Cat.carService),
  DefaultRule('SERVICE AUTO', Cat.carService),
  DefaultRule('AUTO SERVICE', Cat.carService),
  DefaultRule('PARCARE', Cat.carService),
  DefaultRule('PARKING', Cat.carService),

  // --- Piese / Accesorii ---
  DefaultRule('PIESE AUTO', Cat.parts),
  DefaultRule('AUTOPIESE', Cat.parts),
  DefaultRule('AUTO PIESE', Cat.parts),
  DefaultRule('AUTODOC', Cat.parts),
  DefaultRule('AUTOPLUS', Cat.parts),
  DefaultRule('AUTOMARKET', Cat.parts),
  DefaultRule('ANVELOPE', Cat.parts),

  // --- Produse ---
  DefaultRule('LINELLA', Cat.food),
  DefaultRule(r'^L\d{2,3}$', Cat.food, isRegex: true, priority: 30),
  DefaultRule('KAUFLAND', Cat.food),
  DefaultRule('NR1', Cat.food),
  DefaultRule('NR 1', Cat.food),
  DefaultRule('FOURCHETTE', Cat.food),
  DefaultRule('GREEN HILLS', Cat.food),
  DefaultRule('METRO', Cat.food),
  DefaultRule('FIDESCO', Cat.food),
  DefaultRule('MARKET BUN', Cat.food),
  DefaultRule('SUPERMARKET', Cat.food, priority: 20),
  DefaultRule('MARKET', Cat.food, priority: 20),
  DefaultRule('MAGAZIN', Cat.food, priority: 20),
  DefaultRule('ALIMENTARA', Cat.food, priority: 20),

  // --- Restaurante & Cafenele (inclusiv livrări) ---
  DefaultRule('GLOVO', Cat.restaurants),
  DefaultRule('GLOVOAPP', Cat.restaurants),
  DefaultRule('STRAUS', Cat.restaurants),
  DefaultRule('GRILL', Cat.restaurants),
  DefaultRule('GRILL ZONA', Cat.restaurants),
  DefaultRule('KEBAB', Cat.restaurants),
  DefaultRule('BURGER', Cat.restaurants),
  DefaultRule('COFFEE', Cat.restaurants),
  DefaultRule('CAFE', Cat.restaurants),
  DefaultRule('CAFENEA', Cat.restaurants),
  DefaultRule('PIZZA', Cat.restaurants),
  DefaultRule('SUSHI', Cat.restaurants),
  DefaultRule('RESTAURANT', Cat.restaurants),
  DefaultRule('LOUNGE', Cat.restaurants),
  DefaultRule('BISTRO', Cat.restaurants),
  DefaultRule('MCDONALDS', Cat.restaurants),
  DefaultRule('KFC', Cat.restaurants),
  DefaultRule('ANDYS', Cat.restaurants),
  DefaultRule('BAR', Cat.restaurants, priority: 30),

  // --- Jocuri de noroc ---
  DefaultRule('BINGO', Cat.gambling),
  DefaultRule('CASINO', Cat.gambling),
  DefaultRule('PARIURI', Cat.gambling),
  DefaultRule('LOTO', Cat.gambling),
  DefaultRule('BET', Cat.gambling, priority: 30),

  // --- Divertisment general ---
  DefaultRule('FOXY', Cat.fun),
  DefaultRule('CINEPLEX', Cat.fun),
  DefaultRule('CINEMA', Cat.fun),
  DefaultRule('BOWLING', Cat.fun),
  DefaultRule('TEATRU', Cat.fun),
  DefaultRule('ITICKET', Cat.fun),

  // --- Streaming & Aplicații ---
  DefaultRule('SPOTIFY', Cat.streaming),
  DefaultRule('NETFLIX', Cat.streaming),
  DefaultRule('YOUTUBE', Cat.streaming),
  DefaultRule('TELEGRAM', Cat.streaming),
  DefaultRule('STEAM', Cat.streaming),
  DefaultRule('PLAYSTATION', Cat.streaming),
  DefaultRule('APPLE COM', Cat.streaming),
  DefaultRule('GOOGLE', Cat.streaming, priority: 30),
  DefaultRule('HBO', Cat.streaming),
  DefaultRule('MEGOGO', Cat.streaming),
  DefaultRule('OPENAI', Cat.streaming),
  DefaultRule('CLAUDE', Cat.streaming),

  // --- Facturi ---
  DefaultRule('INTERNET', Cat.bills),
  DefaultRule('MOLDTELECOM', Cat.bills),
  DefaultRule('ORANGE', Cat.bills),
  DefaultRule('MOLDCELL', Cat.bills),
  DefaultRule('STARNET', Cat.bills),
  DefaultRule('PREMIER ENERGY', Cat.bills),
  DefaultRule('APA CANAL', Cat.bills),
  DefaultRule('TERMOELECTRICA', Cat.bills),
  DefaultRule('MOLDOVAGAZ', Cat.bills),

  // --- Sport ---
  DefaultRule('DECATHLON', Cat.sport),
  DefaultRule('SPORTMASTER', Cat.sport),
  DefaultRule('FITNESS', Cat.sport),
  DefaultRule('GYM', Cat.sport),
  DefaultRule('TOP GYM', Cat.sport),
  DefaultRule('WORLD CLASS', Cat.sport),
  DefaultRule('SPORT', Cat.sport, priority: 30),
  DefaultRule('BAZIN', Cat.sport),
  DefaultRule('PISCINA', Cat.sport),

  // --- Sănătate & Îngrijire ---
  DefaultRule('BARBER', Cat.care),
  DefaultRule('BARBERSHOP', Cat.care),
  DefaultRule('FRIZERIE', Cat.care),
  DefaultRule('SALON', Cat.care),
  DefaultRule('FARMACIA', Cat.care),
  DefaultRule('FARMACIE', Cat.care),
  DefaultRule('PHARM', Cat.care),
  DefaultRule('CLINICA', Cat.care),

  // --- Cumpărături ---
  DefaultRule('ZALANDO', Cat.shopping),
  DefaultRule('LIBRARIUS', Cat.shopping),
  DefaultRule('AMAZON', Cat.shopping),
  DefaultRule('ALIEXPRESS', Cat.shopping),
  DefaultRule('TEMU', Cat.shopping),
  DefaultRule('EMAG', Cat.shopping),
  DefaultRule('DARWIN', Cat.shopping),
  DefaultRule('ENTER', Cat.shopping),
  DefaultRule('ZARA', Cat.shopping),
  DefaultRule('H&M', Cat.shopping),
  DefaultRule('JYSK', Cat.shopping),
  DefaultRule('IKEA', Cat.shopping),
];
