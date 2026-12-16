// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Финансы';

  @override
  String get currencyLei => 'лей';

  @override
  String get prevMonth => 'Предыдущий месяц';

  @override
  String get nextMonth => 'Следующий месяц';

  @override
  String get uncategorized => 'Без категории';

  @override
  String get navDashboard => 'Обзор';

  @override
  String get navTransactions => 'Транзакции';

  @override
  String get navStats => 'Статистика';

  @override
  String get navInsights => 'Советы';

  @override
  String get navSettings => 'Настройки';

  @override
  String get catSport => 'Спорт';

  @override
  String get catAuto => 'Автомобиль';

  @override
  String get catFuel => 'Топливо';

  @override
  String get catParts => 'Запчасти / Аксессуары';

  @override
  String get catCarService => 'Мойка / Сервис';

  @override
  String get catFood => 'Продукты';

  @override
  String get catFun => 'Развлечения';

  @override
  String get catRestaurants => 'Рестораны и кафе';

  @override
  String get catGambling => 'Азартные игры';

  @override
  String get catStreaming => 'Стриминг и приложения';

  @override
  String get catBills => 'Счета и подписки';

  @override
  String get catOther => 'Другое';

  @override
  String get catShopping => 'Покупки (одежда, книги, онлайн)';

  @override
  String get catCare => 'Здоровье и уход';

  @override
  String get catCash => 'Наличные (банкомат)';

  @override
  String get catCredit => 'Кредиты и комиссии';

  @override
  String get catIncome => 'Доходы';

  @override
  String get catTransfer => 'Переводы';

  @override
  String get language => 'Язык';

  @override
  String get languageSubtitle => 'Язык интерфейса приложения';

  @override
  String movedToMonth(Object month) {
    return 'Открыт месяц $month, где находятся импортированные данные.';
  }

  @override
  String goToLatestMonth(Object month) {
    return 'Перейти к последнему месяцу с данными ($month)';
  }

  @override
  String get noDataThisMonth => 'В этом месяце нет транзакций';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get change => 'Изменить';

  @override
  String get add => 'Добавить';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Закрыть';

  @override
  String get all => 'Все';

  @override
  String get settingsData => 'Данные';

  @override
  String get importStatementTitle => 'Импорт выписки maib (PDF)';

  @override
  String get importStatementSubtitle =>
      'Можно выбрать несколько месяцев сразу. Повторный импорт той же выписки не создаёт дубликатов.';

  @override
  String get categoriesAndBudgets => 'Категории и бюджеты';

  @override
  String get categoryRules => 'Правила категоризации';

  @override
  String get categoryRulesSubtitle => 'Какие слова ведут к какой категории';

  @override
  String get settingsAbout => 'О приложении';

  @override
  String settingsDbPath(Object path) {
    return 'База данных: $path\nСделайте копию этого файла для резервного копирования.';
  }

  @override
  String get aiTitle => 'Советы ИИ (необязательно)';

  @override
  String get aiDescription =>
      'С API-ключом Anthropic (console.anthropic.com) экран «Советы» может запросить у Claude персональный план экономии. Отправляются только итоги по категориям и названия продавцов. Стоимость — несколько центов за анализ.';

  @override
  String get aiKeySaved => 'Ключ сохранён';

  @override
  String get aiNoKey => 'Нет ключа';

  @override
  String get aiKeyDialogTitle => 'API-ключ Anthropic';

  @override
  String get aiKeySavedSnack => 'Ключ надёжно сохранён.';

  @override
  String get aiAddKey => 'Добавить ключ';

  @override
  String get syncWithPhone => 'Синхронизация с телефоном';

  @override
  String serverRunning(Object port) {
    return 'Сервер работает на порту $port';
  }

  @override
  String get serverStopped => 'Сервер остановлен';

  @override
  String addresses(Object list) {
    return 'Адреса: $list';
  }

  @override
  String lastSync(Object time) {
    return 'Последняя синхронизация: $time';
  }

  @override
  String get start => 'Запустить';

  @override
  String get syncDesktopHelp =>
      'На телефоне: Настройки → Синхронизация → Сканировать QR-код. Телефон и ПК должны быть в одной сети Wi-Fi. При первом запуске Windows может запросить разрешение брандмауэра: выберите «Частные сети».';

  @override
  String get hideQr => 'Скрыть QR-код';

  @override
  String get showQr => 'Показать QR-код';

  @override
  String get newCodeTitle => 'Создать новый код?';

  @override
  String get newCodeMessage =>
      'Уже связанным телефонам придётся снова отсканировать QR-код.';

  @override
  String get generate => 'Создать';

  @override
  String get newCode => 'Новый код';

  @override
  String manualPairInfo(Object host, Object token) {
    return 'Вручную: адрес $host, код $token';
  }

  @override
  String get pairedNoResponse =>
      'Связано, но ПК сейчас не отвечает. Проверьте Wi-Fi.';

  @override
  String pairedSyncing(Object host) {
    return 'Связано с ПК ($host). Синхронизация…';
  }

  @override
  String get syncWithPc => 'Синхронизация с ПК';

  @override
  String get pairedWithPc => 'Связано с ПК';

  @override
  String get notPaired => 'Не связано';

  @override
  String get phoneNotPairedHelp =>
      'Основная база данных находится на ПК. Свяжите телефон, чтобы он отправлял туда платежи из уведомлений.';

  @override
  String get unknownQr => 'Неизвестный QR-код.';

  @override
  String get scanAgain => 'Сканировать снова';

  @override
  String get scanQr => 'Сканировать QR-код';

  @override
  String get enterManually => 'Ввести вручную';

  @override
  String get syncNow => 'Синхронизировать сейчас';

  @override
  String get unpair => 'Отвязать';

  @override
  String get manualPairTitle => 'Ручная привязка';

  @override
  String get manualPairHelp => 'Данные отображаются на ПК под QR-кодом.';

  @override
  String get pcAddressLabel => 'Адрес ПК (напр. 192.168.1.20)';

  @override
  String get codeLabel => 'Код';

  @override
  String get pair => 'Связать';

  @override
  String get scanPcCode => 'Сканируйте код с ПК';

  @override
  String get bankNotifications => 'Банковские уведомления';

  @override
  String get notifAccessGranted => 'Доступ к уведомлениям: разрешён';

  @override
  String get notifAccessDenied => 'Доступ к уведомлениям: не разрешён';

  @override
  String get notifAccessHelp =>
      'Приложение читает только уведомления от приложений из списка ниже (Google Wallet, maib) и извлекает сумму и продавца.';

  @override
  String get allow => 'Разрешить';

  @override
  String get watchedApps => 'Отслеживаемые приложения';

  @override
  String get appPackage => 'Пакет приложения';

  @override
  String get appPackageHint => 'напр. md.maib.mobile';

  @override
  String get diagnosticMode => 'Режим диагностики';

  @override
  String get diagnosticModeHelp =>
      'Сохраняет уведомления от любых приложений, чтобы узнать имя пакета банка. Выключается сам через 30 минут; нераспознанные уведомления удаляются через 7 дней.';

  @override
  String get recentNotifications => 'Последние полученные уведомления';

  @override
  String get receivedNotifications => 'Полученные уведомления';

  @override
  String get checkNow => 'Проверить сейчас';

  @override
  String newFromNotifications(Object count) {
    return 'Новых транзакций из уведомлений: $count.';
  }

  @override
  String get noNotificationsYet => 'Уведомлений пока нет';

  @override
  String get noNotificationsHelp =>
      'Оплатите картой или через Google Pay. Уведомление появится здесь.';

  @override
  String get noTitle => '(без заголовка)';

  @override
  String get category => 'Категория';

  @override
  String get categoriesHelp =>
      'Нажмите на категорию, чтобы переименовать её, сменить цвет или задать месячный бюджет. Категории «Доходы» и «Переводы» не входят в сумму расходов.';

  @override
  String get kindIncome => 'доход';

  @override
  String get kindTransfer => 'перевод (не входит в расходы)';

  @override
  String budgetPerMonth(Object amount) {
    return 'бюджет $amount/мес.';
  }

  @override
  String get addSubcategory => 'Добавить подкатегорию';

  @override
  String get newCategory => 'Новая категория';

  @override
  String get newSubcategory => 'Новая подкатегория';

  @override
  String get editCategory => 'Изменить категорию';

  @override
  String get nameLabel => 'Название';

  @override
  String get monthlyBudgetLabel => 'Месячный бюджет (лей, необязательно)';

  @override
  String get monthlyBudgetHelp =>
      'Вы получите предупреждение при 80% и при превышении.';

  @override
  String recategorized(Object count) {
    return 'Перекатегоризировано транзакций: $count.';
  }

  @override
  String get reapply => 'Применить заново';

  @override
  String get rule => 'Правило';

  @override
  String get searchRulesHint => 'Поиск текста или категории';

  @override
  String get rulesHelp =>
      'Если описание транзакции содержит текст (целое слово, без диакритики), транзакция получает категорию. Ваши правила важнее стандартных.';

  @override
  String get ruleYours => 'ваше правило';

  @override
  String get ruleDefault => 'стандартное';

  @override
  String priority(Object value) {
    return 'приоритет $value';
  }

  @override
  String get newRule => 'Новое правило';

  @override
  String get editRule => 'Изменить правило';

  @override
  String get searchedText => 'Искомый текст';

  @override
  String get searchedTextHint => 'напр. DECATHLON';

  @override
  String get regexAdvanced => 'Регулярное выражение (для опытных)';

  @override
  String get invalidRegex => 'Неверное регулярное выражение.';

  @override
  String get onlySelectedMonth => 'Только выбранный месяц';

  @override
  String get allMonths => 'Все месяцы';

  @override
  String get searchTxnHint => 'Поиск продавца, описания, заметки…';

  @override
  String errorMessage(Object error) {
    return 'Ошибка: $error';
  }

  @override
  String get noTransactionsYet => 'Транзакций пока нет';

  @override
  String get noTransactionsHelpDesktop =>
      'Импортируйте PDF-выписку из приложения maib.';

  @override
  String get noTransactionsHelpPhone =>
      'Импортируйте PDF-выписку из приложения maib или включите чтение уведомлений в Настройках.';

  @override
  String get importPdf => 'Импорт PDF-выписки';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get changeMonthFilterSearch => 'Измените месяц, фильтр или поиск.';

  @override
  String txnCount(Object count) {
    return 'Транзакций: $count';
  }

  @override
  String get netBalance => 'Чистый итог';

  @override
  String get importFromMaibHelp => 'В приложении maib: Счёт → Выписка → PDF';

  @override
  String get addManually => 'Добавить вручную';

  @override
  String get addManuallyHint => 'Напр. оплата наличными';

  @override
  String get fromNotificationTooltip =>
      'Из уведомления (подтверждается при импорте выписки)';

  @override
  String get addedManually => 'Добавлено вручную';

  @override
  String get filterByCategory => 'Фильтр по категории';

  @override
  String get allCategories => 'Все категории';

  @override
  String get fillMerchantAmount => 'Укажите продавца и сумму.';

  @override
  String ruleSavedRecategorized(Object count) {
    return 'Правило сохранено; перекатегоризировано ещё транзакций: $count.';
  }

  @override
  String get deleteTxnTitle => 'Удалить транзакцию?';

  @override
  String get deleteTxnMessage =>
      'Транзакция будет удалена на всех устройствах.';

  @override
  String get newTxn => 'Новая транзакция';

  @override
  String get txnDetails => 'Детали транзакции';

  @override
  String get merchant => 'Продавец';

  @override
  String get expense => 'Расход';

  @override
  String get incomeSingle => 'Доход';

  @override
  String get amountLei => 'Сумма (лей)';

  @override
  String rememberMerchant(Object category, Object pattern) {
    return 'Запомнить: «$pattern» → $category';
  }

  @override
  String get rememberMerchantHelp =>
      'Применяется к будущим транзакциям и к тем, что не категоризированы вручную.';

  @override
  String get noteOptional => 'Заметка (необязательно)';

  @override
  String get welcome => 'Добро пожаловать!';

  @override
  String get welcomeMessage =>
      'Начните с импорта PDF-выписки из приложения maib. Приложение автоматически распределит расходы по категориям.';

  @override
  String reportReady(Object month) {
    return 'Отчёт за $month готов';
  }

  @override
  String get reportReadySubtitle =>
      'Посмотрите, на что вы потратили и как сэкономить.';

  @override
  String get spendingByCategory => 'Расходы по категориям';

  @override
  String get noSpendingThisMonth => 'В этом месяце нет расходов.';

  @override
  String get topMerchants => 'Топ продавцов';

  @override
  String paymentsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count платежей',
      few: '$count платежа',
      one: '$count платёж',
    );
    return '$_temp0';
  }

  @override
  String average(Object amount) {
    return 'в среднем $amount';
  }

  @override
  String get expenses => 'Расходы';

  @override
  String comparedTo(Object period) {
    return 'по сравнению с $period';
  }

  @override
  String get incomeHint => 'кэшбэк, зарплата…';

  @override
  String get threeMonths => '3 мес.';

  @override
  String get noData => 'Нет данных';

  @override
  String get noDataStatsHelp =>
      'Импортируйте хотя бы одну выписку, чтобы увидеть статистику.';

  @override
  String get monthlySpending => 'Расходы по месяцам';

  @override
  String comparison(Object current, Object previous) {
    return 'Сравнение: $current и $previous';
  }

  @override
  String get total => 'Итого';

  @override
  String get carFuel => 'Автомобиль – топливо';

  @override
  String refuelsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заправок',
      few: '$count заправки',
      one: '$count заправка',
    );
    return '$_temp0';
  }

  @override
  String insightsIntro(Object month) {
    return 'Анализ за $month на основе локальных правил (данные не покидают устройство).';
  }

  @override
  String get aiSectionTitle => 'Советы ИИ (Claude)';

  @override
  String get aiNoKeyHelp =>
      'Добавьте API-ключ Anthropic в Настройки → Советы ИИ, чтобы получить персональный анализ. Отправляются только итоги по категориям и названия продавцов, без номеров счетов и карт.';

  @override
  String get aiSendHelp =>
      'Отправьте итоги по категориям за последние 4 месяца и получите персональный план экономии.';

  @override
  String get askAi => 'Запросить советы ИИ';

  @override
  String get regenerate => 'Создать заново';

  @override
  String possibleSaving(Object amount) {
    return 'Возможная экономия: ~$amount/мес.';
  }

  @override
  String get insNoSpendingTitle => 'В этом месяце нет расходов';

  @override
  String get insNoSpendingMsg =>
      'Импортируйте выписку maib или включите чтение уведомлений, чтобы получать советы.';

  @override
  String get insInProgressTitle => 'Месяц ещё идёт';

  @override
  String insInProgressMsg(Object days, Object projected, Object spent) {
    return 'Пока вы потратили $spent за $days дн. При текущем темпе месяц закончится примерно на $projected.';
  }

  @override
  String get insMoreTitle => 'Вы потратили больше обычного';

  @override
  String insMoreMsg(
    Object avg,
    Object diff,
    Object months,
    Object pct,
    Object total,
  ) {
    return 'Всего $total, на $diff ($pct%) выше среднего за последние $months мес. ($avg).';
  }

  @override
  String get insLessTitle => 'Отлично, вы потратили меньше';

  @override
  String insLessMsg(Object avg, Object diff, Object months, Object total) {
    return 'Всего $total, на $diff ниже среднего за последние $months мес. ($avg).';
  }

  @override
  String insCatUpMsg(Object avg, Object category, Object saving, Object spent) {
    return 'Вы потратили $spent на «$category» при среднем $avg. Вернувшись к обычному уровню, сэкономите $saving.';
  }

  @override
  String insTopSecond(Object amount, Object category) {
    return ', затем «$category» ($amount)';
  }

  @override
  String get insTopTitle => 'Куда уходит больше всего денег';

  @override
  String insTopMsg(Object amount, Object category, Object pct, Object second) {
    return '$category: $amount ($pct% расходов)$second.';
  }

  @override
  String insRestTitle(Object amount) {
    return 'Еда вне дома: $amount';
  }

  @override
  String insRestMsg(Object count, Object saving) {
    return 'Заказов/посещений ресторанов, кафе и доставок: $count. Если заменить половину домашней едой, можно сэкономить около $saving в месяц.';
  }

  @override
  String insFoodTitle(Object count) {
    return 'Походов в магазин за месяц: $count';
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
    return 'Вы покупали продукты $visits раз ($total; чаще всего в $merchant, $count раз, в среднем $avg). Частые мелкие покупки ведут к импульсивным тратам. Список и 1–2 крупные покупки в неделю могут сократить сумму на 10–15% (~$saving).';
  }

  @override
  String insFuelTitle(Object count, Object total) {
    return 'Топливо: заправок $count, $total';
  }

  @override
  String insFuelMsg(Object avg, num stations) {
    String _temp0 = intl.Intl.pluralLogic(
      stations,
      locale: localeName,
      other: 'на $stations разных АЗС.',
      one: 'на 1 АЗС.',
    );
    return 'В среднем $avg за заправку, $_temp0';
  }

  @override
  String get insFuelSmall =>
      'Частые небольшие заправки отнимают время и провоцируют покупки в магазине АЗС.';

  @override
  String insFuelLoyalty(Object saving) {
    return 'Выберите одну сеть и пользуйтесь её картой лояльности (скидки обычно 3–5%, ~$saving).';
  }

  @override
  String insSubsTitle(Object amount) {
    return 'Подписки: $amount/мес.';
  }

  @override
  String insSubsMsg(Object list, Object yearly) {
    return 'Ежемесячные повторяющиеся платежи: $list. За год это $yearly. Проверьте, пользуетесь ли вы всеми, и нет ли более дешёвых семейных или годовых тарифов.';
  }

  @override
  String insFxTitle(Object amount) {
    return 'Платежи в валюте: $amount';
  }

  @override
  String get insFxMsg =>
      'При оплате в EUR/USD банк применяет менее выгодный курс (обычно на 1–3% дороже). Для подписок проверьте, можно ли платить в леях или картой в этой валюте.';

  @override
  String insGamblingTitle(Object amount) {
    return 'Азартные игры: $amount';
  }

  @override
  String insGamblingMsg(Object amount) {
    return 'Деньги, потраченные на ставки и азартные игры, статистически потеряны. Установите фиксированный месячный лимит или откажитесь: это прямая экономия $amount.';
  }

  @override
  String get insPenaltyTitle => 'Вы заплатили штрафы/пеню за просрочку';

  @override
  String insPenaltyMsg(Object amount) {
    return 'Всего $amount за просрочки по кредиту. Настройте автоплатёж или напоминание за 2–3 дня до срока, чтобы избежать штрафов.';
  }

  @override
  String insFeesTitle(Object amount) {
    return 'Банковские комиссии: $amount';
  }

  @override
  String get insFeesMsg =>
      'Вы заплатили комиссию (например, за снятие наличных в валюте). Снимайте леи в банкоматах своего банка или платите картой, чтобы избежать комиссии.';

  @override
  String insCashTitle(Object amount) {
    return 'Снято наличными: $amount';
  }

  @override
  String get insCashMsg =>
      'Траты наличными не попадают в анализ. Платите картой, когда возможно, чтобы видеть, куда уходят деньги.';

  @override
  String insBudgetOverTitle(Object category) {
    return 'Бюджет превышен: $category';
  }

  @override
  String insBudgetOverMsg(Object budget, Object pct, Object spent) {
    return 'Потрачено $spent из бюджета $budget ($pct%).';
  }

  @override
  String insBudgetNearTitle(Object category) {
    return 'Бюджет почти исчерпан: $category';
  }

  @override
  String insBudgetNearMsg(Object budget, Object pct, Object spent) {
    return '$spent из $budget ($pct%).';
  }

  @override
  String get insSmallTitle => 'Мелкие траты складываются';

  @override
  String insSmallMsg(Object count, Object pct, Object total) {
    return 'Платежей до 100 лей: $count, на сумму $total ($pct% от общего). Попробуйте «правило 24 часов» для незапланированных покупок.';
  }

  @override
  String insSavingTitle(Object amount) {
    return 'Потенциал экономии: ~$amount/мес.';
  }

  @override
  String insSavingMsg(Object yearly) {
    return 'Оценка по советам ниже. Даже половина — это $yearly в год.';
  }

  @override
  String get aiErrNoKey => 'API-ключ Anthropic не задан (Настройки → ИИ).';

  @override
  String aiErrApi(Object code, Object message) {
    return 'Ошибка API ($code): $message';
  }

  @override
  String get aiErrRefusal => 'Модель отклонила запрос. Попробуйте позже.';

  @override
  String get aiErrEmpty => 'Пустой ответ от API.';

  @override
  String get pickStatement => 'Выберите выписку maib (PDF)';

  @override
  String get importing => 'Импорт выписки…';

  @override
  String importFileResult(Object added, Object period, Object skipped) {
    return '$period: новых $added, уже было $skipped';
  }

  @override
  String get importDone => 'Импорт завершён';

  @override
  String importNew(Object count) {
    return 'Новых транзакций: $count';
  }

  @override
  String importSkipped(Object count) {
    return 'Уже были (пропущены): $count';
  }

  @override
  String importMerged(Object count) {
    return 'Заменено из уведомлений: $count';
  }

  @override
  String addedTxns(Object count) {
    return 'Добавлено транзакций: $count.';
  }

  @override
  String get syncErrBusy => 'Синхронизация уже выполняется.';

  @override
  String get syncErrNotPaired => 'Телефон не связан с ПК.';

  @override
  String get syncErrNoResponse =>
      'ПК не отвечает. Убедитесь, что приложение на ПК запущено, а телефон в той же сети Wi-Fi.';

  @override
  String get syncErrBadToken =>
      'Код привязки больше не действителен. Отсканируйте QR-код с ПК заново.';

  @override
  String syncErrServer(Object body, Object code) {
    return 'Ошибка сервера ($code): $body';
  }

  @override
  String get syncing => 'Синхронизация…';

  @override
  String syncedWithPc(Object pulled, Object pushed) {
    return 'Синхронизировано с ПК (отправлено $pushed, получено $pulled)';
  }

  @override
  String fxNoteApprox(Object currency) {
    return 'Сумма в $currency; уточнится при импорте выписки.';
  }

  @override
  String get pdfNoText => 'PDF не содержит текста.';

  @override
  String get notMaibStatement => 'Файл не похож на выписку maib.';

  @override
  String noTableHeader(Object page) {
    return 'Не найден заголовок таблицы на странице $page.';
  }

  @override
  String rowSkipped(Object error, Object row) {
    return 'Строка пропущена ($row): $error';
  }

  @override
  String get receiptScan => 'Сфотографировать чек';

  @override
  String get receiptScanHint =>
      'Оплата наличными: сумма, магазин и дата заполнятся сами';

  @override
  String get receiptFromGallery => 'Выбрать фото чека из галереи';

  @override
  String get receiptReading => 'Чтение чека…';

  @override
  String receiptError(Object error) {
    return 'Не удалось прочитать фото: $error';
  }

  @override
  String get receiptNothingFound =>
      'На фото не найден текст. Попробуйте снова: чек ровно и при хорошем освещении.';

  @override
  String get receiptNoTotal =>
      'Сумма не найдена: введите её вручную и проверьте остальные поля.';

  @override
  String get receiptCheck => 'Проверьте данные с чека и нажмите «Сохранить».';

  @override
  String receiptNote(Object items) {
    return 'Товары: $items';
  }

  @override
  String get updateTitle => 'Обновления';

  @override
  String updateInstalled(Object version) {
    return 'Установленная версия: $version';
  }

  @override
  String get updateCheck => 'Проверить обновления';

  @override
  String get updateChecking => 'Проверка…';

  @override
  String get updateUpToDate => 'У вас последняя версия.';

  @override
  String updateAvailable(Object version) {
    return 'Доступна новая версия: $version';
  }

  @override
  String get updateDialogBody => 'Обновить сейчас? Ваши данные сохранятся.';

  @override
  String get updateNow => 'Обновить';

  @override
  String get updateLater => 'Позже';

  @override
  String get updateDownloading => 'Загрузка обновления…';

  @override
  String get updateInstalling => 'Подтвердите установку в открывшемся окне.';

  @override
  String get updateAllowInstall =>
      'Разрешите «Установку неизвестных приложений» для Finanțe и снова нажмите «Обновить».';

  @override
  String updateFailed(Object error) {
    return 'Не удалось обновить: $error';
  }

  @override
  String updateYourVersion(Object version) {
    return 'Ваша версия: $version';
  }

  @override
  String get notifRestrictedHelp =>
      'Если Android показывает «Ограниченная настройка»: Настройки → Приложения → Finanțe → ⋮ (вверху справа) → «Разрешить ограниченные настройки», затем снова нажмите «Разрешить».';

  @override
  String get catSalary => 'Зарплата';

  @override
  String get catReceived => 'Полученные переводы';

  @override
  String get catSent => 'Отправлено другим людям';

  @override
  String get fromIncome => 'Из доходов';

  @override
  String incomeSpentShare(Object percent) {
    return 'Вы потратили $percent доходов.';
  }

  @override
  String spentMoreThanIncome(Object amount) {
    return 'Вы потратили на $amount больше, чем получили.';
  }

  @override
  String get leftFromIncome => 'Осталось';

  @override
  String get otherIncome => 'Прочие доходы';

  @override
  String get incomeWentTo => 'На что ушли доходы';

  @override
  String salaryAmount(Object amount) {
    return 'зарплата $amount';
  }

  @override
  String get incomeVsExpenses => 'Доходы и расходы';

  @override
  String get syncErrUntrusted =>
      'В сети отвечает устройство, которое не может подтвердить, что это связанный ПК. Данные не отправлены. Отсканируйте QR-код с ПК заново.';

  @override
  String diagnosticModeUntil(Object time) {
    return 'Включён до $time.';
  }

  @override
  String get syncErrPairingClosed =>
      'ПК сейчас не принимает новые телефоны. На ПК откройте Настройки → Показать QR-код и попробуйте снова.';

  @override
  String get syncErrDeviceRevoked =>
      'ПК больше не узнаёт этот телефон. На ПК откройте «Показать QR-код», затем отсканируйте его телефоном.';

  @override
  String get pairedDevices => 'Привязанные телефоны';

  @override
  String get noPairedDevices => 'Пока нет привязанных телефонов.';

  @override
  String get removeDevice => 'Отвязать телефон';

  @override
  String get pairingWindowHelp =>
      'Новый телефон можно привязать только пока здесь показан QR-код (не дольше 10 минут).';

  @override
  String deviceAdded(Object time) {
    return 'привязан: $time';
  }

  @override
  String get notifTextNotSaved => '(не платёж: текст не сохраняется)';

  @override
  String get updateWrongSigner =>
      'Обновление подписано не тем же автором, что и установленное приложение, поэтому не установлено.';

  @override
  String get moduleFinance => 'Финансы';

  @override
  String get moduleNutrition => 'Питание';

  @override
  String get navHome => 'Главная';

  @override
  String get navToday => 'Сегодня';

  @override
  String get navHistory => 'История';

  @override
  String get navWeight => 'Вес';

  @override
  String get navProfile => 'Профиль';

  @override
  String get hubFinanceEmpty => 'Импортируйте выписку, чтобы увидеть расходы';

  @override
  String hubSpentThisMonth(Object amount) {
    return 'Потрачено в этом месяце: $amount';
  }

  @override
  String get hubNutritionEmpty => 'Калории, вес и советы по питанию';

  @override
  String hubKcalToday(Object kcal) {
    return 'Сегодня: $kcal ккал';
  }

  @override
  String hubKcalOfTarget(Object kcal, Object target) {
    return 'Сегодня: $kcal из $target ккал';
  }

  @override
  String hubWeight(Object weight) {
    return 'Вес: $weight';
  }

  @override
  String get today => 'Сегодня';

  @override
  String get yesterday => 'Вчера';

  @override
  String get mealBreakfast => 'Завтрак';

  @override
  String get mealLunch => 'Обед';

  @override
  String get mealDinner => 'Ужин';

  @override
  String get mealSnack => 'Перекусы';

  @override
  String get mealEmpty => 'Пока ничего не добавлено';

  @override
  String kcalLeft(Object kcal) {
    return 'Осталось $kcal ккал';
  }

  @override
  String kcalOver(Object kcal) {
    return 'Превышение нормы на $kcal ккал';
  }

  @override
  String kcalEaten(Object kcal) {
    return 'Съедено $kcal ккал';
  }

  @override
  String get proteinLabel => 'Белки';

  @override
  String get fatLabel => 'Жиры';

  @override
  String get carbsLabel => 'Углеводы';

  @override
  String get kcalLabel => 'Калории';

  @override
  String macrosLine(Object p, Object f, Object c) {
    return 'Белки $p г · Жиры $f г · Углеводы $c г';
  }

  @override
  String get profileNeededTitle => 'Заполните профиль';

  @override
  String get profileNeededBody =>
      'Рост, возраст и вес нужны для расчёта дневной нормы калорий.';

  @override
  String addFoodTo(Object meal) {
    return 'Добавить в «$meal»';
  }

  @override
  String get newFood => 'Новый продукт';

  @override
  String get searchFoodHint => 'Поиск: яйцо, мамалыга, хлеб…';

  @override
  String foodNotFoundAdd(Object query) {
    return '«$query» не найдено. Добавить';
  }

  @override
  String kcalPer100(Object kcal) {
    return '$kcal ккал/100 г';
  }

  @override
  String get myFood => 'мой';

  @override
  String get quantityUnits => 'Штуки / порции';

  @override
  String get quantityGrams => 'Граммы';

  @override
  String get foodName => 'Название';

  @override
  String get valuesPer100Hint => 'Значения на 100 г, с этикетки.';

  @override
  String get portionName => 'Порция (необязательно)';

  @override
  String get portionNameHint => 'напр. шт.';

  @override
  String get portionGrams => 'Граммов в порции';

  @override
  String get profileTitle => 'Мои данные';

  @override
  String get sexMale => 'Мужчина';

  @override
  String get sexFemale => 'Женщина';

  @override
  String get birthYear => 'Год рождения';

  @override
  String get heightLabel => 'Рост';

  @override
  String get currentWeight => 'Текущий вес';

  @override
  String get targetWeight => 'Желаемый вес';

  @override
  String get activityLabel => 'Физическая активность';

  @override
  String get activitySedentary => 'Сидячий образ жизни';

  @override
  String get activityLight => 'Лёгкая (спорт 1–3 раза в неделю)';

  @override
  String get activityModerate => 'Умеренная (спорт 3–5 раз в неделю)';

  @override
  String get activityHigh => 'Высокая (ежедневный спорт / физ. труд)';

  @override
  String get paceLabel => 'Темп снижения веса в неделю';

  @override
  String get paceKeep => 'Поддержание';

  @override
  String get profileSaved => 'Профиль сохранён';

  @override
  String get dailyTarget => 'Дневная норма';

  @override
  String maintenanceLine(Object kcal, Object bmr) {
    return 'Поддержание: $kcal ккал · Базовый обмен: $bmr ккал';
  }

  @override
  String bmiLine(Object bmi) {
    return 'ИМТ: $bmi';
  }

  @override
  String get underweightWarning =>
      'ИМТ ниже 18,5: дефицит калорий не рекомендуется. Проконсультируйтесь с врачом.';

  @override
  String get targetClamped =>
      'Норма поднята до безопасного минимума калорий; снижение веса будет медленнее.';

  @override
  String get myFoods => 'Мои продукты';

  @override
  String get myFoodsEmpty => 'Здесь появятся добавленные вами продукты.';

  @override
  String get nutritionDisclaimer =>
      'Расчёты и советы ориентировочные и не являются медицинской рекомендацией. Значения продуктов приблизительные.';

  @override
  String get addWeight => 'Добавить вес';

  @override
  String get noWeightsTitle => 'Вес не записан';

  @override
  String get noWeightsBody =>
      'Взвешивайтесь утром до завтрака, чтобы значения были сопоставимы.';

  @override
  String weightTrendLine(Object weight) {
    return 'Среднее за 7 дней: $weight';
  }

  @override
  String weightLossRate(Object kg) {
    return 'Снижение $kg кг в неделю';
  }

  @override
  String weightGainRate(Object kg) {
    return 'Рост $kg кг в неделю';
  }

  @override
  String targetWeightLine(Object weight) {
    return 'Цель: $weight';
  }

  @override
  String targetEta(Object weight, Object date) {
    return 'Цель $weight: примерно к $date';
  }

  @override
  String get weightChart => 'Динамика';

  @override
  String get weightHistory => 'Измерения';

  @override
  String lastNDays(Object n) {
    return 'Последние $n дней';
  }

  @override
  String get kcalPerDay => 'Калории в день';

  @override
  String get periodAverages => 'Среднее за отмеченные дни';

  @override
  String get noFoodLogged => 'За этот период ничего не записано.';

  @override
  String avgKcalLine(Object kcal, Object target) {
    return 'Среднее: $kcal ккал (норма $target)';
  }

  @override
  String daysLogged(Object n, Object total) {
    return 'Отмечено дней: $n из $total';
  }

  @override
  String get nutritionInsightsIntro =>
      'Советы на основе последних 7 отмеченных дней (без сегодняшнего).';

  @override
  String get nInsProfileTitle => 'Заполните профиль';

  @override
  String get nInsProfileBody =>
      'Без профиля и веса нельзя рассчитать дневную норму.';

  @override
  String get nInsLogMoreTitle => 'Записывайте чаще';

  @override
  String nInsLogMoreBody(Object days) {
    return 'Вы отметили питание за $days из последних 7 дней. Советы точнее после 3–4 полностью отмеченных дней.';
  }

  @override
  String get nInsTooLowTitle => 'Слишком мало калорий';

  @override
  String nInsTooLowBody(Object kcal, Object min) {
    return 'В среднем $kcal ккал/день, ниже безопасного минимума $min ккал. Слишком большой дефицит замедляет обмен веществ и ведёт к потере мышц.';
  }

  @override
  String get nInsOverTitle => 'Выше нормы';

  @override
  String nInsOverBody(Object kcal, Object target, Object grams) {
    return 'В среднем $kcal ккал/день при норме $target. Избыток — примерно $grams г в неделю.';
  }

  @override
  String get nInsOnTargetTitle => 'В норме';

  @override
  String nInsOnTargetBody(Object kcal, Object target) {
    return 'Среднее $kcal ккал/день близко к норме $target. Так держать!';
  }

  @override
  String get nInsProteinTitle => 'Мало белка';

  @override
  String nInsProteinBody(Object protein, Object target, Object foods) {
    return 'В среднем $protein г/день при норме $target г. Белок даёт сытость и сохраняет мышцы. Идеи: $foods.';
  }

  @override
  String get nInsSweetsTitle => 'Много сладкого';

  @override
  String nInsSweetsBody(Object share) {
    return 'Сладкое и сладкие напитки дают $share калорий. Попробуйте фрукты или йогурт.';
  }

  @override
  String get nInsAlcoholTitle => 'Калории из алкоголя';

  @override
  String nInsAlcoholBody(Object share) {
    return 'Алкоголь даёт $share калорий и повышает аппетит.';
  }

  @override
  String get nInsSnacksTitle => 'Много перекусов';

  @override
  String nInsSnacksBody(Object share) {
    return 'Перекусы дают $share калорий. Более сытные основные приёмы пищи уменьшают перекусы.';
  }

  @override
  String get nInsProduceTitle => 'Больше овощей и фруктов';

  @override
  String nInsProduceBody(Object grams) {
    return 'В среднем $grams г/день; рекомендуется не менее 400 г. Они малокалорийны и насыщают.';
  }

  @override
  String get nInsPlateauTitle => 'Вес стоит на месте';

  @override
  String get nInsPlateauBody =>
      'Среднее за 7 дней не снижалось 2 недели. Проверьте порции (взвешивайте) и записывайте напитки.';

  @override
  String get mealPlanTitle => 'План питания от Claude';

  @override
  String get mealPlanHelp =>
      'Отправляет норму, средние за 7 дней, частые продукты и бюджет на продукты; вы получите план на 3 дня со списком покупок. Перед отправкой видно, что именно уходит.';

  @override
  String get mealPlanNoKey =>
      'Добавьте ключ API Anthropic в Финансы → Настройки → Советы ИИ, чтобы получить план питания.';

  @override
  String get mealPlanAsk => 'Получить план питания';

  @override
  String get mealPlanSendTitle => 'Будут отправлены эти данные';

  @override
  String get mealPlanSendBody =>
      'Только агрегаты, без имени, контактов и банковских данных:';

  @override
  String get send => 'Отправить';

  @override
  String hubLeftFromIncome(Object amount) {
    return 'Остаток от дохода: $amount';
  }

  @override
  String get updateManualTitle => 'Установите обновление вручную';

  @override
  String get updateManualBody =>
      'Версия на этом ПК подписана иначе, чем обновление (например, тестовая сборка), поэтому оно не устанавливается автоматически. Установщик скачан: откройте папку и запустите выделенный файл. Если Windows его блокирует, скачайте его со страницы релиза.';

  @override
  String get updateShowInstaller => 'Открыть папку';

  @override
  String get ownAccountsTitle => 'Мои карты и счета';

  @override
  String get ownAccountsHint =>
      'Деньги, переведённые между ними, — это переводы, а не доходы или расходы. Добавляются сами из выписок. Платежи другими картами (например, Revolut) не учитываются.';

  @override
  String get ownAccountsEmpty =>
      'Пока нет: импортируйте выписку или добавьте карту.';

  @override
  String ownCardLabel(Object last4) {
    return 'Карта •••• $last4';
  }

  @override
  String ownAccountLabel(Object number) {
    return 'Счёт $number';
  }

  @override
  String get ownAddCard => 'Добавить карту';

  @override
  String get ownAddCardHint => 'Последние 4 цифры карты';

  @override
  String get reconcileTitle => 'Проверить и исправить данные';

  @override
  String get reconcileSubtitle =>
      'Убирает дубли и относит переводы между вашими картами к переводам';

  @override
  String get reconcileNothing => 'Всё в порядке: исправлять нечего.';

  @override
  String reconcileDone(Object duplicates, Object transfers) {
    return 'Удалено дублей: $duplicates. Переводов между вашими картами: $transfers.';
  }

  @override
  String importDuplicatesRemoved(Object count) {
    return 'Удалено дублей: $count';
  }

  @override
  String importOwnTransfers(Object count) {
    return 'Переводов между вашими картами: $count';
  }

  @override
  String get foreignCardsTitle => 'Другие карты (не учитываются)';

  @override
  String get foreignCardsHint =>
      'Платежи этими картами из уведомлений не входят в расходы. Нажмите на карту, если она всё же ваша.';

  @override
  String foreignCardAcceptTitle(Object last4) {
    return 'Карта •••• $last4 ваша?';
  }

  @override
  String get foreignCardAcceptBody =>
      'Она попадёт в список ваших карт, а её платежи снова будут учитываться.';

  @override
  String get foreignCardAccept => 'Моя';

  @override
  String reconcileForeign(Object count) {
    return 'Удалено платежей другими картами: $count';
  }
}
