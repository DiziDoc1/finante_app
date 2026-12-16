// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class AppLocalizationsRo extends AppLocalizations {
  AppLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get appTitle => 'Finanțe';

  @override
  String get currencyLei => 'lei';

  @override
  String get prevMonth => 'Luna anterioară';

  @override
  String get nextMonth => 'Luna următoare';

  @override
  String get uncategorized => 'Necategorisit';

  @override
  String get navDashboard => 'Panou';

  @override
  String get navTransactions => 'Tranzacții';

  @override
  String get navStats => 'Statistici';

  @override
  String get navInsights => 'Sfaturi';

  @override
  String get navSettings => 'Setări';

  @override
  String get catSport => 'Sport';

  @override
  String get catAuto => 'Automobil';

  @override
  String get catFuel => 'Combustibil';

  @override
  String get catParts => 'Piese / Accesorii';

  @override
  String get catCarService => 'Spălătorie / Service';

  @override
  String get catFood => 'Produse';

  @override
  String get catFun => 'Divertisment';

  @override
  String get catRestaurants => 'Restaurante & Cafenele';

  @override
  String get catGambling => 'Jocuri de noroc';

  @override
  String get catStreaming => 'Streaming & Aplicații';

  @override
  String get catBills => 'Facturi & Abonamente';

  @override
  String get catOther => 'Altele';

  @override
  String get catShopping => 'Cumpărături (haine, cărți, online)';

  @override
  String get catCare => 'Sănătate & Îngrijire';

  @override
  String get catCash => 'Numerar (ATM)';

  @override
  String get catCredit => 'Credite & Comisioane';

  @override
  String get catIncome => 'Venituri';

  @override
  String get catTransfer => 'Transferuri';

  @override
  String get language => 'Limbă';

  @override
  String get languageSubtitle => 'Limba interfeței aplicației';

  @override
  String movedToMonth(Object month) {
    return 'Am deschis luna $month, unde sunt datele importate.';
  }

  @override
  String goToLatestMonth(Object month) {
    return 'Mergi la ultima lună cu date ($month)';
  }

  @override
  String get noDataThisMonth => 'Nicio tranzacție în această lună';

  @override
  String get cancel => 'Anulează';

  @override
  String get save => 'Salvează';

  @override
  String get delete => 'Șterge';

  @override
  String get change => 'Schimbă';

  @override
  String get add => 'Adaugă';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Închide';

  @override
  String get all => 'Toate';

  @override
  String get settingsData => 'Date';

  @override
  String get importStatementTitle => 'Importă extras maib (PDF)';

  @override
  String get importStatementSubtitle =>
      'Poți selecta mai multe luni deodată. Re-importul aceluiași extras nu creează dubluri.';

  @override
  String get categoriesAndBudgets => 'Categorii și bugete';

  @override
  String get categoryRules => 'Reguli de categorizare';

  @override
  String get categoryRulesSubtitle => 'Ce cuvinte duc la ce categorie';

  @override
  String get settingsAbout => 'Despre';

  @override
  String settingsDbPath(Object path) {
    return 'Baza de date: $path\nFă o copie a acestui fișier ca backup.';
  }

  @override
  String get aiTitle => 'Sfaturi AI (opțional)';

  @override
  String get aiDescription =>
      'Cu o cheie API Anthropic (console.anthropic.com), ecranul Sfaturi poate cere de la Claude un plan personalizat de economisire. Se trimit doar totaluri pe categorii și nume de comercianți. Costul este de câțiva cenți per analiză.';

  @override
  String get aiKeySaved => 'Cheie salvată';

  @override
  String get aiNoKey => 'Nicio cheie';

  @override
  String get aiKeyDialogTitle => 'Cheie API Anthropic';

  @override
  String get aiKeySavedSnack => 'Cheia a fost salvată în siguranță.';

  @override
  String get aiAddKey => 'Adaugă cheie';

  @override
  String get syncWithPhone => 'Sincronizare cu telefonul';

  @override
  String serverRunning(Object port) {
    return 'Serverul rulează pe portul $port';
  }

  @override
  String get serverStopped => 'Serverul este oprit';

  @override
  String addresses(Object list) {
    return 'Adrese: $list';
  }

  @override
  String lastSync(Object time) {
    return 'Ultima sincronizare: $time';
  }

  @override
  String get start => 'Pornește';

  @override
  String get syncDesktopHelp =>
      'Pe telefon: Setări → Sincronizare → Scanează codul QR. Telefonul și PC-ul trebuie să fie în aceeași rețea Wi-Fi. La prima pornire, Windows poate cere permisiunea în Firewall: alege „Rețele private”.';

  @override
  String get hideQr => 'Ascunde codul QR';

  @override
  String get showQr => 'Arată codul QR';

  @override
  String get newCodeTitle => 'Generezi un cod nou?';

  @override
  String get newCodeMessage =>
      'Telefoanele asociate deja vor trebui să scaneze din nou codul QR.';

  @override
  String get generate => 'Generează';

  @override
  String get newCode => 'Cod nou';

  @override
  String manualPairInfo(Object host, Object token) {
    return 'Manual: adresa $host, cod $token';
  }

  @override
  String get pairedNoResponse =>
      'Asociat, dar PC-ul nu răspunde acum. Verifică Wi-Fi-ul.';

  @override
  String pairedSyncing(Object host) {
    return 'Asociat cu PC-ul ($host). Se sincronizează…';
  }

  @override
  String get syncWithPc => 'Sincronizare cu PC-ul';

  @override
  String get pairedWithPc => 'Asociat cu PC-ul';

  @override
  String get notPaired => 'Neasociat';

  @override
  String get phoneNotPairedHelp =>
      'Baza de date principală este pe PC. Asociază telefonul ca să trimită acolo plățile din notificări.';

  @override
  String get unknownQr => 'Cod QR necunoscut.';

  @override
  String get scanAgain => 'Scanează din nou';

  @override
  String get scanQr => 'Scanează codul QR';

  @override
  String get enterManually => 'Introdu manual';

  @override
  String get syncNow => 'Sincronizează acum';

  @override
  String get unpair => 'Dezasociază';

  @override
  String get manualPairTitle => 'Asociere manuală';

  @override
  String get manualPairHelp => 'Datele apar pe PC sub codul QR.';

  @override
  String get pcAddressLabel => 'Adresa PC (ex. 192.168.1.20)';

  @override
  String get codeLabel => 'Cod';

  @override
  String get pair => 'Asociază';

  @override
  String get scanPcCode => 'Scanează codul de pe PC';

  @override
  String get bankNotifications => 'Notificări bancare';

  @override
  String get notifAccessGranted => 'Acces la notificări: permis';

  @override
  String get notifAccessDenied => 'Acces la notificări: nepermis';

  @override
  String get notifAccessHelp =>
      'Aplicația citește doar notificările de la aplicațiile din lista de mai jos (Google Wallet, maib) și extrage suma și comerciantul.';

  @override
  String get allow => 'Permite';

  @override
  String get watchedApps => 'Aplicații urmărite';

  @override
  String get appPackage => 'Pachet aplicație';

  @override
  String get appPackageHint => 'ex. md.maib.mobile';

  @override
  String get diagnosticMode => 'Mod diagnostic';

  @override
  String get diagnosticModeHelp =>
      'Salvează notificările de la orice aplicație, ca să afli numele pachetului băncii. Se oprește singur după 30 de minute; notificările nerecunoscute se șterg după 7 zile.';

  @override
  String get recentNotifications => 'Ultimele notificări primite';

  @override
  String get receivedNotifications => 'Notificări primite';

  @override
  String get checkNow => 'Verifică acum';

  @override
  String newFromNotifications(Object count) {
    return '$count tranzacții noi din notificări.';
  }

  @override
  String get noNotificationsYet => 'Nicio notificare încă';

  @override
  String get noNotificationsHelp =>
      'Fă o plată cu cardul sau cu Google Pay. Notificarea va apărea aici.';

  @override
  String get noTitle => '(fără titlu)';

  @override
  String get category => 'Categorie';

  @override
  String get categoriesHelp =>
      'Atinge o categorie ca s-o redenumești, să-i schimbi culoarea sau să-i setezi un buget lunar. Categoriile „Venituri” și „Transferuri” nu intră în totalul cheltuielilor.';

  @override
  String get kindIncome => 'venit';

  @override
  String get kindTransfer => 'transfer (exclus din cheltuieli)';

  @override
  String budgetPerMonth(Object amount) {
    return 'buget $amount/lună';
  }

  @override
  String get addSubcategory => 'Adaugă subcategorie';

  @override
  String get newCategory => 'Categorie nouă';

  @override
  String get newSubcategory => 'Subcategorie nouă';

  @override
  String get editCategory => 'Editează categoria';

  @override
  String get nameLabel => 'Nume';

  @override
  String get monthlyBudgetLabel => 'Buget lunar (lei, opțional)';

  @override
  String get monthlyBudgetHelp =>
      'Primești un avertisment la 80% și la depășire.';

  @override
  String recategorized(Object count) {
    return 'Am recategorisit $count tranzacții.';
  }

  @override
  String get reapply => 'Re-aplică';

  @override
  String get rule => 'Regulă';

  @override
  String get searchRulesHint => 'Caută text sau categorie';

  @override
  String get rulesHelp =>
      'Dacă descrierea tranzacției conține textul (cuvânt întreg, fără diacritice), tranzacția primește categoria. Regulile tale au prioritate peste cele implicite.';

  @override
  String get ruleYours => 'regula ta';

  @override
  String get ruleDefault => 'implicită';

  @override
  String priority(Object value) {
    return 'prioritate $value';
  }

  @override
  String get newRule => 'Regulă nouă';

  @override
  String get editRule => 'Editează regula';

  @override
  String get searchedText => 'Textul căutat';

  @override
  String get searchedTextHint => 'ex. DECATHLON';

  @override
  String get regexAdvanced => 'Expresie regulată (avansat)';

  @override
  String get invalidRegex => 'Expresie regulată invalidă.';

  @override
  String get onlySelectedMonth => 'Doar luna selectată';

  @override
  String get allMonths => 'Toate lunile';

  @override
  String get searchTxnHint => 'Caută comerciant, descriere, notă…';

  @override
  String errorMessage(Object error) {
    return 'Eroare: $error';
  }

  @override
  String get noTransactionsYet => 'Nicio tranzacție încă';

  @override
  String get noTransactionsHelpDesktop =>
      'Importă extrasul PDF din aplicația maib.';

  @override
  String get noTransactionsHelpPhone =>
      'Importă extrasul PDF din aplicația maib sau activează citirea notificărilor din Setări.';

  @override
  String get importPdf => 'Importă extras PDF';

  @override
  String get nothingFound => 'Nimic găsit';

  @override
  String get changeMonthFilterSearch => 'Schimbă luna, filtrul sau căutarea.';

  @override
  String txnCount(Object count) {
    return '$count tranzacții';
  }

  @override
  String get netBalance => 'Sold net';

  @override
  String get importFromMaibHelp => 'Din aplicația maib: Cont → Extras → PDF';

  @override
  String get addManually => 'Adaugă manual';

  @override
  String get addManuallyHint => 'Ex. o plată cash';

  @override
  String get fromNotificationTooltip =>
      'Din notificare (se confirmă la importul extrasului)';

  @override
  String get addedManually => 'Adăugată manual';

  @override
  String get filterByCategory => 'Filtrează după categorie';

  @override
  String get allCategories => 'Toate categoriile';

  @override
  String get fillMerchantAmount => 'Completează comerciantul și suma.';

  @override
  String ruleSavedRecategorized(Object count) {
    return 'Regulă salvată; am recategorisit încă $count tranzacții.';
  }

  @override
  String get deleteTxnTitle => 'Ștergi tranzacția?';

  @override
  String get deleteTxnMessage =>
      'Tranzacția va fi ștearsă de pe toate dispozitivele.';

  @override
  String get newTxn => 'Tranzacție nouă';

  @override
  String get txnDetails => 'Detalii tranzacție';

  @override
  String get merchant => 'Comerciant';

  @override
  String get expense => 'Cheltuială';

  @override
  String get incomeSingle => 'Venit';

  @override
  String get amountLei => 'Sumă (lei)';

  @override
  String rememberMerchant(Object category, Object pattern) {
    return 'Ține minte: „$pattern” → $category';
  }

  @override
  String get rememberMerchantHelp =>
      'Se aplică și tranzacțiilor viitoare și celor necategorisite manual.';

  @override
  String get noteOptional => 'Notă (opțional)';

  @override
  String get welcome => 'Bun venit!';

  @override
  String get welcomeMessage =>
      'Începe prin a importa extrasul de cont PDF din aplicația maib. Aplicația va împărți automat cheltuielile pe categorii.';

  @override
  String reportReady(Object month) {
    return 'Raportul pentru $month e gata';
  }

  @override
  String get reportReadySubtitle =>
      'Vezi unde ai cheltuit și cum poți economisi.';

  @override
  String get spendingByCategory => 'Cheltuieli pe categorii';

  @override
  String get noSpendingThisMonth => 'Nicio cheltuială în această lună.';

  @override
  String get topMerchants => 'Top comercianți';

  @override
  String paymentsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plăți',
      one: '1 plată',
    );
    return '$_temp0';
  }

  @override
  String average(Object amount) {
    return 'medie $amount';
  }

  @override
  String get expenses => 'Cheltuieli';

  @override
  String comparedTo(Object period) {
    return 'față de $period';
  }

  @override
  String get incomeHint => 'cashback, salariu…';

  @override
  String get threeMonths => '3 luni';

  @override
  String get noData => 'Nu sunt date';

  @override
  String get noDataStatsHelp =>
      'Importă cel puțin un extras ca să vezi statistici.';

  @override
  String get monthlySpending => 'Cheltuieli lunare';

  @override
  String comparison(Object current, Object previous) {
    return 'Comparație $current vs $previous';
  }

  @override
  String get total => 'Total';

  @override
  String get carFuel => 'Automobil – combustibil';

  @override
  String refuelsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alimentări',
      one: '1 alimentare',
    );
    return '$_temp0';
  }

  @override
  String insightsIntro(Object month) {
    return 'Analiza pentru $month, pe baza regulilor locale (datele nu părăsesc dispozitivul).';
  }

  @override
  String get aiSectionTitle => 'Sfaturi AI (Claude)';

  @override
  String get aiNoKeyHelp =>
      'Adaugă o cheie API Anthropic în Setări → Sfaturi AI ca să primești și o analiză personalizată. Se trimit doar totaluri pe categorii și numele comercianților, fără numere de cont sau card.';

  @override
  String get aiSendHelp =>
      'Trimite totalurile pe categorii din ultimele 4 luni și primești un plan personalizat de economisire.';

  @override
  String get askAi => 'Cere sfaturi AI';

  @override
  String get regenerate => 'Generează din nou';

  @override
  String possibleSaving(Object amount) {
    return 'Economie posibilă: ~$amount/lună';
  }

  @override
  String get insNoSpendingTitle => 'Nicio cheltuială în această lună';

  @override
  String get insNoSpendingMsg =>
      'Importă extrasul maib sau activează citirea notificărilor ca să primești sfaturi.';

  @override
  String get insInProgressTitle => 'Luna e în desfășurare';

  @override
  String insInProgressMsg(Object days, Object projected, Object spent) {
    return 'Până acum ai cheltuit $spent în $days zile. La ritmul actual, luna se va încheia la aproximativ $projected.';
  }

  @override
  String get insMoreTitle => 'Ai cheltuit mai mult decât de obicei';

  @override
  String insMoreMsg(
    Object avg,
    Object diff,
    Object months,
    Object pct,
    Object total,
  ) {
    return 'Total $total, cu $diff ($pct%) peste media ultimelor $months luni ($avg).';
  }

  @override
  String get insLessTitle => 'Bravo, ai cheltuit mai puțin';

  @override
  String insLessMsg(Object avg, Object diff, Object months, Object total) {
    return 'Total $total, cu $diff sub media ultimelor $months luni ($avg).';
  }

  @override
  String insCatUpMsg(Object avg, Object category, Object saving, Object spent) {
    return 'Ai cheltuit $spent pe $category, față de o medie de $avg. Dacă revii la nivelul obișnuit, economisești $saving.';
  }

  @override
  String insTopSecond(Object amount, Object category) {
    return ', urmată de $category ($amount)';
  }

  @override
  String get insTopTitle => 'Unde se duc cei mai mulți bani';

  @override
  String insTopMsg(Object amount, Object category, Object pct, Object second) {
    return '$category: $amount ($pct% din cheltuieli)$second.';
  }

  @override
  String insRestTitle(Object amount) {
    return 'Mâncatul în oraș: $amount';
  }

  @override
  String insRestMsg(Object count, Object saving) {
    return '$count comenzi/vizite la restaurante, cafenele și livrări. Dacă jumătate din ele le înlocuiești cu mâncare gătită acasă, poți economisi în jur de $saving pe lună.';
  }

  @override
  String insFoodTitle(Object count) {
    return '$count drumuri la magazin într-o lună';
  }

  @override
  String insFoodMsg(
    Object avg,
    Object count,
    Object merchant,
    Object saving,
    Object total,
    Object visits,
  ) {
    return 'Ai cumpărat produse de $visits ori ($total; cel mai des la $merchant, $count ori, în medie $avg). Cumpărăturile mici și dese aduc multe achiziții impulsive. O listă și 1–2 cumpărături mari pe săptămână pot reduce suma cu 10–15% (~$saving).';
  }

  @override
  String insFuelTitle(Object count, Object total) {
    return 'Combustibil: $count alimentări, $total';
  }

  @override
  String insFuelMsg(Object avg, num stations) {
    String _temp0 = intl.Intl.pluralLogic(
      stations,
      locale: localeName,
      other: '$stations benzinării diferite.',
      one: '1 benzinărie.',
    );
    return 'În medie $avg per alimentare, la $_temp0';
  }

  @override
  String get insFuelSmall =>
      'Alimentările mici și dese îți iau timp și te expun la cumpărături din magazinul benzinăriei.';

  @override
  String insFuelLoyalty(Object saving) {
    return 'Alege o singură rețea și folosește cardul ei de fidelitate (reducerile sunt de obicei 3–5%, ~$saving).';
  }

  @override
  String insSubsTitle(Object amount) {
    return 'Abonamente: $amount/lună';
  }

  @override
  String insSubsMsg(Object list, Object yearly) {
    return 'Plăți care se repetă în fiecare lună: $list. Pe an înseamnă $yearly. Verifică dacă le folosești pe toate și dacă există planuri de familie sau anuale mai ieftine.';
  }

  @override
  String insFxTitle(Object amount) {
    return 'Plăți în valută: $amount';
  }

  @override
  String get insFxMsg =>
      'La plățile în EUR/USD banca aplică un curs de conversie mai slab (de obicei 1–3% în plus). Pentru abonamente, vezi dacă poți plăti în lei sau cu un card în valuta respectivă.';

  @override
  String insGamblingTitle(Object amount) {
    return 'Jocuri de noroc: $amount';
  }

  @override
  String insGamblingMsg(Object amount) {
    return 'Banii cheltuiți pe pariuri și jocuri de noroc sunt, statistic, pierduți. Stabilește o limită lunară fixă sau renunță: ar fi o economie directă de $amount.';
  }

  @override
  String get insPenaltyTitle => 'Ai plătit penalități/dobândă de restanță';

  @override
  String insPenaltyMsg(Object amount) {
    return 'Total $amount pentru întârzieri la credit. Setează o plată automată sau un memento cu 2–3 zile înainte de scadență, ca să eviți costurile de restanță.';
  }

  @override
  String insFeesTitle(Object amount) {
    return 'Comisioane bancare: $amount';
  }

  @override
  String get insFeesMsg =>
      'Ai plătit comision (de ex. la retragerea de numerar în valută). Retrage în lei de la bancomatele propriei bănci sau plătește direct cu cardul ca să eviți comisionul.';

  @override
  String insCashTitle(Object amount) {
    return 'Numerar retras: $amount';
  }

  @override
  String get insCashMsg =>
      'Ce cheltuiești din numerar nu apare în analiză. Plătește cu cardul cât se poate, ca să vezi exact unde se duc banii.';

  @override
  String insBudgetOverTitle(Object category) {
    return 'Buget depășit: $category';
  }

  @override
  String insBudgetOverMsg(Object budget, Object pct, Object spent) {
    return 'Ai cheltuit $spent din bugetul de $budget ($pct%).';
  }

  @override
  String insBudgetNearTitle(Object category) {
    return 'Aproape de buget: $category';
  }

  @override
  String insBudgetNearMsg(Object budget, Object pct, Object spent) {
    return '$spent din $budget ($pct%).';
  }

  @override
  String get insSmallTitle => 'Cheltuielile mici se adună';

  @override
  String insSmallMsg(Object count, Object pct, Object total) {
    return '$count plăți sub 100 lei au însumat $total ($pct% din total). Încearcă „regula de 24 de ore” pentru cumpărăturile neplanificate.';
  }

  @override
  String insSavingTitle(Object amount) {
    return 'Potențial de economisire: ~$amount/lună';
  }

  @override
  String insSavingMsg(Object yearly) {
    return 'Suma estimată din sfaturile de mai jos. Chiar și jumătate din ea înseamnă $yearly pe an.';
  }

  @override
  String get aiErrNoKey => 'Nu este setată cheia API Anthropic (Setări → AI).';

  @override
  String aiErrApi(Object code, Object message) {
    return 'Eroare API ($code): $message';
  }

  @override
  String get aiErrRefusal =>
      'Modelul a refuzat cererea. Încearcă din nou mai târziu.';

  @override
  String get aiErrEmpty => 'Răspuns gol de la API.';

  @override
  String get pickStatement => 'Alege extrasul maib (PDF)';

  @override
  String get importing => 'Se importă extrasul…';

  @override
  String importFileResult(Object added, Object period, Object skipped) {
    return '$period: $added noi, $skipped existente';
  }

  @override
  String get importDone => 'Import terminat';

  @override
  String importNew(Object count) {
    return 'Tranzacții noi: $count';
  }

  @override
  String importSkipped(Object count) {
    return 'Deja existente (ignorate): $count';
  }

  @override
  String importMerged(Object count) {
    return 'Înlocuite din notificări: $count';
  }

  @override
  String addedTxns(Object count) {
    return 'Am adăugat $count tranzacții.';
  }

  @override
  String get syncErrBusy => 'Sincronizarea rulează deja.';

  @override
  String get syncErrNotPaired => 'Telefonul nu este asociat cu PC-ul.';

  @override
  String get syncErrNoResponse =>
      'PC-ul nu răspunde. Verifică să fie pornită aplicația pe PC și ca telefonul să fie în aceeași rețea Wi-Fi.';

  @override
  String get syncErrBadToken =>
      'Codul de asociere nu mai e valid. Scanează din nou codul QR de pe PC.';

  @override
  String syncErrServer(Object body, Object code) {
    return 'Eroare server ($code): $body';
  }

  @override
  String get syncing => 'Se sincronizează…';

  @override
  String syncedWithPc(Object pulled, Object pushed) {
    return 'Sincronizat cu PC-ul ($pushed trimise, $pulled primite)';
  }

  @override
  String fxNoteApprox(Object currency) {
    return 'Sumă în $currency; se corectează la importul extrasului.';
  }

  @override
  String get pdfNoText => 'PDF-ul nu conține text.';

  @override
  String get notMaibStatement =>
      'Fișierul nu pare a fi un extras de cont maib.';

  @override
  String noTableHeader(Object page) {
    return 'Nu am găsit capul de tabel pe pagina $page.';
  }

  @override
  String rowSkipped(Object error, Object row) {
    return 'Rând ignorat ($row): $error';
  }

  @override
  String get receiptScan => 'Fotografiază bonul';

  @override
  String get receiptScanHint =>
      'Plată cash: suma, magazinul și data se completează singure';

  @override
  String get receiptFromGallery => 'Alege o poză cu bonul din galerie';

  @override
  String get receiptReading => 'Se citește bonul…';

  @override
  String receiptError(Object error) {
    return 'Nu am putut citi poza: $error';
  }

  @override
  String get receiptNothingFound =>
      'Nu am găsit text pe poză. Încearcă din nou, cu bonul drept și bine luminat.';

  @override
  String get receiptNoTotal =>
      'Nu am găsit suma: complet-o manual și verifică restul câmpurilor.';

  @override
  String get receiptCheck =>
      'Verifică datele citite de pe bon, apoi apasă Salvează.';

  @override
  String receiptNote(Object items) {
    return 'Produse: $items';
  }

  @override
  String get updateTitle => 'Actualizări';

  @override
  String updateInstalled(Object version) {
    return 'Versiunea instalată: $version';
  }

  @override
  String get updateCheck => 'Verifică actualizări';

  @override
  String get updateChecking => 'Se verifică…';

  @override
  String get updateUpToDate => 'Ai cea mai nouă versiune.';

  @override
  String updateAvailable(Object version) {
    return 'Versiune nouă disponibilă: $version';
  }

  @override
  String get updateDialogBody =>
      'Actualizezi acum? Datele tale rămân neschimbate.';

  @override
  String get updateNow => 'Actualizează';

  @override
  String get updateLater => 'Mai târziu';

  @override
  String get updateDownloading => 'Se descarcă actualizarea…';

  @override
  String get updateInstalling =>
      'Confirmă instalarea în fereastra care s-a deschis.';

  @override
  String get updateAllowInstall =>
      'Permite „Instalare aplicații necunoscute” pentru Finanțe, apoi apasă din nou Actualizează.';

  @override
  String updateFailed(Object error) {
    return 'Actualizarea nu a reușit: $error';
  }

  @override
  String updateYourVersion(Object version) {
    return 'Versiunea ta: $version';
  }

  @override
  String get notifRestrictedHelp =>
      'Dacă Android arată „Setare restricționată”: Setări → Aplicații → Finanțe → ⋮ (sus, dreapta) → „Permite setările restricționate”, apoi apasă din nou Permite.';

  @override
  String get catSalary => 'Salariu';

  @override
  String get catReceived => 'Transferuri primite';

  @override
  String get catSent => 'Trimise altor persoane';

  @override
  String get fromIncome => 'Din venituri';

  @override
  String incomeSpentShare(Object percent) {
    return 'Ai cheltuit $percent din venituri.';
  }

  @override
  String spentMoreThanIncome(Object amount) {
    return 'Ai cheltuit cu $amount mai mult decât ai primit.';
  }

  @override
  String get leftFromIncome => 'Rămas';

  @override
  String get otherIncome => 'Alte venituri';

  @override
  String get incomeWentTo => 'Pe ce s-au dus veniturile';

  @override
  String salaryAmount(Object amount) {
    return 'salariu $amount';
  }

  @override
  String get incomeVsExpenses => 'Venituri și cheltuieli';

  @override
  String get syncErrUntrusted =>
      'Un dispozitiv din rețea răspunde în locul PC-ului, dar nu poate dovedi că este PC-ul asociat. Datele nu au fost trimise. Scanează din nou codul QR de pe PC.';

  @override
  String diagnosticModeUntil(Object time) {
    return 'Pornit până la $time.';
  }

  @override
  String get syncErrPairingClosed =>
      'PC-ul nu acceptă acum telefoane noi. Pe PC deschide Setări → Arată codul QR și încearcă din nou.';

  @override
  String get syncErrDeviceRevoked =>
      'PC-ul nu mai recunoaște acest telefon. Pe PC deschide Arată codul QR, apoi pe telefon scanează-l din nou.';

  @override
  String get pairedDevices => 'Telefoane asociate';

  @override
  String get noPairedDevices => 'Niciun telefon asociat încă.';

  @override
  String get removeDevice => 'Elimină telefonul';

  @override
  String get pairingWindowHelp =>
      'Un telefon nou se poate asocia doar cât timp codul QR e afișat aici (cel mult 10 minute).';

  @override
  String deviceAdded(Object time) {
    return 'asociat: $time';
  }

  @override
  String get notifTextNotSaved => '(nu e plată: textul nu se păstrează)';

  @override
  String get updateWrongSigner =>
      'Actualizarea nu e semnată de același autor ca aplicația instalată, așa că nu a fost instalată.';

  @override
  String get moduleFinance => 'Finanțe';

  @override
  String get moduleNutrition => 'Alimentație';

  @override
  String get navHome => 'Acasă';

  @override
  String get navToday => 'Azi';

  @override
  String get navHistory => 'Istoric';

  @override
  String get navWeight => 'Greutate';

  @override
  String get navProfile => 'Profil';

  @override
  String get hubFinanceEmpty => 'Importă un extras ca să vezi cheltuielile';

  @override
  String hubSpentThisMonth(Object amount) {
    return 'Cheltuit luna aceasta: $amount';
  }

  @override
  String get hubNutritionEmpty => 'Calorii, greutate și sfaturi de alimentație';

  @override
  String hubKcalToday(Object kcal) {
    return 'Azi: $kcal kcal';
  }

  @override
  String hubKcalOfTarget(Object kcal, Object target) {
    return 'Azi: $kcal din $target kcal';
  }

  @override
  String hubWeight(Object weight) {
    return 'Greutate: $weight';
  }

  @override
  String get today => 'Azi';

  @override
  String get yesterday => 'Ieri';

  @override
  String get mealBreakfast => 'Mic dejun';

  @override
  String get mealLunch => 'Prânz';

  @override
  String get mealDinner => 'Cină';

  @override
  String get mealSnack => 'Gustări';

  @override
  String get mealEmpty => 'Nimic notat încă';

  @override
  String kcalLeft(Object kcal) {
    return 'Mai poți mânca $kcal kcal';
  }

  @override
  String kcalOver(Object kcal) {
    return 'Ai depășit ținta cu $kcal kcal';
  }

  @override
  String kcalEaten(Object kcal) {
    return 'Ai mâncat $kcal kcal';
  }

  @override
  String get proteinLabel => 'Proteine';

  @override
  String get fatLabel => 'Grăsimi';

  @override
  String get carbsLabel => 'Carbohidrați';

  @override
  String get kcalLabel => 'Calorii';

  @override
  String macrosLine(Object p, Object f, Object c) {
    return 'Proteine $p g · Grăsimi $f g · Carbohidrați $c g';
  }

  @override
  String get profileNeededTitle => 'Completează profilul';

  @override
  String get profileNeededBody =>
      'Înălțimea, vârsta și greutatea sunt necesare pentru ținta zilnică de calorii.';

  @override
  String addFoodTo(Object meal) {
    return 'Adaugă la $meal';
  }

  @override
  String get newFood => 'Aliment nou';

  @override
  String get searchFoodHint => 'Caută: ou, mămăligă, pâine…';

  @override
  String foodNotFoundAdd(Object query) {
    return 'Nu am găsit „$query”. Adaugă-l';
  }

  @override
  String kcalPer100(Object kcal) {
    return '$kcal kcal/100 g';
  }

  @override
  String get myFood => 'al meu';

  @override
  String get quantityUnits => 'Bucăți / porții';

  @override
  String get quantityGrams => 'Grame';

  @override
  String get foodName => 'Denumire';

  @override
  String get valuesPer100Hint => 'Valorile la 100 g, de pe etichetă.';

  @override
  String get portionName => 'Porție (opțional)';

  @override
  String get portionNameHint => 'ex. buc.';

  @override
  String get portionGrams => 'Grame/porție';

  @override
  String get profileTitle => 'Datele mele';

  @override
  String get sexMale => 'Bărbat';

  @override
  String get sexFemale => 'Femeie';

  @override
  String get birthYear => 'Anul nașterii';

  @override
  String get heightLabel => 'Înălțime';

  @override
  String get currentWeight => 'Greutatea actuală';

  @override
  String get targetWeight => 'Greutatea dorită';

  @override
  String get activityLabel => 'Activitate fizică';

  @override
  String get activitySedentary => 'Sedentar (birou, puțină mișcare)';

  @override
  String get activityLight => 'Ușoară (sport 1–3 ori/săpt.)';

  @override
  String get activityModerate => 'Moderată (sport 3–5 ori/săpt.)';

  @override
  String get activityHigh => 'Ridicată (sport zilnic / muncă fizică)';

  @override
  String get paceLabel => 'Ritm de slăbire pe săptămână';

  @override
  String get paceKeep => 'Menținere';

  @override
  String get profileSaved => 'Profil salvat';

  @override
  String get dailyTarget => 'Ținta zilnică';

  @override
  String maintenanceLine(Object kcal, Object bmr) {
    return 'Menținere: $kcal kcal · Metabolism bazal: $bmr kcal';
  }

  @override
  String bmiLine(Object bmi) {
    return 'IMC: $bmi';
  }

  @override
  String get underweightWarning =>
      'IMC-ul e sub 18,5: nu se recomandă deficit caloric. Discută cu un medic.';

  @override
  String get targetClamped =>
      'Ținta a fost ridicată la minimul sigur de calorii; slăbirea va fi mai lentă.';

  @override
  String get myFoods => 'Alimentele mele';

  @override
  String get myFoodsEmpty => 'Alimentele adăugate de tine apar aici.';

  @override
  String get nutritionDisclaimer =>
      'Calculele și sfaturile sunt orientative, nu sfat medical. Valorile alimentelor sunt aproximative.';

  @override
  String get addWeight => 'Adaugă greutate';

  @override
  String get noWeightsTitle => 'Nicio greutate notată';

  @override
  String get noWeightsBody =>
      'Cântărește-te dimineața, înainte de micul dejun, pentru valori comparabile.';

  @override
  String weightTrendLine(Object weight) {
    return 'Media pe 7 zile: $weight';
  }

  @override
  String weightLossRate(Object kg) {
    return 'Scazi cu $kg kg pe săptămână';
  }

  @override
  String weightGainRate(Object kg) {
    return 'Crești cu $kg kg pe săptămână';
  }

  @override
  String targetWeightLine(Object weight) {
    return 'Ținta: $weight';
  }

  @override
  String targetEta(Object weight, Object date) {
    return 'Ținta $weight: estimat pe $date';
  }

  @override
  String get weightChart => 'Evoluție';

  @override
  String get weightHistory => 'Măsurători';

  @override
  String lastNDays(Object n) {
    return 'Ultimele $n zile';
  }

  @override
  String get kcalPerDay => 'Calorii pe zi';

  @override
  String get periodAverages => 'Media zilelor notate';

  @override
  String get noFoodLogged => 'Nicio masă notată în această perioadă.';

  @override
  String avgKcalLine(Object kcal, Object target) {
    return 'Media: $kcal kcal (ținta $target)';
  }

  @override
  String daysLogged(Object n, Object total) {
    return 'Zile notate: $n din $total';
  }

  @override
  String get nutritionInsightsIntro =>
      'Sfaturi pe baza ultimelor 7 zile notate (fără ziua de azi).';

  @override
  String get nInsProfileTitle => 'Completează profilul';

  @override
  String get nInsProfileBody =>
      'Fără profil și greutate nu pot calcula ținta zilnică de calorii.';

  @override
  String get nInsLogMoreTitle => 'Notează mai des';

  @override
  String nInsLogMoreBody(Object days) {
    return 'Ai notat mesele în $days din ultimele 7 zile. Sfaturile devin precise de la 3–4 zile notate complet.';
  }

  @override
  String get nInsTooLowTitle => 'Mănânci prea puțin';

  @override
  String nInsTooLowBody(Object kcal, Object min) {
    return 'Media e $kcal kcal/zi, sub minimul sigur de $min kcal. Deficitul prea mare încetinește metabolismul și pierzi masă musculară.';
  }

  @override
  String get nInsOverTitle => 'Peste țintă';

  @override
  String nInsOverBody(Object kcal, Object target, Object grams) {
    return 'Media e $kcal kcal/zi, ținta $target. Surplusul înseamnă cam $grams g în plus pe săptămână.';
  }

  @override
  String get nInsOnTargetTitle => 'În țintă';

  @override
  String nInsOnTargetBody(Object kcal, Object target) {
    return 'Media de $kcal kcal/zi e aproape de ținta de $target. Continuă așa!';
  }

  @override
  String get nInsProteinTitle => 'Prea puține proteine';

  @override
  String nInsProteinBody(Object protein, Object target, Object foods) {
    return 'Media e $protein g/zi, ținta $target g. Proteinele țin de foame și păstrează mușchii. Idei: $foods.';
  }

  @override
  String get nInsSweetsTitle => 'Multe dulciuri';

  @override
  String nInsSweetsBody(Object share) {
    return 'Dulciurile și băuturile dulci dau $share din calorii. Încearcă fructe sau iaurt în loc.';
  }

  @override
  String get nInsAlcoholTitle => 'Calorii din alcool';

  @override
  String nInsAlcoholBody(Object share) {
    return 'Alcoolul dă $share din calorii și stimulează apetitul.';
  }

  @override
  String get nInsSnacksTitle => 'Multe gustări';

  @override
  String nInsSnacksBody(Object share) {
    return 'Gustările dau $share din calorii. Mesele principale mai sățioase reduc ronțăitul.';
  }

  @override
  String get nInsProduceTitle => 'Mai multe legume și fructe';

  @override
  String nInsProduceBody(Object grams) {
    return 'Media e $grams g/zi; recomandarea e de cel puțin 400 g. Au puține calorii și sățiază.';
  }

  @override
  String get nInsPlateauTitle => 'Greutatea stagnează';

  @override
  String get nInsPlateauBody =>
      'Media pe 7 zile n-a scăzut în ultimele 2 săptămâni. Verifică porțiile (cântărește-le) și notează și băuturile.';

  @override
  String get mealPlanTitle => 'Plan de mese de la Claude';

  @override
  String get mealPlanHelp =>
      'Trimite ținta, mediile pe 7 zile, alimentele frecvente și bugetul pentru produse și primești un plan pe 3 zile cu listă de cumpărături. Vezi exact ce se trimite înainte.';

  @override
  String get mealPlanNoKey =>
      'Adaugă o cheie API Anthropic în Finanțe → Setări → Sfaturi AI ca să primești un plan de mese.';

  @override
  String get mealPlanAsk => 'Cere un plan de mese';

  @override
  String get mealPlanSendTitle => 'Se trimit aceste date';

  @override
  String get mealPlanSendBody =>
      'Doar agregate, fără nume, contacte sau date bancare:';

  @override
  String get send => 'Trimite';

  @override
  String hubLeftFromIncome(Object amount) {
    return 'Rămas din venit: $amount';
  }

  @override
  String get updateManualTitle => 'Instalează manual actualizarea';

  @override
  String get updateManualBody =>
      'Versiunea de pe acest PC nu e semnată la fel ca actualizarea (de exemplu, e o versiune de test), așa că nu o instalez automat. Installerul e descărcat: deschide folderul și rulează fișierul selectat. Dacă Windows îl blochează, descarcă-l de pe pagina de release.';

  @override
  String get updateShowInstaller => 'Deschide folderul';

  @override
  String get ownAccountsTitle => 'Cardurile și conturile mele';

  @override
  String get ownAccountsHint =>
      'Banii mutați între ele sunt transferuri, nu venituri sau cheltuieli. Se adaugă singure din extrase. Plățile cu alte carduri (de ex. Revolut) nu se socotesc.';

  @override
  String get ownAccountsEmpty =>
      'Încă niciunul: importă un extras sau adaugă un card.';

  @override
  String ownCardLabel(Object last4) {
    return 'Card •••• $last4';
  }

  @override
  String ownAccountLabel(Object number) {
    return 'Cont $number';
  }

  @override
  String get ownAddCard => 'Adaugă card';

  @override
  String get ownAddCardHint => 'Ultimele 4 cifre ale cardului';

  @override
  String get reconcileTitle => 'Verifică și corectează datele';

  @override
  String get reconcileSubtitle =>
      'Scoate dublurile și pune transferurile între cardurile tale la Transferuri';

  @override
  String get reconcileNothing => 'Totul e în ordine: nimic de corectat.';

  @override
  String reconcileDone(Object duplicates, Object transfers) {
    return 'Dubluri scoase: $duplicates. Transferuri între cardurile tale: $transfers.';
  }

  @override
  String importDuplicatesRemoved(Object count) {
    return 'Dubluri scoase: $count';
  }

  @override
  String importOwnTransfers(Object count) {
    return 'Transferuri între cardurile tale: $count';
  }

  @override
  String get foreignCardsTitle => 'Alte carduri (nu se socotesc)';

  @override
  String get foreignCardsHint =>
      'Plățile cu aceste carduri, văzute în notificări, nu intră în cheltuieli. Atinge unul dacă e totuși al tău.';

  @override
  String foreignCardAcceptTitle(Object last4) {
    return 'Cardul •••• $last4 e al tău?';
  }

  @override
  String get foreignCardAcceptBody =>
      'Intră în lista cardurilor tale, iar plățile lui vor fi socotite din nou.';

  @override
  String get foreignCardAccept => 'E al meu';

  @override
  String reconcileForeign(Object count) {
    return 'Plăți cu alte carduri scoase: $count';
  }
}
