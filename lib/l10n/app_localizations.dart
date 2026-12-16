import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ro.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ro'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ro, this message translates to:
  /// **'Finanțe'**
  String get appTitle;

  /// No description provided for @currencyLei.
  ///
  /// In ro, this message translates to:
  /// **'lei'**
  String get currencyLei;

  /// No description provided for @prevMonth.
  ///
  /// In ro, this message translates to:
  /// **'Luna anterioară'**
  String get prevMonth;

  /// No description provided for @nextMonth.
  ///
  /// In ro, this message translates to:
  /// **'Luna următoare'**
  String get nextMonth;

  /// No description provided for @uncategorized.
  ///
  /// In ro, this message translates to:
  /// **'Necategorisit'**
  String get uncategorized;

  /// No description provided for @navDashboard.
  ///
  /// In ro, this message translates to:
  /// **'Panou'**
  String get navDashboard;

  /// No description provided for @navTransactions.
  ///
  /// In ro, this message translates to:
  /// **'Tranzacții'**
  String get navTransactions;

  /// No description provided for @navStats.
  ///
  /// In ro, this message translates to:
  /// **'Statistici'**
  String get navStats;

  /// No description provided for @navInsights.
  ///
  /// In ro, this message translates to:
  /// **'Sfaturi'**
  String get navInsights;

  /// No description provided for @navSettings.
  ///
  /// In ro, this message translates to:
  /// **'Setări'**
  String get navSettings;

  /// No description provided for @catSport.
  ///
  /// In ro, this message translates to:
  /// **'Sport'**
  String get catSport;

  /// No description provided for @catAuto.
  ///
  /// In ro, this message translates to:
  /// **'Automobil'**
  String get catAuto;

  /// No description provided for @catFuel.
  ///
  /// In ro, this message translates to:
  /// **'Combustibil'**
  String get catFuel;

  /// No description provided for @catParts.
  ///
  /// In ro, this message translates to:
  /// **'Piese / Accesorii'**
  String get catParts;

  /// No description provided for @catCarService.
  ///
  /// In ro, this message translates to:
  /// **'Spălătorie / Service'**
  String get catCarService;

  /// No description provided for @catFood.
  ///
  /// In ro, this message translates to:
  /// **'Produse'**
  String get catFood;

  /// No description provided for @catFun.
  ///
  /// In ro, this message translates to:
  /// **'Divertisment'**
  String get catFun;

  /// No description provided for @catRestaurants.
  ///
  /// In ro, this message translates to:
  /// **'Restaurante & Cafenele'**
  String get catRestaurants;

  /// No description provided for @catGambling.
  ///
  /// In ro, this message translates to:
  /// **'Jocuri de noroc'**
  String get catGambling;

  /// No description provided for @catStreaming.
  ///
  /// In ro, this message translates to:
  /// **'Streaming & Aplicații'**
  String get catStreaming;

  /// No description provided for @catBills.
  ///
  /// In ro, this message translates to:
  /// **'Facturi & Abonamente'**
  String get catBills;

  /// No description provided for @catOther.
  ///
  /// In ro, this message translates to:
  /// **'Altele'**
  String get catOther;

  /// No description provided for @catShopping.
  ///
  /// In ro, this message translates to:
  /// **'Cumpărături (haine, cărți, online)'**
  String get catShopping;

  /// No description provided for @catCare.
  ///
  /// In ro, this message translates to:
  /// **'Sănătate & Îngrijire'**
  String get catCare;

  /// No description provided for @catCash.
  ///
  /// In ro, this message translates to:
  /// **'Numerar (ATM)'**
  String get catCash;

  /// No description provided for @catCredit.
  ///
  /// In ro, this message translates to:
  /// **'Credite & Comisioane'**
  String get catCredit;

  /// No description provided for @catIncome.
  ///
  /// In ro, this message translates to:
  /// **'Venituri'**
  String get catIncome;

  /// No description provided for @catTransfer.
  ///
  /// In ro, this message translates to:
  /// **'Transferuri'**
  String get catTransfer;

  /// No description provided for @language.
  ///
  /// In ro, this message translates to:
  /// **'Limbă'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In ro, this message translates to:
  /// **'Limba interfeței aplicației'**
  String get languageSubtitle;

  /// No description provided for @movedToMonth.
  ///
  /// In ro, this message translates to:
  /// **'Am deschis luna {month}, unde sunt datele importate.'**
  String movedToMonth(Object month);

  /// No description provided for @goToLatestMonth.
  ///
  /// In ro, this message translates to:
  /// **'Mergi la ultima lună cu date ({month})'**
  String goToLatestMonth(Object month);

  /// No description provided for @noDataThisMonth.
  ///
  /// In ro, this message translates to:
  /// **'Nicio tranzacție în această lună'**
  String get noDataThisMonth;

  /// No description provided for @cancel.
  ///
  /// In ro, this message translates to:
  /// **'Anulează'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ro, this message translates to:
  /// **'Salvează'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In ro, this message translates to:
  /// **'Șterge'**
  String get delete;

  /// No description provided for @change.
  ///
  /// In ro, this message translates to:
  /// **'Schimbă'**
  String get change;

  /// No description provided for @add.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă'**
  String get add;

  /// No description provided for @ok.
  ///
  /// In ro, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @close.
  ///
  /// In ro, this message translates to:
  /// **'Închide'**
  String get close;

  /// No description provided for @all.
  ///
  /// In ro, this message translates to:
  /// **'Toate'**
  String get all;

  /// No description provided for @settingsData.
  ///
  /// In ro, this message translates to:
  /// **'Date'**
  String get settingsData;

  /// No description provided for @importStatementTitle.
  ///
  /// In ro, this message translates to:
  /// **'Importă extras maib (PDF)'**
  String get importStatementTitle;

  /// No description provided for @importStatementSubtitle.
  ///
  /// In ro, this message translates to:
  /// **'Poți selecta mai multe luni deodată. Re-importul aceluiași extras nu creează dubluri.'**
  String get importStatementSubtitle;

  /// No description provided for @categoriesAndBudgets.
  ///
  /// In ro, this message translates to:
  /// **'Categorii și bugete'**
  String get categoriesAndBudgets;

  /// No description provided for @categoryRules.
  ///
  /// In ro, this message translates to:
  /// **'Reguli de categorizare'**
  String get categoryRules;

  /// No description provided for @categoryRulesSubtitle.
  ///
  /// In ro, this message translates to:
  /// **'Ce cuvinte duc la ce categorie'**
  String get categoryRulesSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In ro, this message translates to:
  /// **'Despre'**
  String get settingsAbout;

  /// No description provided for @settingsDbPath.
  ///
  /// In ro, this message translates to:
  /// **'Baza de date: {path}\nFă o copie a acestui fișier ca backup.'**
  String settingsDbPath(Object path);

  /// No description provided for @aiTitle.
  ///
  /// In ro, this message translates to:
  /// **'Sfaturi AI (opțional)'**
  String get aiTitle;

  /// No description provided for @aiDescription.
  ///
  /// In ro, this message translates to:
  /// **'Cu o cheie API Anthropic (console.anthropic.com), ecranul Sfaturi poate cere de la Claude un plan personalizat de economisire. Se trimit doar totaluri pe categorii și nume de comercianți. Costul este de câțiva cenți per analiză.'**
  String get aiDescription;

  /// No description provided for @aiKeySaved.
  ///
  /// In ro, this message translates to:
  /// **'Cheie salvată'**
  String get aiKeySaved;

  /// No description provided for @aiNoKey.
  ///
  /// In ro, this message translates to:
  /// **'Nicio cheie'**
  String get aiNoKey;

  /// No description provided for @aiKeyDialogTitle.
  ///
  /// In ro, this message translates to:
  /// **'Cheie API Anthropic'**
  String get aiKeyDialogTitle;

  /// No description provided for @aiKeySavedSnack.
  ///
  /// In ro, this message translates to:
  /// **'Cheia a fost salvată în siguranță.'**
  String get aiKeySavedSnack;

  /// No description provided for @aiAddKey.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă cheie'**
  String get aiAddKey;

  /// No description provided for @syncWithPhone.
  ///
  /// In ro, this message translates to:
  /// **'Sincronizare cu telefonul'**
  String get syncWithPhone;

  /// No description provided for @serverRunning.
  ///
  /// In ro, this message translates to:
  /// **'Serverul rulează pe portul {port}'**
  String serverRunning(Object port);

  /// No description provided for @serverStopped.
  ///
  /// In ro, this message translates to:
  /// **'Serverul este oprit'**
  String get serverStopped;

  /// No description provided for @addresses.
  ///
  /// In ro, this message translates to:
  /// **'Adrese: {list}'**
  String addresses(Object list);

  /// No description provided for @lastSync.
  ///
  /// In ro, this message translates to:
  /// **'Ultima sincronizare: {time}'**
  String lastSync(Object time);

  /// No description provided for @start.
  ///
  /// In ro, this message translates to:
  /// **'Pornește'**
  String get start;

  /// No description provided for @syncDesktopHelp.
  ///
  /// In ro, this message translates to:
  /// **'Pe telefon: Setări → Sincronizare → Scanează codul QR. Telefonul și PC-ul trebuie să fie în aceeași rețea Wi-Fi. La prima pornire, Windows poate cere permisiunea în Firewall: alege „Rețele private”.'**
  String get syncDesktopHelp;

  /// No description provided for @hideQr.
  ///
  /// In ro, this message translates to:
  /// **'Ascunde codul QR'**
  String get hideQr;

  /// No description provided for @showQr.
  ///
  /// In ro, this message translates to:
  /// **'Arată codul QR'**
  String get showQr;

  /// No description provided for @newCodeTitle.
  ///
  /// In ro, this message translates to:
  /// **'Generezi un cod nou?'**
  String get newCodeTitle;

  /// No description provided for @newCodeMessage.
  ///
  /// In ro, this message translates to:
  /// **'Telefoanele asociate deja vor trebui să scaneze din nou codul QR.'**
  String get newCodeMessage;

  /// No description provided for @generate.
  ///
  /// In ro, this message translates to:
  /// **'Generează'**
  String get generate;

  /// No description provided for @newCode.
  ///
  /// In ro, this message translates to:
  /// **'Cod nou'**
  String get newCode;

  /// No description provided for @manualPairInfo.
  ///
  /// In ro, this message translates to:
  /// **'Manual: adresa {host}, cod {token}'**
  String manualPairInfo(Object host, Object token);

  /// No description provided for @pairedNoResponse.
  ///
  /// In ro, this message translates to:
  /// **'Asociat, dar PC-ul nu răspunde acum. Verifică Wi-Fi-ul.'**
  String get pairedNoResponse;

  /// No description provided for @pairedSyncing.
  ///
  /// In ro, this message translates to:
  /// **'Asociat cu PC-ul ({host}). Se sincronizează…'**
  String pairedSyncing(Object host);

  /// No description provided for @syncWithPc.
  ///
  /// In ro, this message translates to:
  /// **'Sincronizare cu PC-ul'**
  String get syncWithPc;

  /// No description provided for @pairedWithPc.
  ///
  /// In ro, this message translates to:
  /// **'Asociat cu PC-ul'**
  String get pairedWithPc;

  /// No description provided for @notPaired.
  ///
  /// In ro, this message translates to:
  /// **'Neasociat'**
  String get notPaired;

  /// No description provided for @phoneNotPairedHelp.
  ///
  /// In ro, this message translates to:
  /// **'Baza de date principală este pe PC. Asociază telefonul ca să trimită acolo plățile din notificări.'**
  String get phoneNotPairedHelp;

  /// No description provided for @unknownQr.
  ///
  /// In ro, this message translates to:
  /// **'Cod QR necunoscut.'**
  String get unknownQr;

  /// No description provided for @scanAgain.
  ///
  /// In ro, this message translates to:
  /// **'Scanează din nou'**
  String get scanAgain;

  /// No description provided for @scanQr.
  ///
  /// In ro, this message translates to:
  /// **'Scanează codul QR'**
  String get scanQr;

  /// No description provided for @enterManually.
  ///
  /// In ro, this message translates to:
  /// **'Introdu manual'**
  String get enterManually;

  /// No description provided for @syncNow.
  ///
  /// In ro, this message translates to:
  /// **'Sincronizează acum'**
  String get syncNow;

  /// No description provided for @unpair.
  ///
  /// In ro, this message translates to:
  /// **'Dezasociază'**
  String get unpair;

  /// No description provided for @manualPairTitle.
  ///
  /// In ro, this message translates to:
  /// **'Asociere manuală'**
  String get manualPairTitle;

  /// No description provided for @manualPairHelp.
  ///
  /// In ro, this message translates to:
  /// **'Datele apar pe PC sub codul QR.'**
  String get manualPairHelp;

  /// No description provided for @pcAddressLabel.
  ///
  /// In ro, this message translates to:
  /// **'Adresa PC (ex. 192.168.1.20)'**
  String get pcAddressLabel;

  /// No description provided for @codeLabel.
  ///
  /// In ro, this message translates to:
  /// **'Cod'**
  String get codeLabel;

  /// No description provided for @pair.
  ///
  /// In ro, this message translates to:
  /// **'Asociază'**
  String get pair;

  /// No description provided for @scanPcCode.
  ///
  /// In ro, this message translates to:
  /// **'Scanează codul de pe PC'**
  String get scanPcCode;

  /// No description provided for @bankNotifications.
  ///
  /// In ro, this message translates to:
  /// **'Notificări bancare'**
  String get bankNotifications;

  /// No description provided for @notifAccessGranted.
  ///
  /// In ro, this message translates to:
  /// **'Acces la notificări: permis'**
  String get notifAccessGranted;

  /// No description provided for @notifAccessDenied.
  ///
  /// In ro, this message translates to:
  /// **'Acces la notificări: nepermis'**
  String get notifAccessDenied;

  /// No description provided for @notifAccessHelp.
  ///
  /// In ro, this message translates to:
  /// **'Aplicația citește doar notificările de la aplicațiile din lista de mai jos (Google Wallet, maib) și extrage suma și comerciantul.'**
  String get notifAccessHelp;

  /// No description provided for @allow.
  ///
  /// In ro, this message translates to:
  /// **'Permite'**
  String get allow;

  /// No description provided for @watchedApps.
  ///
  /// In ro, this message translates to:
  /// **'Aplicații urmărite'**
  String get watchedApps;

  /// No description provided for @appPackage.
  ///
  /// In ro, this message translates to:
  /// **'Pachet aplicație'**
  String get appPackage;

  /// No description provided for @appPackageHint.
  ///
  /// In ro, this message translates to:
  /// **'ex. md.maib.mobile'**
  String get appPackageHint;

  /// No description provided for @diagnosticMode.
  ///
  /// In ro, this message translates to:
  /// **'Mod diagnostic'**
  String get diagnosticMode;

  /// No description provided for @diagnosticModeHelp.
  ///
  /// In ro, this message translates to:
  /// **'Salvează notificările de la orice aplicație, ca să afli numele pachetului băncii. Se oprește singur după 30 de minute; notificările nerecunoscute se șterg după 7 zile.'**
  String get diagnosticModeHelp;

  /// No description provided for @recentNotifications.
  ///
  /// In ro, this message translates to:
  /// **'Ultimele notificări primite'**
  String get recentNotifications;

  /// No description provided for @receivedNotifications.
  ///
  /// In ro, this message translates to:
  /// **'Notificări primite'**
  String get receivedNotifications;

  /// No description provided for @checkNow.
  ///
  /// In ro, this message translates to:
  /// **'Verifică acum'**
  String get checkNow;

  /// No description provided for @newFromNotifications.
  ///
  /// In ro, this message translates to:
  /// **'{count} tranzacții noi din notificări.'**
  String newFromNotifications(Object count);

  /// No description provided for @noNotificationsYet.
  ///
  /// In ro, this message translates to:
  /// **'Nicio notificare încă'**
  String get noNotificationsYet;

  /// No description provided for @noNotificationsHelp.
  ///
  /// In ro, this message translates to:
  /// **'Fă o plată cu cardul sau cu Google Pay. Notificarea va apărea aici.'**
  String get noNotificationsHelp;

  /// No description provided for @noTitle.
  ///
  /// In ro, this message translates to:
  /// **'(fără titlu)'**
  String get noTitle;

  /// No description provided for @category.
  ///
  /// In ro, this message translates to:
  /// **'Categorie'**
  String get category;

  /// No description provided for @categoriesHelp.
  ///
  /// In ro, this message translates to:
  /// **'Atinge o categorie ca s-o redenumești, să-i schimbi culoarea sau să-i setezi un buget lunar. Categoriile „Venituri” și „Transferuri” nu intră în totalul cheltuielilor.'**
  String get categoriesHelp;

  /// No description provided for @kindIncome.
  ///
  /// In ro, this message translates to:
  /// **'venit'**
  String get kindIncome;

  /// No description provided for @kindTransfer.
  ///
  /// In ro, this message translates to:
  /// **'transfer (exclus din cheltuieli)'**
  String get kindTransfer;

  /// No description provided for @budgetPerMonth.
  ///
  /// In ro, this message translates to:
  /// **'buget {amount}/lună'**
  String budgetPerMonth(Object amount);

  /// No description provided for @addSubcategory.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă subcategorie'**
  String get addSubcategory;

  /// No description provided for @newCategory.
  ///
  /// In ro, this message translates to:
  /// **'Categorie nouă'**
  String get newCategory;

  /// No description provided for @newSubcategory.
  ///
  /// In ro, this message translates to:
  /// **'Subcategorie nouă'**
  String get newSubcategory;

  /// No description provided for @editCategory.
  ///
  /// In ro, this message translates to:
  /// **'Editează categoria'**
  String get editCategory;

  /// No description provided for @nameLabel.
  ///
  /// In ro, this message translates to:
  /// **'Nume'**
  String get nameLabel;

  /// No description provided for @monthlyBudgetLabel.
  ///
  /// In ro, this message translates to:
  /// **'Buget lunar (lei, opțional)'**
  String get monthlyBudgetLabel;

  /// No description provided for @monthlyBudgetHelp.
  ///
  /// In ro, this message translates to:
  /// **'Primești un avertisment la 80% și la depășire.'**
  String get monthlyBudgetHelp;

  /// No description provided for @recategorized.
  ///
  /// In ro, this message translates to:
  /// **'Am recategorisit {count} tranzacții.'**
  String recategorized(Object count);

  /// No description provided for @reapply.
  ///
  /// In ro, this message translates to:
  /// **'Re-aplică'**
  String get reapply;

  /// No description provided for @rule.
  ///
  /// In ro, this message translates to:
  /// **'Regulă'**
  String get rule;

  /// No description provided for @searchRulesHint.
  ///
  /// In ro, this message translates to:
  /// **'Caută text sau categorie'**
  String get searchRulesHint;

  /// No description provided for @rulesHelp.
  ///
  /// In ro, this message translates to:
  /// **'Dacă descrierea tranzacției conține textul (cuvânt întreg, fără diacritice), tranzacția primește categoria. Regulile tale au prioritate peste cele implicite.'**
  String get rulesHelp;

  /// No description provided for @ruleYours.
  ///
  /// In ro, this message translates to:
  /// **'regula ta'**
  String get ruleYours;

  /// No description provided for @ruleDefault.
  ///
  /// In ro, this message translates to:
  /// **'implicită'**
  String get ruleDefault;

  /// No description provided for @priority.
  ///
  /// In ro, this message translates to:
  /// **'prioritate {value}'**
  String priority(Object value);

  /// No description provided for @newRule.
  ///
  /// In ro, this message translates to:
  /// **'Regulă nouă'**
  String get newRule;

  /// No description provided for @editRule.
  ///
  /// In ro, this message translates to:
  /// **'Editează regula'**
  String get editRule;

  /// No description provided for @searchedText.
  ///
  /// In ro, this message translates to:
  /// **'Textul căutat'**
  String get searchedText;

  /// No description provided for @searchedTextHint.
  ///
  /// In ro, this message translates to:
  /// **'ex. DECATHLON'**
  String get searchedTextHint;

  /// No description provided for @regexAdvanced.
  ///
  /// In ro, this message translates to:
  /// **'Expresie regulată (avansat)'**
  String get regexAdvanced;

  /// No description provided for @invalidRegex.
  ///
  /// In ro, this message translates to:
  /// **'Expresie regulată invalidă.'**
  String get invalidRegex;

  /// No description provided for @onlySelectedMonth.
  ///
  /// In ro, this message translates to:
  /// **'Doar luna selectată'**
  String get onlySelectedMonth;

  /// No description provided for @allMonths.
  ///
  /// In ro, this message translates to:
  /// **'Toate lunile'**
  String get allMonths;

  /// No description provided for @searchTxnHint.
  ///
  /// In ro, this message translates to:
  /// **'Caută comerciant, descriere, notă…'**
  String get searchTxnHint;

  /// No description provided for @errorMessage.
  ///
  /// In ro, this message translates to:
  /// **'Eroare: {error}'**
  String errorMessage(Object error);

  /// No description provided for @noTransactionsYet.
  ///
  /// In ro, this message translates to:
  /// **'Nicio tranzacție încă'**
  String get noTransactionsYet;

  /// No description provided for @noTransactionsHelpDesktop.
  ///
  /// In ro, this message translates to:
  /// **'Importă extrasul PDF din aplicația maib.'**
  String get noTransactionsHelpDesktop;

  /// No description provided for @noTransactionsHelpPhone.
  ///
  /// In ro, this message translates to:
  /// **'Importă extrasul PDF din aplicația maib sau activează citirea notificărilor din Setări.'**
  String get noTransactionsHelpPhone;

  /// No description provided for @importPdf.
  ///
  /// In ro, this message translates to:
  /// **'Importă extras PDF'**
  String get importPdf;

  /// No description provided for @nothingFound.
  ///
  /// In ro, this message translates to:
  /// **'Nimic găsit'**
  String get nothingFound;

  /// No description provided for @changeMonthFilterSearch.
  ///
  /// In ro, this message translates to:
  /// **'Schimbă luna, filtrul sau căutarea.'**
  String get changeMonthFilterSearch;

  /// No description provided for @txnCount.
  ///
  /// In ro, this message translates to:
  /// **'{count} tranzacții'**
  String txnCount(Object count);

  /// No description provided for @netBalance.
  ///
  /// In ro, this message translates to:
  /// **'Sold net'**
  String get netBalance;

  /// No description provided for @importFromMaibHelp.
  ///
  /// In ro, this message translates to:
  /// **'Din aplicația maib: Cont → Extras → PDF'**
  String get importFromMaibHelp;

  /// No description provided for @addManually.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă manual'**
  String get addManually;

  /// No description provided for @addManuallyHint.
  ///
  /// In ro, this message translates to:
  /// **'Ex. o plată cash'**
  String get addManuallyHint;

  /// No description provided for @fromNotificationTooltip.
  ///
  /// In ro, this message translates to:
  /// **'Din notificare (se confirmă la importul extrasului)'**
  String get fromNotificationTooltip;

  /// No description provided for @addedManually.
  ///
  /// In ro, this message translates to:
  /// **'Adăugată manual'**
  String get addedManually;

  /// No description provided for @filterByCategory.
  ///
  /// In ro, this message translates to:
  /// **'Filtrează după categorie'**
  String get filterByCategory;

  /// No description provided for @allCategories.
  ///
  /// In ro, this message translates to:
  /// **'Toate categoriile'**
  String get allCategories;

  /// No description provided for @fillMerchantAmount.
  ///
  /// In ro, this message translates to:
  /// **'Completează comerciantul și suma.'**
  String get fillMerchantAmount;

  /// No description provided for @ruleSavedRecategorized.
  ///
  /// In ro, this message translates to:
  /// **'Regulă salvată; am recategorisit încă {count} tranzacții.'**
  String ruleSavedRecategorized(Object count);

  /// No description provided for @deleteTxnTitle.
  ///
  /// In ro, this message translates to:
  /// **'Ștergi tranzacția?'**
  String get deleteTxnTitle;

  /// No description provided for @deleteTxnMessage.
  ///
  /// In ro, this message translates to:
  /// **'Tranzacția va fi ștearsă de pe toate dispozitivele.'**
  String get deleteTxnMessage;

  /// No description provided for @newTxn.
  ///
  /// In ro, this message translates to:
  /// **'Tranzacție nouă'**
  String get newTxn;

  /// No description provided for @txnDetails.
  ///
  /// In ro, this message translates to:
  /// **'Detalii tranzacție'**
  String get txnDetails;

  /// No description provided for @merchant.
  ///
  /// In ro, this message translates to:
  /// **'Comerciant'**
  String get merchant;

  /// No description provided for @expense.
  ///
  /// In ro, this message translates to:
  /// **'Cheltuială'**
  String get expense;

  /// No description provided for @incomeSingle.
  ///
  /// In ro, this message translates to:
  /// **'Venit'**
  String get incomeSingle;

  /// No description provided for @amountLei.
  ///
  /// In ro, this message translates to:
  /// **'Sumă (lei)'**
  String get amountLei;

  /// No description provided for @rememberMerchant.
  ///
  /// In ro, this message translates to:
  /// **'Ține minte: „{pattern}” → {category}'**
  String rememberMerchant(Object category, Object pattern);

  /// No description provided for @rememberMerchantHelp.
  ///
  /// In ro, this message translates to:
  /// **'Se aplică și tranzacțiilor viitoare și celor necategorisite manual.'**
  String get rememberMerchantHelp;

  /// No description provided for @noteOptional.
  ///
  /// In ro, this message translates to:
  /// **'Notă (opțional)'**
  String get noteOptional;

  /// No description provided for @welcome.
  ///
  /// In ro, this message translates to:
  /// **'Bun venit!'**
  String get welcome;

  /// No description provided for @welcomeMessage.
  ///
  /// In ro, this message translates to:
  /// **'Începe prin a importa extrasul de cont PDF din aplicația maib. Aplicația va împărți automat cheltuielile pe categorii.'**
  String get welcomeMessage;

  /// No description provided for @reportReady.
  ///
  /// In ro, this message translates to:
  /// **'Raportul pentru {month} e gata'**
  String reportReady(Object month);

  /// No description provided for @reportReadySubtitle.
  ///
  /// In ro, this message translates to:
  /// **'Vezi unde ai cheltuit și cum poți economisi.'**
  String get reportReadySubtitle;

  /// No description provided for @spendingByCategory.
  ///
  /// In ro, this message translates to:
  /// **'Cheltuieli pe categorii'**
  String get spendingByCategory;

  /// No description provided for @noSpendingThisMonth.
  ///
  /// In ro, this message translates to:
  /// **'Nicio cheltuială în această lună.'**
  String get noSpendingThisMonth;

  /// No description provided for @topMerchants.
  ///
  /// In ro, this message translates to:
  /// **'Top comercianți'**
  String get topMerchants;

  /// No description provided for @paymentsCount.
  ///
  /// In ro, this message translates to:
  /// **'{count, plural, =1{1 plată} other{{count} plăți}}'**
  String paymentsCount(num count);

  /// No description provided for @average.
  ///
  /// In ro, this message translates to:
  /// **'medie {amount}'**
  String average(Object amount);

  /// No description provided for @expenses.
  ///
  /// In ro, this message translates to:
  /// **'Cheltuieli'**
  String get expenses;

  /// No description provided for @comparedTo.
  ///
  /// In ro, this message translates to:
  /// **'față de {period}'**
  String comparedTo(Object period);

  /// No description provided for @incomeHint.
  ///
  /// In ro, this message translates to:
  /// **'cashback, salariu…'**
  String get incomeHint;

  /// No description provided for @threeMonths.
  ///
  /// In ro, this message translates to:
  /// **'3 luni'**
  String get threeMonths;

  /// No description provided for @noData.
  ///
  /// In ro, this message translates to:
  /// **'Nu sunt date'**
  String get noData;

  /// No description provided for @noDataStatsHelp.
  ///
  /// In ro, this message translates to:
  /// **'Importă cel puțin un extras ca să vezi statistici.'**
  String get noDataStatsHelp;

  /// No description provided for @monthlySpending.
  ///
  /// In ro, this message translates to:
  /// **'Cheltuieli lunare'**
  String get monthlySpending;

  /// No description provided for @comparison.
  ///
  /// In ro, this message translates to:
  /// **'Comparație {current} vs {previous}'**
  String comparison(Object current, Object previous);

  /// No description provided for @total.
  ///
  /// In ro, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @carFuel.
  ///
  /// In ro, this message translates to:
  /// **'Automobil – combustibil'**
  String get carFuel;

  /// No description provided for @refuelsCount.
  ///
  /// In ro, this message translates to:
  /// **'{count, plural, =1{1 alimentare} other{{count} alimentări}}'**
  String refuelsCount(num count);

  /// No description provided for @insightsIntro.
  ///
  /// In ro, this message translates to:
  /// **'Analiza pentru {month}, pe baza regulilor locale (datele nu părăsesc dispozitivul).'**
  String insightsIntro(Object month);

  /// No description provided for @aiSectionTitle.
  ///
  /// In ro, this message translates to:
  /// **'Sfaturi AI (Claude)'**
  String get aiSectionTitle;

  /// No description provided for @aiNoKeyHelp.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă o cheie API Anthropic în Setări → Sfaturi AI ca să primești și o analiză personalizată. Se trimit doar totaluri pe categorii și numele comercianților, fără numere de cont sau card.'**
  String get aiNoKeyHelp;

  /// No description provided for @aiSendHelp.
  ///
  /// In ro, this message translates to:
  /// **'Trimite totalurile pe categorii din ultimele 4 luni și primești un plan personalizat de economisire.'**
  String get aiSendHelp;

  /// No description provided for @askAi.
  ///
  /// In ro, this message translates to:
  /// **'Cere sfaturi AI'**
  String get askAi;

  /// No description provided for @regenerate.
  ///
  /// In ro, this message translates to:
  /// **'Generează din nou'**
  String get regenerate;

  /// No description provided for @possibleSaving.
  ///
  /// In ro, this message translates to:
  /// **'Economie posibilă: ~{amount}/lună'**
  String possibleSaving(Object amount);

  /// No description provided for @insNoSpendingTitle.
  ///
  /// In ro, this message translates to:
  /// **'Nicio cheltuială în această lună'**
  String get insNoSpendingTitle;

  /// No description provided for @insNoSpendingMsg.
  ///
  /// In ro, this message translates to:
  /// **'Importă extrasul maib sau activează citirea notificărilor ca să primești sfaturi.'**
  String get insNoSpendingMsg;

  /// No description provided for @insInProgressTitle.
  ///
  /// In ro, this message translates to:
  /// **'Luna e în desfășurare'**
  String get insInProgressTitle;

  /// No description provided for @insInProgressMsg.
  ///
  /// In ro, this message translates to:
  /// **'Până acum ai cheltuit {spent} în {days} zile. La ritmul actual, luna se va încheia la aproximativ {projected}.'**
  String insInProgressMsg(Object days, Object projected, Object spent);

  /// No description provided for @insMoreTitle.
  ///
  /// In ro, this message translates to:
  /// **'Ai cheltuit mai mult decât de obicei'**
  String get insMoreTitle;

  /// No description provided for @insMoreMsg.
  ///
  /// In ro, this message translates to:
  /// **'Total {total}, cu {diff} ({pct}%) peste media ultimelor {months} luni ({avg}).'**
  String insMoreMsg(
    Object avg,
    Object diff,
    Object months,
    Object pct,
    Object total,
  );

  /// No description provided for @insLessTitle.
  ///
  /// In ro, this message translates to:
  /// **'Bravo, ai cheltuit mai puțin'**
  String get insLessTitle;

  /// No description provided for @insLessMsg.
  ///
  /// In ro, this message translates to:
  /// **'Total {total}, cu {diff} sub media ultimelor {months} luni ({avg}).'**
  String insLessMsg(Object avg, Object diff, Object months, Object total);

  /// No description provided for @insCatUpMsg.
  ///
  /// In ro, this message translates to:
  /// **'Ai cheltuit {spent} pe {category}, față de o medie de {avg}. Dacă revii la nivelul obișnuit, economisești {saving}.'**
  String insCatUpMsg(Object avg, Object category, Object saving, Object spent);

  /// No description provided for @insTopSecond.
  ///
  /// In ro, this message translates to:
  /// **', urmată de {category} ({amount})'**
  String insTopSecond(Object amount, Object category);

  /// No description provided for @insTopTitle.
  ///
  /// In ro, this message translates to:
  /// **'Unde se duc cei mai mulți bani'**
  String get insTopTitle;

  /// No description provided for @insTopMsg.
  ///
  /// In ro, this message translates to:
  /// **'{category}: {amount} ({pct}% din cheltuieli){second}.'**
  String insTopMsg(Object amount, Object category, Object pct, Object second);

  /// No description provided for @insRestTitle.
  ///
  /// In ro, this message translates to:
  /// **'Mâncatul în oraș: {amount}'**
  String insRestTitle(Object amount);

  /// No description provided for @insRestMsg.
  ///
  /// In ro, this message translates to:
  /// **'{count} comenzi/vizite la restaurante, cafenele și livrări. Dacă jumătate din ele le înlocuiești cu mâncare gătită acasă, poți economisi în jur de {saving} pe lună.'**
  String insRestMsg(Object count, Object saving);

  /// No description provided for @insFoodTitle.
  ///
  /// In ro, this message translates to:
  /// **'{count} drumuri la magazin într-o lună'**
  String insFoodTitle(Object count);

  /// No description provided for @insFoodMsg.
  ///
  /// In ro, this message translates to:
  /// **'Ai cumpărat produse de {visits} ori ({total}; cel mai des la {merchant}, {count} ori, în medie {avg}). Cumpărăturile mici și dese aduc multe achiziții impulsive. O listă și 1–2 cumpărături mari pe săptămână pot reduce suma cu 10–15% (~{saving}).'**
  String insFoodMsg(
    Object avg,
    Object count,
    Object merchant,
    Object saving,
    Object total,
    Object visits,
  );

  /// No description provided for @insFuelTitle.
  ///
  /// In ro, this message translates to:
  /// **'Combustibil: {count} alimentări, {total}'**
  String insFuelTitle(Object count, Object total);

  /// No description provided for @insFuelMsg.
  ///
  /// In ro, this message translates to:
  /// **'În medie {avg} per alimentare, la {stations, plural, =1{1 benzinărie.} other{{stations} benzinării diferite.}}'**
  String insFuelMsg(Object avg, num stations);

  /// No description provided for @insFuelSmall.
  ///
  /// In ro, this message translates to:
  /// **'Alimentările mici și dese îți iau timp și te expun la cumpărături din magazinul benzinăriei.'**
  String get insFuelSmall;

  /// No description provided for @insFuelLoyalty.
  ///
  /// In ro, this message translates to:
  /// **'Alege o singură rețea și folosește cardul ei de fidelitate (reducerile sunt de obicei 3–5%, ~{saving}).'**
  String insFuelLoyalty(Object saving);

  /// No description provided for @insSubsTitle.
  ///
  /// In ro, this message translates to:
  /// **'Abonamente: {amount}/lună'**
  String insSubsTitle(Object amount);

  /// No description provided for @insSubsMsg.
  ///
  /// In ro, this message translates to:
  /// **'Plăți care se repetă în fiecare lună: {list}. Pe an înseamnă {yearly}. Verifică dacă le folosești pe toate și dacă există planuri de familie sau anuale mai ieftine.'**
  String insSubsMsg(Object list, Object yearly);

  /// No description provided for @insFxTitle.
  ///
  /// In ro, this message translates to:
  /// **'Plăți în valută: {amount}'**
  String insFxTitle(Object amount);

  /// No description provided for @insFxMsg.
  ///
  /// In ro, this message translates to:
  /// **'La plățile în EUR/USD banca aplică un curs de conversie mai slab (de obicei 1–3% în plus). Pentru abonamente, vezi dacă poți plăti în lei sau cu un card în valuta respectivă.'**
  String get insFxMsg;

  /// No description provided for @insGamblingTitle.
  ///
  /// In ro, this message translates to:
  /// **'Jocuri de noroc: {amount}'**
  String insGamblingTitle(Object amount);

  /// No description provided for @insGamblingMsg.
  ///
  /// In ro, this message translates to:
  /// **'Banii cheltuiți pe pariuri și jocuri de noroc sunt, statistic, pierduți. Stabilește o limită lunară fixă sau renunță: ar fi o economie directă de {amount}.'**
  String insGamblingMsg(Object amount);

  /// No description provided for @insPenaltyTitle.
  ///
  /// In ro, this message translates to:
  /// **'Ai plătit penalități/dobândă de restanță'**
  String get insPenaltyTitle;

  /// No description provided for @insPenaltyMsg.
  ///
  /// In ro, this message translates to:
  /// **'Total {amount} pentru întârzieri la credit. Setează o plată automată sau un memento cu 2–3 zile înainte de scadență, ca să eviți costurile de restanță.'**
  String insPenaltyMsg(Object amount);

  /// No description provided for @insFeesTitle.
  ///
  /// In ro, this message translates to:
  /// **'Comisioane bancare: {amount}'**
  String insFeesTitle(Object amount);

  /// No description provided for @insFeesMsg.
  ///
  /// In ro, this message translates to:
  /// **'Ai plătit comision (de ex. la retragerea de numerar în valută). Retrage în lei de la bancomatele propriei bănci sau plătește direct cu cardul ca să eviți comisionul.'**
  String get insFeesMsg;

  /// No description provided for @insCashTitle.
  ///
  /// In ro, this message translates to:
  /// **'Numerar retras: {amount}'**
  String insCashTitle(Object amount);

  /// No description provided for @insCashMsg.
  ///
  /// In ro, this message translates to:
  /// **'Ce cheltuiești din numerar nu apare în analiză. Plătește cu cardul cât se poate, ca să vezi exact unde se duc banii.'**
  String get insCashMsg;

  /// No description provided for @insBudgetOverTitle.
  ///
  /// In ro, this message translates to:
  /// **'Buget depășit: {category}'**
  String insBudgetOverTitle(Object category);

  /// No description provided for @insBudgetOverMsg.
  ///
  /// In ro, this message translates to:
  /// **'Ai cheltuit {spent} din bugetul de {budget} ({pct}%).'**
  String insBudgetOverMsg(Object budget, Object pct, Object spent);

  /// No description provided for @insBudgetNearTitle.
  ///
  /// In ro, this message translates to:
  /// **'Aproape de buget: {category}'**
  String insBudgetNearTitle(Object category);

  /// No description provided for @insBudgetNearMsg.
  ///
  /// In ro, this message translates to:
  /// **'{spent} din {budget} ({pct}%).'**
  String insBudgetNearMsg(Object budget, Object pct, Object spent);

  /// No description provided for @insSmallTitle.
  ///
  /// In ro, this message translates to:
  /// **'Cheltuielile mici se adună'**
  String get insSmallTitle;

  /// No description provided for @insSmallMsg.
  ///
  /// In ro, this message translates to:
  /// **'{count} plăți sub 100 lei au însumat {total} ({pct}% din total). Încearcă „regula de 24 de ore” pentru cumpărăturile neplanificate.'**
  String insSmallMsg(Object count, Object pct, Object total);

  /// No description provided for @insSavingTitle.
  ///
  /// In ro, this message translates to:
  /// **'Potențial de economisire: ~{amount}/lună'**
  String insSavingTitle(Object amount);

  /// No description provided for @insSavingMsg.
  ///
  /// In ro, this message translates to:
  /// **'Suma estimată din sfaturile de mai jos. Chiar și jumătate din ea înseamnă {yearly} pe an.'**
  String insSavingMsg(Object yearly);

  /// No description provided for @aiErrNoKey.
  ///
  /// In ro, this message translates to:
  /// **'Nu este setată cheia API Anthropic (Setări → AI).'**
  String get aiErrNoKey;

  /// No description provided for @aiErrApi.
  ///
  /// In ro, this message translates to:
  /// **'Eroare API ({code}): {message}'**
  String aiErrApi(Object code, Object message);

  /// No description provided for @aiErrRefusal.
  ///
  /// In ro, this message translates to:
  /// **'Modelul a refuzat cererea. Încearcă din nou mai târziu.'**
  String get aiErrRefusal;

  /// No description provided for @aiErrEmpty.
  ///
  /// In ro, this message translates to:
  /// **'Răspuns gol de la API.'**
  String get aiErrEmpty;

  /// No description provided for @pickStatement.
  ///
  /// In ro, this message translates to:
  /// **'Alege extrasul maib (PDF)'**
  String get pickStatement;

  /// No description provided for @importing.
  ///
  /// In ro, this message translates to:
  /// **'Se importă extrasul…'**
  String get importing;

  /// No description provided for @importFileResult.
  ///
  /// In ro, this message translates to:
  /// **'{period}: {added} noi, {skipped} existente'**
  String importFileResult(Object added, Object period, Object skipped);

  /// No description provided for @importDone.
  ///
  /// In ro, this message translates to:
  /// **'Import terminat'**
  String get importDone;

  /// No description provided for @importNew.
  ///
  /// In ro, this message translates to:
  /// **'Tranzacții noi: {count}'**
  String importNew(Object count);

  /// No description provided for @importSkipped.
  ///
  /// In ro, this message translates to:
  /// **'Deja existente (ignorate): {count}'**
  String importSkipped(Object count);

  /// No description provided for @importMerged.
  ///
  /// In ro, this message translates to:
  /// **'Înlocuite din notificări: {count}'**
  String importMerged(Object count);

  /// No description provided for @addedTxns.
  ///
  /// In ro, this message translates to:
  /// **'Am adăugat {count} tranzacții.'**
  String addedTxns(Object count);

  /// No description provided for @syncErrBusy.
  ///
  /// In ro, this message translates to:
  /// **'Sincronizarea rulează deja.'**
  String get syncErrBusy;

  /// No description provided for @syncErrNotPaired.
  ///
  /// In ro, this message translates to:
  /// **'Telefonul nu este asociat cu PC-ul.'**
  String get syncErrNotPaired;

  /// No description provided for @syncErrNoResponse.
  ///
  /// In ro, this message translates to:
  /// **'PC-ul nu răspunde. Verifică să fie pornită aplicația pe PC și ca telefonul să fie în aceeași rețea Wi-Fi.'**
  String get syncErrNoResponse;

  /// No description provided for @syncErrBadToken.
  ///
  /// In ro, this message translates to:
  /// **'Codul de asociere nu mai e valid. Scanează din nou codul QR de pe PC.'**
  String get syncErrBadToken;

  /// No description provided for @syncErrServer.
  ///
  /// In ro, this message translates to:
  /// **'Eroare server ({code}): {body}'**
  String syncErrServer(Object body, Object code);

  /// No description provided for @syncing.
  ///
  /// In ro, this message translates to:
  /// **'Se sincronizează…'**
  String get syncing;

  /// No description provided for @syncedWithPc.
  ///
  /// In ro, this message translates to:
  /// **'Sincronizat cu PC-ul ({pushed} trimise, {pulled} primite)'**
  String syncedWithPc(Object pulled, Object pushed);

  /// No description provided for @fxNoteApprox.
  ///
  /// In ro, this message translates to:
  /// **'Sumă în {currency}; se corectează la importul extrasului.'**
  String fxNoteApprox(Object currency);

  /// No description provided for @pdfNoText.
  ///
  /// In ro, this message translates to:
  /// **'PDF-ul nu conține text.'**
  String get pdfNoText;

  /// No description provided for @notMaibStatement.
  ///
  /// In ro, this message translates to:
  /// **'Fișierul nu pare a fi un extras de cont maib.'**
  String get notMaibStatement;

  /// No description provided for @noTableHeader.
  ///
  /// In ro, this message translates to:
  /// **'Nu am găsit capul de tabel pe pagina {page}.'**
  String noTableHeader(Object page);

  /// No description provided for @rowSkipped.
  ///
  /// In ro, this message translates to:
  /// **'Rând ignorat ({row}): {error}'**
  String rowSkipped(Object error, Object row);

  /// No description provided for @receiptScan.
  ///
  /// In ro, this message translates to:
  /// **'Fotografiază bonul'**
  String get receiptScan;

  /// No description provided for @receiptScanHint.
  ///
  /// In ro, this message translates to:
  /// **'Plată cash: suma, magazinul și data se completează singure'**
  String get receiptScanHint;

  /// No description provided for @receiptFromGallery.
  ///
  /// In ro, this message translates to:
  /// **'Alege o poză cu bonul din galerie'**
  String get receiptFromGallery;

  /// No description provided for @receiptReading.
  ///
  /// In ro, this message translates to:
  /// **'Se citește bonul…'**
  String get receiptReading;

  /// No description provided for @receiptError.
  ///
  /// In ro, this message translates to:
  /// **'Nu am putut citi poza: {error}'**
  String receiptError(Object error);

  /// No description provided for @receiptNothingFound.
  ///
  /// In ro, this message translates to:
  /// **'Nu am găsit text pe poză. Încearcă din nou, cu bonul drept și bine luminat.'**
  String get receiptNothingFound;

  /// No description provided for @receiptNoTotal.
  ///
  /// In ro, this message translates to:
  /// **'Nu am găsit suma: complet-o manual și verifică restul câmpurilor.'**
  String get receiptNoTotal;

  /// No description provided for @receiptCheck.
  ///
  /// In ro, this message translates to:
  /// **'Verifică datele citite de pe bon, apoi apasă Salvează.'**
  String get receiptCheck;

  /// No description provided for @receiptNote.
  ///
  /// In ro, this message translates to:
  /// **'Produse: {items}'**
  String receiptNote(Object items);

  /// No description provided for @updateTitle.
  ///
  /// In ro, this message translates to:
  /// **'Actualizări'**
  String get updateTitle;

  /// No description provided for @updateInstalled.
  ///
  /// In ro, this message translates to:
  /// **'Versiunea instalată: {version}'**
  String updateInstalled(Object version);

  /// No description provided for @updateCheck.
  ///
  /// In ro, this message translates to:
  /// **'Verifică actualizări'**
  String get updateCheck;

  /// No description provided for @updateChecking.
  ///
  /// In ro, this message translates to:
  /// **'Se verifică…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In ro, this message translates to:
  /// **'Ai cea mai nouă versiune.'**
  String get updateUpToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In ro, this message translates to:
  /// **'Versiune nouă disponibilă: {version}'**
  String updateAvailable(Object version);

  /// No description provided for @updateDialogBody.
  ///
  /// In ro, this message translates to:
  /// **'Actualizezi acum? Datele tale rămân neschimbate.'**
  String get updateDialogBody;

  /// No description provided for @updateNow.
  ///
  /// In ro, this message translates to:
  /// **'Actualizează'**
  String get updateNow;

  /// No description provided for @updateLater.
  ///
  /// In ro, this message translates to:
  /// **'Mai târziu'**
  String get updateLater;

  /// No description provided for @updateDownloading.
  ///
  /// In ro, this message translates to:
  /// **'Se descarcă actualizarea…'**
  String get updateDownloading;

  /// No description provided for @updateInstalling.
  ///
  /// In ro, this message translates to:
  /// **'Confirmă instalarea în fereastra care s-a deschis.'**
  String get updateInstalling;

  /// No description provided for @updateAllowInstall.
  ///
  /// In ro, this message translates to:
  /// **'Permite „Instalare aplicații necunoscute” pentru Finanțe, apoi apasă din nou Actualizează.'**
  String get updateAllowInstall;

  /// No description provided for @updateFailed.
  ///
  /// In ro, this message translates to:
  /// **'Actualizarea nu a reușit: {error}'**
  String updateFailed(Object error);

  /// No description provided for @updateYourVersion.
  ///
  /// In ro, this message translates to:
  /// **'Versiunea ta: {version}'**
  String updateYourVersion(Object version);

  /// No description provided for @notifRestrictedHelp.
  ///
  /// In ro, this message translates to:
  /// **'Dacă Android arată „Setare restricționată”: Setări → Aplicații → Finanțe → ⋮ (sus, dreapta) → „Permite setările restricționate”, apoi apasă din nou Permite.'**
  String get notifRestrictedHelp;

  /// No description provided for @catSalary.
  ///
  /// In ro, this message translates to:
  /// **'Salariu'**
  String get catSalary;

  /// No description provided for @catReceived.
  ///
  /// In ro, this message translates to:
  /// **'Transferuri primite'**
  String get catReceived;

  /// No description provided for @catSent.
  ///
  /// In ro, this message translates to:
  /// **'Trimise altor persoane'**
  String get catSent;

  /// No description provided for @fromIncome.
  ///
  /// In ro, this message translates to:
  /// **'Din venituri'**
  String get fromIncome;

  /// No description provided for @incomeSpentShare.
  ///
  /// In ro, this message translates to:
  /// **'Ai cheltuit {percent} din venituri.'**
  String incomeSpentShare(Object percent);

  /// No description provided for @spentMoreThanIncome.
  ///
  /// In ro, this message translates to:
  /// **'Ai cheltuit cu {amount} mai mult decât ai primit.'**
  String spentMoreThanIncome(Object amount);

  /// No description provided for @leftFromIncome.
  ///
  /// In ro, this message translates to:
  /// **'Rămas'**
  String get leftFromIncome;

  /// No description provided for @otherIncome.
  ///
  /// In ro, this message translates to:
  /// **'Alte venituri'**
  String get otherIncome;

  /// No description provided for @incomeWentTo.
  ///
  /// In ro, this message translates to:
  /// **'Pe ce s-au dus veniturile'**
  String get incomeWentTo;

  /// No description provided for @salaryAmount.
  ///
  /// In ro, this message translates to:
  /// **'salariu {amount}'**
  String salaryAmount(Object amount);

  /// No description provided for @incomeVsExpenses.
  ///
  /// In ro, this message translates to:
  /// **'Venituri și cheltuieli'**
  String get incomeVsExpenses;

  /// No description provided for @syncErrUntrusted.
  ///
  /// In ro, this message translates to:
  /// **'Un dispozitiv din rețea răspunde în locul PC-ului, dar nu poate dovedi că este PC-ul asociat. Datele nu au fost trimise. Scanează din nou codul QR de pe PC.'**
  String get syncErrUntrusted;

  /// No description provided for @diagnosticModeUntil.
  ///
  /// In ro, this message translates to:
  /// **'Pornit până la {time}.'**
  String diagnosticModeUntil(Object time);

  /// No description provided for @syncErrPairingClosed.
  ///
  /// In ro, this message translates to:
  /// **'PC-ul nu acceptă acum telefoane noi. Pe PC deschide Setări → Arată codul QR și încearcă din nou.'**
  String get syncErrPairingClosed;

  /// No description provided for @syncErrDeviceRevoked.
  ///
  /// In ro, this message translates to:
  /// **'PC-ul nu mai recunoaște acest telefon. Pe PC deschide Arată codul QR, apoi pe telefon scanează-l din nou.'**
  String get syncErrDeviceRevoked;

  /// No description provided for @pairedDevices.
  ///
  /// In ro, this message translates to:
  /// **'Telefoane asociate'**
  String get pairedDevices;

  /// No description provided for @noPairedDevices.
  ///
  /// In ro, this message translates to:
  /// **'Niciun telefon asociat încă.'**
  String get noPairedDevices;

  /// No description provided for @removeDevice.
  ///
  /// In ro, this message translates to:
  /// **'Elimină telefonul'**
  String get removeDevice;

  /// No description provided for @pairingWindowHelp.
  ///
  /// In ro, this message translates to:
  /// **'Un telefon nou se poate asocia doar cât timp codul QR e afișat aici (cel mult 10 minute).'**
  String get pairingWindowHelp;

  /// No description provided for @deviceAdded.
  ///
  /// In ro, this message translates to:
  /// **'asociat: {time}'**
  String deviceAdded(Object time);

  /// No description provided for @notifTextNotSaved.
  ///
  /// In ro, this message translates to:
  /// **'(nu e plată: textul nu se păstrează)'**
  String get notifTextNotSaved;

  /// No description provided for @updateWrongSigner.
  ///
  /// In ro, this message translates to:
  /// **'Actualizarea nu e semnată de același autor ca aplicația instalată, așa că nu a fost instalată.'**
  String get updateWrongSigner;

  /// No description provided for @moduleFinance.
  ///
  /// In ro, this message translates to:
  /// **'Finanțe'**
  String get moduleFinance;

  /// No description provided for @moduleNutrition.
  ///
  /// In ro, this message translates to:
  /// **'Alimentație'**
  String get moduleNutrition;

  /// No description provided for @navHome.
  ///
  /// In ro, this message translates to:
  /// **'Acasă'**
  String get navHome;

  /// No description provided for @navToday.
  ///
  /// In ro, this message translates to:
  /// **'Azi'**
  String get navToday;

  /// No description provided for @navHistory.
  ///
  /// In ro, this message translates to:
  /// **'Istoric'**
  String get navHistory;

  /// No description provided for @navWeight.
  ///
  /// In ro, this message translates to:
  /// **'Greutate'**
  String get navWeight;

  /// No description provided for @navProfile.
  ///
  /// In ro, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @hubFinanceEmpty.
  ///
  /// In ro, this message translates to:
  /// **'Importă un extras ca să vezi cheltuielile'**
  String get hubFinanceEmpty;

  /// No description provided for @hubSpentThisMonth.
  ///
  /// In ro, this message translates to:
  /// **'Cheltuit luna aceasta: {amount}'**
  String hubSpentThisMonth(Object amount);

  /// No description provided for @hubNutritionEmpty.
  ///
  /// In ro, this message translates to:
  /// **'Calorii, greutate și sfaturi de alimentație'**
  String get hubNutritionEmpty;

  /// No description provided for @hubKcalToday.
  ///
  /// In ro, this message translates to:
  /// **'Azi: {kcal} kcal'**
  String hubKcalToday(Object kcal);

  /// No description provided for @hubKcalOfTarget.
  ///
  /// In ro, this message translates to:
  /// **'Azi: {kcal} din {target} kcal'**
  String hubKcalOfTarget(Object kcal, Object target);

  /// No description provided for @hubWeight.
  ///
  /// In ro, this message translates to:
  /// **'Greutate: {weight}'**
  String hubWeight(Object weight);

  /// No description provided for @today.
  ///
  /// In ro, this message translates to:
  /// **'Azi'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In ro, this message translates to:
  /// **'Ieri'**
  String get yesterday;

  /// No description provided for @mealBreakfast.
  ///
  /// In ro, this message translates to:
  /// **'Mic dejun'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In ro, this message translates to:
  /// **'Prânz'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In ro, this message translates to:
  /// **'Cină'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In ro, this message translates to:
  /// **'Gustări'**
  String get mealSnack;

  /// No description provided for @mealEmpty.
  ///
  /// In ro, this message translates to:
  /// **'Nimic notat încă'**
  String get mealEmpty;

  /// No description provided for @kcalLeft.
  ///
  /// In ro, this message translates to:
  /// **'Mai poți mânca {kcal} kcal'**
  String kcalLeft(Object kcal);

  /// No description provided for @kcalOver.
  ///
  /// In ro, this message translates to:
  /// **'Ai depășit ținta cu {kcal} kcal'**
  String kcalOver(Object kcal);

  /// No description provided for @kcalEaten.
  ///
  /// In ro, this message translates to:
  /// **'Ai mâncat {kcal} kcal'**
  String kcalEaten(Object kcal);

  /// No description provided for @proteinLabel.
  ///
  /// In ro, this message translates to:
  /// **'Proteine'**
  String get proteinLabel;

  /// No description provided for @fatLabel.
  ///
  /// In ro, this message translates to:
  /// **'Grăsimi'**
  String get fatLabel;

  /// No description provided for @carbsLabel.
  ///
  /// In ro, this message translates to:
  /// **'Carbohidrați'**
  String get carbsLabel;

  /// No description provided for @kcalLabel.
  ///
  /// In ro, this message translates to:
  /// **'Calorii'**
  String get kcalLabel;

  /// No description provided for @macrosLine.
  ///
  /// In ro, this message translates to:
  /// **'Proteine {p} g · Grăsimi {f} g · Carbohidrați {c} g'**
  String macrosLine(Object p, Object f, Object c);

  /// No description provided for @profileNeededTitle.
  ///
  /// In ro, this message translates to:
  /// **'Completează profilul'**
  String get profileNeededTitle;

  /// No description provided for @profileNeededBody.
  ///
  /// In ro, this message translates to:
  /// **'Înălțimea, vârsta și greutatea sunt necesare pentru ținta zilnică de calorii.'**
  String get profileNeededBody;

  /// No description provided for @addFoodTo.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă la {meal}'**
  String addFoodTo(Object meal);

  /// No description provided for @newFood.
  ///
  /// In ro, this message translates to:
  /// **'Aliment nou'**
  String get newFood;

  /// No description provided for @searchFoodHint.
  ///
  /// In ro, this message translates to:
  /// **'Caută: ou, mămăligă, pâine…'**
  String get searchFoodHint;

  /// No description provided for @foodNotFoundAdd.
  ///
  /// In ro, this message translates to:
  /// **'Nu am găsit „{query}”. Adaugă-l'**
  String foodNotFoundAdd(Object query);

  /// No description provided for @kcalPer100.
  ///
  /// In ro, this message translates to:
  /// **'{kcal} kcal/100 g'**
  String kcalPer100(Object kcal);

  /// No description provided for @myFood.
  ///
  /// In ro, this message translates to:
  /// **'al meu'**
  String get myFood;

  /// No description provided for @quantityUnits.
  ///
  /// In ro, this message translates to:
  /// **'Bucăți / porții'**
  String get quantityUnits;

  /// No description provided for @quantityGrams.
  ///
  /// In ro, this message translates to:
  /// **'Grame'**
  String get quantityGrams;

  /// No description provided for @foodName.
  ///
  /// In ro, this message translates to:
  /// **'Denumire'**
  String get foodName;

  /// No description provided for @valuesPer100Hint.
  ///
  /// In ro, this message translates to:
  /// **'Valorile la 100 g, de pe etichetă.'**
  String get valuesPer100Hint;

  /// No description provided for @portionName.
  ///
  /// In ro, this message translates to:
  /// **'Porție (opțional)'**
  String get portionName;

  /// No description provided for @portionNameHint.
  ///
  /// In ro, this message translates to:
  /// **'ex. buc.'**
  String get portionNameHint;

  /// No description provided for @portionGrams.
  ///
  /// In ro, this message translates to:
  /// **'Grame/porție'**
  String get portionGrams;

  /// No description provided for @profileTitle.
  ///
  /// In ro, this message translates to:
  /// **'Datele mele'**
  String get profileTitle;

  /// No description provided for @sexMale.
  ///
  /// In ro, this message translates to:
  /// **'Bărbat'**
  String get sexMale;

  /// No description provided for @sexFemale.
  ///
  /// In ro, this message translates to:
  /// **'Femeie'**
  String get sexFemale;

  /// No description provided for @birthYear.
  ///
  /// In ro, this message translates to:
  /// **'Anul nașterii'**
  String get birthYear;

  /// No description provided for @heightLabel.
  ///
  /// In ro, this message translates to:
  /// **'Înălțime'**
  String get heightLabel;

  /// No description provided for @currentWeight.
  ///
  /// In ro, this message translates to:
  /// **'Greutatea actuală'**
  String get currentWeight;

  /// No description provided for @targetWeight.
  ///
  /// In ro, this message translates to:
  /// **'Greutatea dorită'**
  String get targetWeight;

  /// No description provided for @activityLabel.
  ///
  /// In ro, this message translates to:
  /// **'Activitate fizică'**
  String get activityLabel;

  /// No description provided for @activitySedentary.
  ///
  /// In ro, this message translates to:
  /// **'Sedentar (birou, puțină mișcare)'**
  String get activitySedentary;

  /// No description provided for @activityLight.
  ///
  /// In ro, this message translates to:
  /// **'Ușoară (sport 1–3 ori/săpt.)'**
  String get activityLight;

  /// No description provided for @activityModerate.
  ///
  /// In ro, this message translates to:
  /// **'Moderată (sport 3–5 ori/săpt.)'**
  String get activityModerate;

  /// No description provided for @activityHigh.
  ///
  /// In ro, this message translates to:
  /// **'Ridicată (sport zilnic / muncă fizică)'**
  String get activityHigh;

  /// No description provided for @paceLabel.
  ///
  /// In ro, this message translates to:
  /// **'Ritm de slăbire pe săptămână'**
  String get paceLabel;

  /// No description provided for @paceKeep.
  ///
  /// In ro, this message translates to:
  /// **'Menținere'**
  String get paceKeep;

  /// No description provided for @profileSaved.
  ///
  /// In ro, this message translates to:
  /// **'Profil salvat'**
  String get profileSaved;

  /// No description provided for @dailyTarget.
  ///
  /// In ro, this message translates to:
  /// **'Ținta zilnică'**
  String get dailyTarget;

  /// No description provided for @maintenanceLine.
  ///
  /// In ro, this message translates to:
  /// **'Menținere: {kcal} kcal · Metabolism bazal: {bmr} kcal'**
  String maintenanceLine(Object kcal, Object bmr);

  /// No description provided for @bmiLine.
  ///
  /// In ro, this message translates to:
  /// **'IMC: {bmi}'**
  String bmiLine(Object bmi);

  /// No description provided for @underweightWarning.
  ///
  /// In ro, this message translates to:
  /// **'IMC-ul e sub 18,5: nu se recomandă deficit caloric. Discută cu un medic.'**
  String get underweightWarning;

  /// No description provided for @targetClamped.
  ///
  /// In ro, this message translates to:
  /// **'Ținta a fost ridicată la minimul sigur de calorii; slăbirea va fi mai lentă.'**
  String get targetClamped;

  /// No description provided for @myFoods.
  ///
  /// In ro, this message translates to:
  /// **'Alimentele mele'**
  String get myFoods;

  /// No description provided for @myFoodsEmpty.
  ///
  /// In ro, this message translates to:
  /// **'Alimentele adăugate de tine apar aici.'**
  String get myFoodsEmpty;

  /// No description provided for @nutritionDisclaimer.
  ///
  /// In ro, this message translates to:
  /// **'Calculele și sfaturile sunt orientative, nu sfat medical. Valorile alimentelor sunt aproximative.'**
  String get nutritionDisclaimer;

  /// No description provided for @addWeight.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă greutate'**
  String get addWeight;

  /// No description provided for @noWeightsTitle.
  ///
  /// In ro, this message translates to:
  /// **'Nicio greutate notată'**
  String get noWeightsTitle;

  /// No description provided for @noWeightsBody.
  ///
  /// In ro, this message translates to:
  /// **'Cântărește-te dimineața, înainte de micul dejun, pentru valori comparabile.'**
  String get noWeightsBody;

  /// No description provided for @weightTrendLine.
  ///
  /// In ro, this message translates to:
  /// **'Media pe 7 zile: {weight}'**
  String weightTrendLine(Object weight);

  /// No description provided for @weightLossRate.
  ///
  /// In ro, this message translates to:
  /// **'Scazi cu {kg} kg pe săptămână'**
  String weightLossRate(Object kg);

  /// No description provided for @weightGainRate.
  ///
  /// In ro, this message translates to:
  /// **'Crești cu {kg} kg pe săptămână'**
  String weightGainRate(Object kg);

  /// No description provided for @targetWeightLine.
  ///
  /// In ro, this message translates to:
  /// **'Ținta: {weight}'**
  String targetWeightLine(Object weight);

  /// No description provided for @targetEta.
  ///
  /// In ro, this message translates to:
  /// **'Ținta {weight}: estimat pe {date}'**
  String targetEta(Object weight, Object date);

  /// No description provided for @weightChart.
  ///
  /// In ro, this message translates to:
  /// **'Evoluție'**
  String get weightChart;

  /// No description provided for @weightHistory.
  ///
  /// In ro, this message translates to:
  /// **'Măsurători'**
  String get weightHistory;

  /// No description provided for @lastNDays.
  ///
  /// In ro, this message translates to:
  /// **'Ultimele {n} zile'**
  String lastNDays(Object n);

  /// No description provided for @kcalPerDay.
  ///
  /// In ro, this message translates to:
  /// **'Calorii pe zi'**
  String get kcalPerDay;

  /// No description provided for @periodAverages.
  ///
  /// In ro, this message translates to:
  /// **'Media zilelor notate'**
  String get periodAverages;

  /// No description provided for @noFoodLogged.
  ///
  /// In ro, this message translates to:
  /// **'Nicio masă notată în această perioadă.'**
  String get noFoodLogged;

  /// No description provided for @avgKcalLine.
  ///
  /// In ro, this message translates to:
  /// **'Media: {kcal} kcal (ținta {target})'**
  String avgKcalLine(Object kcal, Object target);

  /// No description provided for @daysLogged.
  ///
  /// In ro, this message translates to:
  /// **'Zile notate: {n} din {total}'**
  String daysLogged(Object n, Object total);

  /// No description provided for @nutritionInsightsIntro.
  ///
  /// In ro, this message translates to:
  /// **'Sfaturi pe baza ultimelor 7 zile notate (fără ziua de azi).'**
  String get nutritionInsightsIntro;

  /// No description provided for @nInsProfileTitle.
  ///
  /// In ro, this message translates to:
  /// **'Completează profilul'**
  String get nInsProfileTitle;

  /// No description provided for @nInsProfileBody.
  ///
  /// In ro, this message translates to:
  /// **'Fără profil și greutate nu pot calcula ținta zilnică de calorii.'**
  String get nInsProfileBody;

  /// No description provided for @nInsLogMoreTitle.
  ///
  /// In ro, this message translates to:
  /// **'Notează mai des'**
  String get nInsLogMoreTitle;

  /// No description provided for @nInsLogMoreBody.
  ///
  /// In ro, this message translates to:
  /// **'Ai notat mesele în {days} din ultimele 7 zile. Sfaturile devin precise de la 3–4 zile notate complet.'**
  String nInsLogMoreBody(Object days);

  /// No description provided for @nInsTooLowTitle.
  ///
  /// In ro, this message translates to:
  /// **'Mănânci prea puțin'**
  String get nInsTooLowTitle;

  /// No description provided for @nInsTooLowBody.
  ///
  /// In ro, this message translates to:
  /// **'Media e {kcal} kcal/zi, sub minimul sigur de {min} kcal. Deficitul prea mare încetinește metabolismul și pierzi masă musculară.'**
  String nInsTooLowBody(Object kcal, Object min);

  /// No description provided for @nInsOverTitle.
  ///
  /// In ro, this message translates to:
  /// **'Peste țintă'**
  String get nInsOverTitle;

  /// No description provided for @nInsOverBody.
  ///
  /// In ro, this message translates to:
  /// **'Media e {kcal} kcal/zi, ținta {target}. Surplusul înseamnă cam {grams} g în plus pe săptămână.'**
  String nInsOverBody(Object kcal, Object target, Object grams);

  /// No description provided for @nInsOnTargetTitle.
  ///
  /// In ro, this message translates to:
  /// **'În țintă'**
  String get nInsOnTargetTitle;

  /// No description provided for @nInsOnTargetBody.
  ///
  /// In ro, this message translates to:
  /// **'Media de {kcal} kcal/zi e aproape de ținta de {target}. Continuă așa!'**
  String nInsOnTargetBody(Object kcal, Object target);

  /// No description provided for @nInsProteinTitle.
  ///
  /// In ro, this message translates to:
  /// **'Prea puține proteine'**
  String get nInsProteinTitle;

  /// No description provided for @nInsProteinBody.
  ///
  /// In ro, this message translates to:
  /// **'Media e {protein} g/zi, ținta {target} g. Proteinele țin de foame și păstrează mușchii. Idei: {foods}.'**
  String nInsProteinBody(Object protein, Object target, Object foods);

  /// No description provided for @nInsSweetsTitle.
  ///
  /// In ro, this message translates to:
  /// **'Multe dulciuri'**
  String get nInsSweetsTitle;

  /// No description provided for @nInsSweetsBody.
  ///
  /// In ro, this message translates to:
  /// **'Dulciurile și băuturile dulci dau {share} din calorii. Încearcă fructe sau iaurt în loc.'**
  String nInsSweetsBody(Object share);

  /// No description provided for @nInsAlcoholTitle.
  ///
  /// In ro, this message translates to:
  /// **'Calorii din alcool'**
  String get nInsAlcoholTitle;

  /// No description provided for @nInsAlcoholBody.
  ///
  /// In ro, this message translates to:
  /// **'Alcoolul dă {share} din calorii și stimulează apetitul.'**
  String nInsAlcoholBody(Object share);

  /// No description provided for @nInsSnacksTitle.
  ///
  /// In ro, this message translates to:
  /// **'Multe gustări'**
  String get nInsSnacksTitle;

  /// No description provided for @nInsSnacksBody.
  ///
  /// In ro, this message translates to:
  /// **'Gustările dau {share} din calorii. Mesele principale mai sățioase reduc ronțăitul.'**
  String nInsSnacksBody(Object share);

  /// No description provided for @nInsProduceTitle.
  ///
  /// In ro, this message translates to:
  /// **'Mai multe legume și fructe'**
  String get nInsProduceTitle;

  /// No description provided for @nInsProduceBody.
  ///
  /// In ro, this message translates to:
  /// **'Media e {grams} g/zi; recomandarea e de cel puțin 400 g. Au puține calorii și sățiază.'**
  String nInsProduceBody(Object grams);

  /// No description provided for @nInsPlateauTitle.
  ///
  /// In ro, this message translates to:
  /// **'Greutatea stagnează'**
  String get nInsPlateauTitle;

  /// No description provided for @nInsPlateauBody.
  ///
  /// In ro, this message translates to:
  /// **'Media pe 7 zile n-a scăzut în ultimele 2 săptămâni. Verifică porțiile (cântărește-le) și notează și băuturile.'**
  String get nInsPlateauBody;

  /// No description provided for @mealPlanTitle.
  ///
  /// In ro, this message translates to:
  /// **'Plan de mese de la Claude'**
  String get mealPlanTitle;

  /// No description provided for @mealPlanHelp.
  ///
  /// In ro, this message translates to:
  /// **'Trimite ținta, mediile pe 7 zile, alimentele frecvente și bugetul pentru produse și primești un plan pe 3 zile cu listă de cumpărături. Vezi exact ce se trimite înainte.'**
  String get mealPlanHelp;

  /// No description provided for @mealPlanNoKey.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă o cheie API Anthropic în Finanțe → Setări → Sfaturi AI ca să primești un plan de mese.'**
  String get mealPlanNoKey;

  /// No description provided for @mealPlanAsk.
  ///
  /// In ro, this message translates to:
  /// **'Cere un plan de mese'**
  String get mealPlanAsk;

  /// No description provided for @mealPlanSendTitle.
  ///
  /// In ro, this message translates to:
  /// **'Se trimit aceste date'**
  String get mealPlanSendTitle;

  /// No description provided for @mealPlanSendBody.
  ///
  /// In ro, this message translates to:
  /// **'Doar agregate, fără nume, contacte sau date bancare:'**
  String get mealPlanSendBody;

  /// No description provided for @send.
  ///
  /// In ro, this message translates to:
  /// **'Trimite'**
  String get send;

  /// No description provided for @hubLeftFromIncome.
  ///
  /// In ro, this message translates to:
  /// **'Rămas din venit: {amount}'**
  String hubLeftFromIncome(Object amount);

  /// No description provided for @updateManualTitle.
  ///
  /// In ro, this message translates to:
  /// **'Instalează manual actualizarea'**
  String get updateManualTitle;

  /// No description provided for @updateManualBody.
  ///
  /// In ro, this message translates to:
  /// **'Versiunea de pe acest PC nu e semnată la fel ca actualizarea (de exemplu, e o versiune de test), așa că nu o instalez automat. Installerul e descărcat: deschide folderul și rulează fișierul selectat. Dacă Windows îl blochează, descarcă-l de pe pagina de release.'**
  String get updateManualBody;

  /// No description provided for @updateShowInstaller.
  ///
  /// In ro, this message translates to:
  /// **'Deschide folderul'**
  String get updateShowInstaller;

  /// No description provided for @ownAccountsTitle.
  ///
  /// In ro, this message translates to:
  /// **'Cardurile și conturile mele'**
  String get ownAccountsTitle;

  /// No description provided for @ownAccountsHint.
  ///
  /// In ro, this message translates to:
  /// **'Banii mutați între ele sunt transferuri, nu venituri sau cheltuieli. Se adaugă singure din extrase. Plățile cu alte carduri (de ex. Revolut) nu se socotesc.'**
  String get ownAccountsHint;

  /// No description provided for @ownAccountsEmpty.
  ///
  /// In ro, this message translates to:
  /// **'Încă niciunul: importă un extras sau adaugă un card.'**
  String get ownAccountsEmpty;

  /// No description provided for @ownCardLabel.
  ///
  /// In ro, this message translates to:
  /// **'Card •••• {last4}'**
  String ownCardLabel(Object last4);

  /// No description provided for @ownAccountLabel.
  ///
  /// In ro, this message translates to:
  /// **'Cont {number}'**
  String ownAccountLabel(Object number);

  /// No description provided for @ownAddCard.
  ///
  /// In ro, this message translates to:
  /// **'Adaugă card'**
  String get ownAddCard;

  /// No description provided for @ownAddCardHint.
  ///
  /// In ro, this message translates to:
  /// **'Ultimele 4 cifre ale cardului'**
  String get ownAddCardHint;

  /// No description provided for @reconcileTitle.
  ///
  /// In ro, this message translates to:
  /// **'Verifică și corectează datele'**
  String get reconcileTitle;

  /// No description provided for @reconcileSubtitle.
  ///
  /// In ro, this message translates to:
  /// **'Scoate dublurile și pune transferurile între cardurile tale la Transferuri'**
  String get reconcileSubtitle;

  /// No description provided for @reconcileNothing.
  ///
  /// In ro, this message translates to:
  /// **'Totul e în ordine: nimic de corectat.'**
  String get reconcileNothing;

  /// No description provided for @reconcileDone.
  ///
  /// In ro, this message translates to:
  /// **'Dubluri scoase: {duplicates}. Transferuri între cardurile tale: {transfers}.'**
  String reconcileDone(Object duplicates, Object transfers);

  /// No description provided for @importDuplicatesRemoved.
  ///
  /// In ro, this message translates to:
  /// **'Dubluri scoase: {count}'**
  String importDuplicatesRemoved(Object count);

  /// No description provided for @importOwnTransfers.
  ///
  /// In ro, this message translates to:
  /// **'Transferuri între cardurile tale: {count}'**
  String importOwnTransfers(Object count);

  /// No description provided for @foreignCardsTitle.
  ///
  /// In ro, this message translates to:
  /// **'Alte carduri (nu se socotesc)'**
  String get foreignCardsTitle;

  /// No description provided for @foreignCardsHint.
  ///
  /// In ro, this message translates to:
  /// **'Plățile cu aceste carduri, văzute în notificări, nu intră în cheltuieli. Atinge unul dacă e totuși al tău.'**
  String get foreignCardsHint;

  /// No description provided for @foreignCardAcceptTitle.
  ///
  /// In ro, this message translates to:
  /// **'Cardul •••• {last4} e al tău?'**
  String foreignCardAcceptTitle(Object last4);

  /// No description provided for @foreignCardAcceptBody.
  ///
  /// In ro, this message translates to:
  /// **'Intră în lista cardurilor tale, iar plățile lui vor fi socotite din nou.'**
  String get foreignCardAcceptBody;

  /// No description provided for @foreignCardAccept.
  ///
  /// In ro, this message translates to:
  /// **'E al meu'**
  String get foreignCardAccept;

  /// No description provided for @reconcileForeign.
  ///
  /// In ro, this message translates to:
  /// **'Plăți cu alte carduri scoase: {count}'**
  String reconcileForeign(Object count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ro', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ro':
      return AppLocalizationsRo();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
