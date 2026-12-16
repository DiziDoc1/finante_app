// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Finances';

  @override
  String get currencyLei => 'lei';

  @override
  String get prevMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navStats => 'Statistics';

  @override
  String get navInsights => 'Tips';

  @override
  String get navSettings => 'Settings';

  @override
  String get catSport => 'Sport';

  @override
  String get catAuto => 'Car';

  @override
  String get catFuel => 'Fuel';

  @override
  String get catParts => 'Parts / Accessories';

  @override
  String get catCarService => 'Car wash / Service';

  @override
  String get catFood => 'Groceries';

  @override
  String get catFun => 'Entertainment';

  @override
  String get catRestaurants => 'Restaurants & Cafés';

  @override
  String get catGambling => 'Gambling';

  @override
  String get catStreaming => 'Streaming & Apps';

  @override
  String get catBills => 'Bills & Subscriptions';

  @override
  String get catOther => 'Other';

  @override
  String get catShopping => 'Shopping (clothes, books, online)';

  @override
  String get catCare => 'Health & Care';

  @override
  String get catCash => 'Cash (ATM)';

  @override
  String get catCredit => 'Loans & Fees';

  @override
  String get catIncome => 'Income';

  @override
  String get catTransfer => 'Transfers';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'App interface language';

  @override
  String movedToMonth(Object month) {
    return 'Opened $month, where the imported data is.';
  }

  @override
  String goToLatestMonth(Object month) {
    return 'Go to the last month with data ($month)';
  }

  @override
  String get noDataThisMonth => 'No transactions this month';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get change => 'Change';

  @override
  String get add => 'Add';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Close';

  @override
  String get all => 'All';

  @override
  String get settingsData => 'Data';

  @override
  String get importStatementTitle => 'Import maib statement (PDF)';

  @override
  String get importStatementSubtitle =>
      'You can select several months at once. Re-importing the same statement does not create duplicates.';

  @override
  String get categoriesAndBudgets => 'Categories and budgets';

  @override
  String get categoryRules => 'Categorization rules';

  @override
  String get categoryRulesSubtitle => 'Which words lead to which category';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsDbPath(Object path) {
    return 'Database: $path\nMake a copy of this file as a backup.';
  }

  @override
  String get aiTitle => 'AI tips (optional)';

  @override
  String get aiDescription =>
      'With an Anthropic API key (console.anthropic.com), the Tips screen can ask Claude for a personalized savings plan. Only category totals and merchant names are sent. The cost is a few cents per analysis.';

  @override
  String get aiKeySaved => 'Key saved';

  @override
  String get aiNoKey => 'No key';

  @override
  String get aiKeyDialogTitle => 'Anthropic API key';

  @override
  String get aiKeySavedSnack => 'The key was saved securely.';

  @override
  String get aiAddKey => 'Add key';

  @override
  String get syncWithPhone => 'Sync with phone';

  @override
  String serverRunning(Object port) {
    return 'Server running on port $port';
  }

  @override
  String get serverStopped => 'Server is stopped';

  @override
  String addresses(Object list) {
    return 'Addresses: $list';
  }

  @override
  String lastSync(Object time) {
    return 'Last sync: $time';
  }

  @override
  String get start => 'Start';

  @override
  String get syncDesktopHelp =>
      'On the phone: Settings → Sync → Scan QR code. The phone and PC must be on the same Wi-Fi network. On first start, Windows may ask for Firewall permission: choose \"Private networks\".';

  @override
  String get hideQr => 'Hide QR code';

  @override
  String get showQr => 'Show QR code';

  @override
  String get newCodeTitle => 'Generate a new code?';

  @override
  String get newCodeMessage =>
      'Phones already paired will need to scan the QR code again.';

  @override
  String get generate => 'Generate';

  @override
  String get newCode => 'New code';

  @override
  String manualPairInfo(Object host, Object token) {
    return 'Manual: address $host, code $token';
  }

  @override
  String get pairedNoResponse =>
      'Paired, but the PC is not responding right now. Check the Wi-Fi.';

  @override
  String pairedSyncing(Object host) {
    return 'Paired with the PC ($host). Syncing…';
  }

  @override
  String get syncWithPc => 'Sync with PC';

  @override
  String get pairedWithPc => 'Paired with PC';

  @override
  String get notPaired => 'Not paired';

  @override
  String get phoneNotPairedHelp =>
      'The main database is on the PC. Pair the phone so it sends payments from notifications there.';

  @override
  String get unknownQr => 'Unknown QR code.';

  @override
  String get scanAgain => 'Scan again';

  @override
  String get scanQr => 'Scan QR code';

  @override
  String get enterManually => 'Enter manually';

  @override
  String get syncNow => 'Sync now';

  @override
  String get unpair => 'Unpair';

  @override
  String get manualPairTitle => 'Manual pairing';

  @override
  String get manualPairHelp =>
      'The details appear on the PC below the QR code.';

  @override
  String get pcAddressLabel => 'PC address (e.g. 192.168.1.20)';

  @override
  String get codeLabel => 'Code';

  @override
  String get pair => 'Pair';

  @override
  String get scanPcCode => 'Scan the code from the PC';

  @override
  String get bankNotifications => 'Bank notifications';

  @override
  String get notifAccessGranted => 'Notification access: allowed';

  @override
  String get notifAccessDenied => 'Notification access: not allowed';

  @override
  String get notifAccessHelp =>
      'The app only reads notifications from the apps listed below (Google Wallet, maib) and extracts the amount and merchant.';

  @override
  String get allow => 'Allow';

  @override
  String get watchedApps => 'Watched apps';

  @override
  String get appPackage => 'App package';

  @override
  String get appPackageHint => 'e.g. md.maib.mobile';

  @override
  String get diagnosticMode => 'Diagnostic mode';

  @override
  String get diagnosticModeHelp =>
      'Saves notifications from any app so you can find the bank\'s package name. Turns itself off after 30 minutes; unrecognized notifications are deleted after 7 days.';

  @override
  String get recentNotifications => 'Latest received notifications';

  @override
  String get receivedNotifications => 'Received notifications';

  @override
  String get checkNow => 'Check now';

  @override
  String newFromNotifications(Object count) {
    return '$count new transactions from notifications.';
  }

  @override
  String get noNotificationsYet => 'No notifications yet';

  @override
  String get noNotificationsHelp =>
      'Pay with your card or Google Pay. The notification will appear here.';

  @override
  String get noTitle => '(no title)';

  @override
  String get category => 'Category';

  @override
  String get categoriesHelp =>
      'Tap a category to rename it, change its color or set a monthly budget. The \"Income\" and \"Transfers\" categories are not counted in total spending.';

  @override
  String get kindIncome => 'income';

  @override
  String get kindTransfer => 'transfer (excluded from spending)';

  @override
  String budgetPerMonth(Object amount) {
    return 'budget $amount/month';
  }

  @override
  String get addSubcategory => 'Add subcategory';

  @override
  String get newCategory => 'New category';

  @override
  String get newSubcategory => 'New subcategory';

  @override
  String get editCategory => 'Edit category';

  @override
  String get nameLabel => 'Name';

  @override
  String get monthlyBudgetLabel => 'Monthly budget (lei, optional)';

  @override
  String get monthlyBudgetHelp =>
      'You get a warning at 80% and when it is exceeded.';

  @override
  String recategorized(Object count) {
    return 'Recategorized $count transactions.';
  }

  @override
  String get reapply => 'Re-apply';

  @override
  String get rule => 'Rule';

  @override
  String get searchRulesHint => 'Search text or category';

  @override
  String get rulesHelp =>
      'If the transaction description contains the text (whole word, without diacritics), the transaction gets the category. Your rules take priority over the default ones.';

  @override
  String get ruleYours => 'your rule';

  @override
  String get ruleDefault => 'default';

  @override
  String priority(Object value) {
    return 'priority $value';
  }

  @override
  String get newRule => 'New rule';

  @override
  String get editRule => 'Edit rule';

  @override
  String get searchedText => 'Text to match';

  @override
  String get searchedTextHint => 'e.g. DECATHLON';

  @override
  String get regexAdvanced => 'Regular expression (advanced)';

  @override
  String get invalidRegex => 'Invalid regular expression.';

  @override
  String get onlySelectedMonth => 'Selected month only';

  @override
  String get allMonths => 'All months';

  @override
  String get searchTxnHint => 'Search merchant, description, note…';

  @override
  String errorMessage(Object error) {
    return 'Error: $error';
  }

  @override
  String get noTransactionsYet => 'No transactions yet';

  @override
  String get noTransactionsHelpDesktop =>
      'Import the PDF statement from the maib app.';

  @override
  String get noTransactionsHelpPhone =>
      'Import the PDF statement from the maib app or turn on notification reading in Settings.';

  @override
  String get importPdf => 'Import PDF statement';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get changeMonthFilterSearch => 'Change the month, filter or search.';

  @override
  String txnCount(Object count) {
    return '$count transactions';
  }

  @override
  String get netBalance => 'Net balance';

  @override
  String get importFromMaibHelp => 'In the maib app: Account → Statement → PDF';

  @override
  String get addManually => 'Add manually';

  @override
  String get addManuallyHint => 'E.g. a cash payment';

  @override
  String get fromNotificationTooltip =>
      'From a notification (confirmed when the statement is imported)';

  @override
  String get addedManually => 'Added manually';

  @override
  String get filterByCategory => 'Filter by category';

  @override
  String get allCategories => 'All categories';

  @override
  String get fillMerchantAmount => 'Fill in the merchant and the amount.';

  @override
  String ruleSavedRecategorized(Object count) {
    return 'Rule saved; recategorized $count more transactions.';
  }

  @override
  String get deleteTxnTitle => 'Delete the transaction?';

  @override
  String get deleteTxnMessage =>
      'The transaction will be deleted from all devices.';

  @override
  String get newTxn => 'New transaction';

  @override
  String get txnDetails => 'Transaction details';

  @override
  String get merchant => 'Merchant';

  @override
  String get expense => 'Expense';

  @override
  String get incomeSingle => 'Income';

  @override
  String get amountLei => 'Amount (lei)';

  @override
  String rememberMerchant(Object category, Object pattern) {
    return 'Remember: \"$pattern\" → $category';
  }

  @override
  String get rememberMerchantHelp =>
      'Also applies to future transactions and to those not categorized manually.';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get welcome => 'Welcome!';

  @override
  String get welcomeMessage =>
      'Start by importing the PDF account statement from the maib app. The app will automatically split your spending into categories.';

  @override
  String reportReady(Object month) {
    return 'The report for $month is ready';
  }

  @override
  String get reportReadySubtitle => 'See where you spent and how you can save.';

  @override
  String get spendingByCategory => 'Spending by category';

  @override
  String get noSpendingThisMonth => 'No spending this month.';

  @override
  String get topMerchants => 'Top merchants';

  @override
  String paymentsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments',
      one: '1 payment',
    );
    return '$_temp0';
  }

  @override
  String average(Object amount) {
    return 'avg $amount';
  }

  @override
  String get expenses => 'Spending';

  @override
  String comparedTo(Object period) {
    return 'vs $period';
  }

  @override
  String get incomeHint => 'cashback, salary…';

  @override
  String get threeMonths => '3 months';

  @override
  String get noData => 'No data';

  @override
  String get noDataStatsHelp =>
      'Import at least one statement to see statistics.';

  @override
  String get monthlySpending => 'Monthly spending';

  @override
  String comparison(Object current, Object previous) {
    return 'Comparison $current vs $previous';
  }

  @override
  String get total => 'Total';

  @override
  String get carFuel => 'Car – fuel';

  @override
  String refuelsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count refuels',
      one: '1 refuel',
    );
    return '$_temp0';
  }

  @override
  String insightsIntro(Object month) {
    return 'Analysis for $month, based on local rules (the data does not leave the device).';
  }

  @override
  String get aiSectionTitle => 'AI tips (Claude)';

  @override
  String get aiNoKeyHelp =>
      'Add an Anthropic API key in Settings → AI tips to also get a personalized analysis. Only category totals and merchant names are sent, with no account or card numbers.';

  @override
  String get aiSendHelp =>
      'Send the category totals from the last 4 months and get a personalized savings plan.';

  @override
  String get askAi => 'Ask for AI tips';

  @override
  String get regenerate => 'Generate again';

  @override
  String possibleSaving(Object amount) {
    return 'Possible saving: ~$amount/month';
  }

  @override
  String get insNoSpendingTitle => 'No spending this month';

  @override
  String get insNoSpendingMsg =>
      'Import the maib statement or turn on notification reading to get tips.';

  @override
  String get insInProgressTitle => 'The month is in progress';

  @override
  String insInProgressMsg(Object days, Object projected, Object spent) {
    return 'So far you have spent $spent in $days days. At the current pace, the month will end at about $projected.';
  }

  @override
  String get insMoreTitle => 'You spent more than usual';

  @override
  String insMoreMsg(
    Object avg,
    Object diff,
    Object months,
    Object pct,
    Object total,
  ) {
    return 'Total $total, $diff ($pct%) above the average of the last $months months ($avg).';
  }

  @override
  String get insLessTitle => 'Well done, you spent less';

  @override
  String insLessMsg(Object avg, Object diff, Object months, Object total) {
    return 'Total $total, $diff below the average of the last $months months ($avg).';
  }

  @override
  String insCatUpMsg(Object avg, Object category, Object saving, Object spent) {
    return 'You spent $spent on $category, compared with an average of $avg. Getting back to your usual level saves $saving.';
  }

  @override
  String insTopSecond(Object amount, Object category) {
    return ', followed by $category ($amount)';
  }

  @override
  String get insTopTitle => 'Where most of the money goes';

  @override
  String insTopMsg(Object amount, Object category, Object pct, Object second) {
    return '$category: $amount ($pct% of spending)$second.';
  }

  @override
  String insRestTitle(Object amount) {
    return 'Eating out: $amount';
  }

  @override
  String insRestMsg(Object count, Object saving) {
    return '$count orders/visits to restaurants, cafés and delivery. Replacing half of them with home-cooked food could save about $saving a month.';
  }

  @override
  String insFoodTitle(Object count) {
    return '$count trips to the store in a month';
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
    return 'You bought groceries $visits times ($total; most often at $merchant, $count times, $avg on average). Small, frequent shopping trips lead to many impulse buys. A list and 1–2 big shops a week can cut the total by 10–15% (~$saving).';
  }

  @override
  String insFuelTitle(Object count, Object total) {
    return 'Fuel: $count refuels, $total';
  }

  @override
  String insFuelMsg(Object avg, num stations) {
    String _temp0 = intl.Intl.pluralLogic(
      stations,
      locale: localeName,
      other: '$stations different stations.',
      one: '1 station.',
    );
    return 'On average $avg per refuel, at $_temp0';
  }

  @override
  String get insFuelSmall =>
      'Small, frequent refuels take time and expose you to purchases in the station shop.';

  @override
  String insFuelLoyalty(Object saving) {
    return 'Pick one chain and use its loyalty card (discounts are usually 3–5%, ~$saving).';
  }

  @override
  String insSubsTitle(Object amount) {
    return 'Subscriptions: $amount/month';
  }

  @override
  String insSubsMsg(Object list, Object yearly) {
    return 'Payments that repeat every month: $list. Per year that is $yearly. Check that you use all of them and whether cheaper family or annual plans exist.';
  }

  @override
  String insFxTitle(Object amount) {
    return 'Foreign currency payments: $amount';
  }

  @override
  String get insFxMsg =>
      'For EUR/USD payments the bank applies a worse exchange rate (usually 1–3% extra). For subscriptions, see whether you can pay in lei or with a card in that currency.';

  @override
  String insGamblingTitle(Object amount) {
    return 'Gambling: $amount';
  }

  @override
  String insGamblingMsg(Object amount) {
    return 'Money spent on betting and gambling is, statistically, lost. Set a fixed monthly limit or stop: that would be a direct saving of $amount.';
  }

  @override
  String get insPenaltyTitle => 'You paid penalties/late interest';

  @override
  String insPenaltyMsg(Object amount) {
    return 'A total of $amount for late loan payments. Set up an automatic payment or a reminder 2–3 days before the due date to avoid late costs.';
  }

  @override
  String insFeesTitle(Object amount) {
    return 'Bank fees: $amount';
  }

  @override
  String get insFeesMsg =>
      'You paid a fee (e.g. for a cash withdrawal in foreign currency). Withdraw lei from your own bank\'s ATMs or pay by card to avoid the fee.';

  @override
  String insCashTitle(Object amount) {
    return 'Cash withdrawn: $amount';
  }

  @override
  String get insCashMsg =>
      'What you spend in cash does not appear in the analysis. Pay by card when you can, so you see exactly where the money goes.';

  @override
  String insBudgetOverTitle(Object category) {
    return 'Budget exceeded: $category';
  }

  @override
  String insBudgetOverMsg(Object budget, Object pct, Object spent) {
    return 'You spent $spent of the $budget budget ($pct%).';
  }

  @override
  String insBudgetNearTitle(Object category) {
    return 'Close to budget: $category';
  }

  @override
  String insBudgetNearMsg(Object budget, Object pct, Object spent) {
    return '$spent of $budget ($pct%).';
  }

  @override
  String get insSmallTitle => 'Small expenses add up';

  @override
  String insSmallMsg(Object count, Object pct, Object total) {
    return '$count payments under 100 lei added up to $total ($pct% of the total). Try the \"24-hour rule\" for unplanned purchases.';
  }

  @override
  String insSavingTitle(Object amount) {
    return 'Savings potential: ~$amount/month';
  }

  @override
  String insSavingMsg(Object yearly) {
    return 'The estimated sum of the tips below. Even half of it means $yearly a year.';
  }

  @override
  String get aiErrNoKey => 'The Anthropic API key is not set (Settings → AI).';

  @override
  String aiErrApi(Object code, Object message) {
    return 'API error ($code): $message';
  }

  @override
  String get aiErrRefusal => 'The model declined the request. Try again later.';

  @override
  String get aiErrEmpty => 'Empty response from the API.';

  @override
  String get pickStatement => 'Choose the maib statement (PDF)';

  @override
  String get importing => 'Importing the statement…';

  @override
  String importFileResult(Object added, Object period, Object skipped) {
    return '$period: $added new, $skipped existing';
  }

  @override
  String get importDone => 'Import finished';

  @override
  String importNew(Object count) {
    return 'New transactions: $count';
  }

  @override
  String importSkipped(Object count) {
    return 'Already existing (skipped): $count';
  }

  @override
  String importMerged(Object count) {
    return 'Replaced from notifications: $count';
  }

  @override
  String addedTxns(Object count) {
    return 'Added $count transactions.';
  }

  @override
  String get syncErrBusy => 'Sync is already running.';

  @override
  String get syncErrNotPaired => 'The phone is not paired with the PC.';

  @override
  String get syncErrNoResponse =>
      'The PC is not responding. Make sure the app is running on the PC and the phone is on the same Wi-Fi network.';

  @override
  String get syncErrBadToken =>
      'The pairing code is no longer valid. Scan the QR code on the PC again.';

  @override
  String syncErrServer(Object body, Object code) {
    return 'Server error ($code): $body';
  }

  @override
  String get syncing => 'Syncing…';

  @override
  String syncedWithPc(Object pulled, Object pushed) {
    return 'Synced with the PC ($pushed sent, $pulled received)';
  }

  @override
  String fxNoteApprox(Object currency) {
    return 'Amount in $currency; corrected when the statement is imported.';
  }

  @override
  String get pdfNoText => 'The PDF contains no text.';

  @override
  String get notMaibStatement =>
      'The file does not look like a maib account statement.';

  @override
  String noTableHeader(Object page) {
    return 'Table header not found on page $page.';
  }

  @override
  String rowSkipped(Object error, Object row) {
    return 'Row skipped ($row): $error';
  }

  @override
  String get receiptScan => 'Photograph the receipt';

  @override
  String get receiptScanHint =>
      'Cash payment: the amount, store and date fill in automatically';

  @override
  String get receiptFromGallery => 'Choose a receipt photo from the gallery';

  @override
  String get receiptReading => 'Reading the receipt…';

  @override
  String receiptError(Object error) {
    return 'Could not read the photo: $error';
  }

  @override
  String get receiptNothingFound =>
      'No text found in the photo. Try again with the receipt straight and well lit.';

  @override
  String get receiptNoTotal =>
      'The amount was not found: enter it manually and check the other fields.';

  @override
  String get receiptCheck =>
      'Check the data read from the receipt, then tap Save.';

  @override
  String receiptNote(Object items) {
    return 'Items: $items';
  }

  @override
  String get updateTitle => 'Updates';

  @override
  String updateInstalled(Object version) {
    return 'Installed version: $version';
  }

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateUpToDate => 'You have the latest version.';

  @override
  String updateAvailable(Object version) {
    return 'New version available: $version';
  }

  @override
  String get updateDialogBody => 'Update now? Your data stays as it is.';

  @override
  String get updateNow => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateDownloading => 'Downloading the update…';

  @override
  String get updateInstalling =>
      'Confirm the installation in the window that opened.';

  @override
  String get updateAllowInstall =>
      'Allow “Install unknown apps” for Finanțe, then tap Update again.';

  @override
  String updateFailed(Object error) {
    return 'Update failed: $error';
  }

  @override
  String updateYourVersion(Object version) {
    return 'Your version: $version';
  }

  @override
  String get notifRestrictedHelp =>
      'If Android shows “Restricted setting”: Settings → Apps → Finanțe → ⋮ (top right) → “Allow restricted settings”, then tap Allow again.';

  @override
  String get catSalary => 'Salary';

  @override
  String get catReceived => 'Transfers received';

  @override
  String get catSent => 'Sent to other people';

  @override
  String get fromIncome => 'From income';

  @override
  String incomeSpentShare(Object percent) {
    return 'You spent $percent of your income.';
  }

  @override
  String spentMoreThanIncome(Object amount) {
    return 'You spent $amount more than you received.';
  }

  @override
  String get leftFromIncome => 'Left';

  @override
  String get otherIncome => 'Other income';

  @override
  String get incomeWentTo => 'Where the income went';

  @override
  String salaryAmount(Object amount) {
    return 'salary $amount';
  }

  @override
  String get incomeVsExpenses => 'Income and expenses';

  @override
  String get syncErrUntrusted =>
      'A device on the network answered for the PC but could not prove it is the paired PC. Nothing was sent. Scan the QR code on the PC again.';

  @override
  String diagnosticModeUntil(Object time) {
    return 'On until $time.';
  }

  @override
  String get syncErrPairingClosed =>
      'The PC isn\'t accepting new phones right now. On the PC open Settings → Show QR code and try again.';

  @override
  String get syncErrDeviceRevoked =>
      'The PC no longer recognizes this phone. On the PC open Show QR code, then scan it again with the phone.';

  @override
  String get pairedDevices => 'Paired phones';

  @override
  String get noPairedDevices => 'No phones paired yet.';

  @override
  String get removeDevice => 'Remove phone';

  @override
  String get pairingWindowHelp =>
      'A new phone can pair only while the QR code is shown here (10 minutes at most).';

  @override
  String deviceAdded(Object time) {
    return 'paired: $time';
  }

  @override
  String get notifTextNotSaved => '(not a payment: text is not kept)';

  @override
  String get updateWrongSigner =>
      'The update isn\'t signed by the same author as the installed app, so it was not installed.';

  @override
  String get moduleFinance => 'Finances';

  @override
  String get moduleNutrition => 'Nutrition';

  @override
  String get navHome => 'Home';

  @override
  String get navToday => 'Today';

  @override
  String get navHistory => 'History';

  @override
  String get navWeight => 'Weight';

  @override
  String get navProfile => 'Profile';

  @override
  String get hubFinanceEmpty => 'Import a statement to see your spending';

  @override
  String hubSpentThisMonth(Object amount) {
    return 'Spent this month: $amount';
  }

  @override
  String get hubNutritionEmpty => 'Calories, weight and eating advice';

  @override
  String hubKcalToday(Object kcal) {
    return 'Today: $kcal kcal';
  }

  @override
  String hubKcalOfTarget(Object kcal, Object target) {
    return 'Today: $kcal of $target kcal';
  }

  @override
  String hubWeight(Object weight) {
    return 'Weight: $weight';
  }

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snacks';

  @override
  String get mealEmpty => 'Nothing logged yet';

  @override
  String kcalLeft(Object kcal) {
    return '$kcal kcal left';
  }

  @override
  String kcalOver(Object kcal) {
    return '$kcal kcal over target';
  }

  @override
  String kcalEaten(Object kcal) {
    return '$kcal kcal eaten';
  }

  @override
  String get proteinLabel => 'Protein';

  @override
  String get fatLabel => 'Fat';

  @override
  String get carbsLabel => 'Carbs';

  @override
  String get kcalLabel => 'Calories';

  @override
  String macrosLine(Object p, Object f, Object c) {
    return 'Protein $p g · Fat $f g · Carbs $c g';
  }

  @override
  String get profileNeededTitle => 'Complete your profile';

  @override
  String get profileNeededBody =>
      'Height, age and weight are needed for your daily calorie target.';

  @override
  String addFoodTo(Object meal) {
    return 'Add to $meal';
  }

  @override
  String get newFood => 'New food';

  @override
  String get searchFoodHint => 'Search: egg, polenta, bread…';

  @override
  String foodNotFoundAdd(Object query) {
    return '“$query” not found. Add it';
  }

  @override
  String kcalPer100(Object kcal) {
    return '$kcal kcal/100 g';
  }

  @override
  String get myFood => 'mine';

  @override
  String get quantityUnits => 'Pieces / portions';

  @override
  String get quantityGrams => 'Grams';

  @override
  String get foodName => 'Name';

  @override
  String get valuesPer100Hint => 'Values per 100 g, from the label.';

  @override
  String get portionName => 'Portion (optional)';

  @override
  String get portionNameHint => 'e.g. piece';

  @override
  String get portionGrams => 'Grams/portion';

  @override
  String get profileTitle => 'My details';

  @override
  String get sexMale => 'Male';

  @override
  String get sexFemale => 'Female';

  @override
  String get birthYear => 'Birth year';

  @override
  String get heightLabel => 'Height';

  @override
  String get currentWeight => 'Current weight';

  @override
  String get targetWeight => 'Target weight';

  @override
  String get activityLabel => 'Activity level';

  @override
  String get activitySedentary => 'Sedentary (desk job, little exercise)';

  @override
  String get activityLight => 'Light (exercise 1–3 times/week)';

  @override
  String get activityModerate => 'Moderate (exercise 3–5 times/week)';

  @override
  String get activityHigh => 'High (daily exercise / physical work)';

  @override
  String get paceLabel => 'Weekly weight-loss pace';

  @override
  String get paceKeep => 'Maintain';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get dailyTarget => 'Daily target';

  @override
  String maintenanceLine(Object kcal, Object bmr) {
    return 'Maintenance: $kcal kcal · Basal metabolism: $bmr kcal';
  }

  @override
  String bmiLine(Object bmi) {
    return 'BMI: $bmi';
  }

  @override
  String get underweightWarning =>
      'BMI is below 18.5: a calorie deficit is not recommended. Talk to a doctor.';

  @override
  String get targetClamped =>
      'The target was raised to the safe calorie minimum; weight loss will be slower.';

  @override
  String get myFoods => 'My foods';

  @override
  String get myFoodsEmpty => 'Foods you add appear here.';

  @override
  String get nutritionDisclaimer =>
      'Calculations and advice are approximate and not medical advice. Food values are approximate.';

  @override
  String get addWeight => 'Add weight';

  @override
  String get noWeightsTitle => 'No weight logged';

  @override
  String get noWeightsBody =>
      'Weigh yourself in the morning before breakfast for comparable values.';

  @override
  String weightTrendLine(Object weight) {
    return '7-day average: $weight';
  }

  @override
  String weightLossRate(Object kg) {
    return 'Losing $kg kg per week';
  }

  @override
  String weightGainRate(Object kg) {
    return 'Gaining $kg kg per week';
  }

  @override
  String targetWeightLine(Object weight) {
    return 'Target: $weight';
  }

  @override
  String targetEta(Object weight, Object date) {
    return 'Target $weight: estimated by $date';
  }

  @override
  String get weightChart => 'Progress';

  @override
  String get weightHistory => 'Measurements';

  @override
  String lastNDays(Object n) {
    return 'Last $n days';
  }

  @override
  String get kcalPerDay => 'Calories per day';

  @override
  String get periodAverages => 'Average of logged days';

  @override
  String get noFoodLogged => 'No meals logged in this period.';

  @override
  String avgKcalLine(Object kcal, Object target) {
    return 'Average: $kcal kcal (target $target)';
  }

  @override
  String daysLogged(Object n, Object total) {
    return 'Days logged: $n of $total';
  }

  @override
  String get nutritionInsightsIntro =>
      'Advice based on the last 7 logged days (not counting today).';

  @override
  String get nInsProfileTitle => 'Complete your profile';

  @override
  String get nInsProfileBody =>
      'Without a profile and weight the daily target cannot be calculated.';

  @override
  String get nInsLogMoreTitle => 'Log more often';

  @override
  String nInsLogMoreBody(Object days) {
    return 'You logged meals on $days of the last 7 days. Advice gets accurate after 3–4 fully logged days.';
  }

  @override
  String get nInsTooLowTitle => 'Eating too little';

  @override
  String nInsTooLowBody(Object kcal, Object min) {
    return 'You average $kcal kcal/day, below the safe minimum of $min kcal. Too large a deficit slows metabolism and costs muscle.';
  }

  @override
  String get nInsOverTitle => 'Above target';

  @override
  String nInsOverBody(Object kcal, Object target, Object grams) {
    return 'You average $kcal kcal/day vs a $target target. The surplus is about $grams g a week.';
  }

  @override
  String get nInsOnTargetTitle => 'On target';

  @override
  String nInsOnTargetBody(Object kcal, Object target) {
    return 'Your $kcal kcal/day average is close to the $target target. Keep it up!';
  }

  @override
  String get nInsProteinTitle => 'Too little protein';

  @override
  String nInsProteinBody(Object protein, Object target, Object foods) {
    return 'You average $protein g/day vs $target g. Protein keeps you full and preserves muscle. Ideas: $foods.';
  }

  @override
  String get nInsSweetsTitle => 'Lots of sweets';

  @override
  String nInsSweetsBody(Object share) {
    return 'Sweets and sugary drinks make up $share of calories. Try fruit or yogurt instead.';
  }

  @override
  String get nInsAlcoholTitle => 'Calories from alcohol';

  @override
  String nInsAlcoholBody(Object share) {
    return 'Alcohol makes up $share of calories and boosts appetite.';
  }

  @override
  String get nInsSnacksTitle => 'Lots of snacks';

  @override
  String nInsSnacksBody(Object share) {
    return 'Snacks make up $share of calories. More filling main meals cut snacking.';
  }

  @override
  String get nInsProduceTitle => 'More vegetables and fruit';

  @override
  String nInsProduceBody(Object grams) {
    return 'You average $grams g/day; at least 400 g is recommended. They are low in calories and filling.';
  }

  @override
  String get nInsPlateauTitle => 'Weight has stalled';

  @override
  String get nInsPlateauBody =>
      'The 7-day average has not dropped in 2 weeks. Check portions (weigh them) and log drinks too.';

  @override
  String get mealPlanTitle => 'Meal plan from Claude';

  @override
  String get mealPlanHelp =>
      'Sends your target, 7-day averages, frequent foods and grocery budget, and returns a 3-day plan with a shopping list. You see exactly what is sent first.';

  @override
  String get mealPlanNoKey =>
      'Add an Anthropic API key in Finances → Settings → AI advice to get a meal plan.';

  @override
  String get mealPlanAsk => 'Get a meal plan';

  @override
  String get mealPlanSendTitle => 'This data will be sent';

  @override
  String get mealPlanSendBody =>
      'Only aggregates, no name, contacts or bank details:';

  @override
  String get send => 'Send';

  @override
  String hubLeftFromIncome(Object amount) {
    return 'Left from income: $amount';
  }

  @override
  String get updateManualTitle => 'Install the update manually';

  @override
  String get updateManualBody =>
      'The version on this PC is not signed like the update (for example, a test build), so it is not installed automatically. The installer is downloaded: open the folder and run the selected file. If Windows blocks it, download it from the release page.';

  @override
  String get updateShowInstaller => 'Open folder';

  @override
  String get ownAccountsTitle => 'My cards and accounts';

  @override
  String get ownAccountsHint =>
      'Money moved between them is a transfer, not income or spending. They are added from your statements automatically. Payments with other cards (e.g. Revolut) are not counted.';

  @override
  String get ownAccountsEmpty => 'None yet: import a statement or add a card.';

  @override
  String ownCardLabel(Object last4) {
    return 'Card •••• $last4';
  }

  @override
  String ownAccountLabel(Object number) {
    return 'Account $number';
  }

  @override
  String get ownAddCard => 'Add card';

  @override
  String get ownAddCardHint => 'Last 4 digits of the card';

  @override
  String get reconcileTitle => 'Check and fix the data';

  @override
  String get reconcileSubtitle =>
      'Removes duplicates and files transfers between your cards as transfers';

  @override
  String get reconcileNothing => 'All good: nothing to fix.';

  @override
  String reconcileDone(Object duplicates, Object transfers) {
    return 'Duplicates removed: $duplicates. Transfers between your cards: $transfers.';
  }

  @override
  String importDuplicatesRemoved(Object count) {
    return 'Duplicates removed: $count';
  }

  @override
  String importOwnTransfers(Object count) {
    return 'Transfers between your cards: $count';
  }

  @override
  String get foreignCardsTitle => 'Other cards (not counted)';

  @override
  String get foreignCardsHint =>
      'Payments with these cards, seen in notifications, are not counted as spending. Tap one if it is yours after all.';

  @override
  String foreignCardAcceptTitle(Object last4) {
    return 'Is card •••• $last4 yours?';
  }

  @override
  String get foreignCardAcceptBody =>
      'It joins your cards and its payments are counted again.';

  @override
  String get foreignCardAccept => 'It\'s mine';

  @override
  String reconcileForeign(Object count) {
    return 'Payments with other cards removed: $count';
  }
}
