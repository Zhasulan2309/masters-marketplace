// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Мастера рядом';

  @override
  String get loginTitle => 'Вход';

  @override
  String get phoneLabel => 'Номер телефона';

  @override
  String get codeLabel => 'Код из SMS';

  @override
  String get sendCode => 'Получить код';

  @override
  String get signIn => 'Войти';

  @override
  String get tabOrders => 'Заявки';

  @override
  String get tabShop => 'Магазин';

  @override
  String get tabChats => 'Чаты';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get comingSoon => 'Скоро здесь появится раздел';

  @override
  String get tabMasters => 'Мастера';

  @override
  String get searchHint => 'Поиск по имени';

  @override
  String get allCities => 'Все города';

  @override
  String get allCategories => 'Все';

  @override
  String rateFrom(String rate) {
    return 'от $rate тг/ч';
  }

  @override
  String experienceYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years года',
      many: '$years лет',
      few: '$years года',
      one: '$years год',
    );
    return 'Стаж: $_temp0';
  }

  @override
  String get noRatingYet => 'Нет оценок';

  @override
  String reviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count оценки',
      many: '$count оценок',
      few: '$count оценки',
      one: '$count оценка',
    );
    return '$_temp0';
  }

  @override
  String get mastersEmpty => 'Мастеров по вашему запросу не найдено';

  @override
  String get loadError => 'Не удалось загрузить данные';

  @override
  String get retry => 'Повторить';

  @override
  String get aboutMaster => 'О мастере';

  @override
  String get availableNow => 'Принимает заказы';

  @override
  String get unavailableNow => 'Сейчас занят';

  @override
  String get city => 'Город';

  @override
  String get hireMaster => 'Нанять мастера';

  @override
  String get hireSoon => 'Заявки появятся в следующей версии';

  @override
  String get loginAction => 'Войти';

  @override
  String get myOrders => 'Мои заявки';

  @override
  String get orderFeed => 'Лента';

  @override
  String get newOrder => 'Новая заявка';

  @override
  String get loginRequired => 'Войдите, чтобы работать с заявками';

  @override
  String get feedForSpecialists =>
      'Лента доступна мастерам с одобренной анкетой';

  @override
  String get noOrders => 'Заявок пока нет';

  @override
  String get orderTitleLabel => 'Что нужно сделать';

  @override
  String get orderDescriptionLabel => 'Описание';

  @override
  String get streetLabel => 'Адрес (улица, дом)';

  @override
  String get addressDetailsLabel => 'Квартира, этаж, домофон';

  @override
  String get budgetFromLabel => 'Бюджет от, тг';

  @override
  String get budgetToLabel => 'Бюджет до, тг';

  @override
  String get categoryLabel => 'Категория';

  @override
  String get publish => 'Опубликовать';

  @override
  String get requiredField => 'Обязательное поле';

  @override
  String bidsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отклика',
      many: '$count откликов',
      few: '$count отклика',
      one: '$count отклик',
    );
    return '$_temp0';
  }

  @override
  String get statusOPEN => 'Открыта';

  @override
  String get statusASSIGNED => 'Мастер выбран';

  @override
  String get statusIN_PROGRESS => 'В работе';

  @override
  String get statusCOMPLETED => 'Выполнена';

  @override
  String get statusCANCELLED => 'Отменена';

  @override
  String get statusDISPUTED => 'Спор';

  @override
  String get bidsTitle => 'Отклики';

  @override
  String get noBids => 'Откликов пока нет. Мастера скоро ответят';

  @override
  String get acceptBid => 'Выбрать';

  @override
  String get cancelOrder => 'Отменить заявку';

  @override
  String get yourBid => 'Ваш отклик';

  @override
  String get priceLabel => 'Цена, тг';

  @override
  String get hoursLabel => 'Срок, часов';

  @override
  String get messageLabel => 'Сообщение клиенту';

  @override
  String get sendBid => 'Откликнуться';

  @override
  String get withdrawBid => 'Отозвать отклик';

  @override
  String get bidPENDING => 'Ожидает выбора';

  @override
  String get bidACCEPTED => 'Вас выбрали!';

  @override
  String get bidREJECTED => 'Выбран другой мастер';

  @override
  String get bidWITHDRAWN => 'Отозван';

  @override
  String bidPrice(String price) {
    return '$price тг';
  }

  @override
  String budgetRange(String range) {
    return 'Бюджет: $range тг';
  }

  @override
  String get addressLabel => 'Адрес';

  @override
  String get chosenMaster => 'Выбран мастер';

  @override
  String get logout => 'Выйти';

  @override
  String hoursShort(String hours) {
    return '$hours ч';
  }

  @override
  String get orderCreated => 'Заявка опубликована';

  @override
  String get bidSent => 'Отклик отправлен';

  @override
  String get confirmCancel => 'Отменить заявку?';

  @override
  String get yes => 'Да';

  @override
  String get no => 'Нет';

  @override
  String get orderAddressHidden =>
      'Точный адрес откроется, если клиент выберет вас';

  @override
  String get heroTitle => 'Найдём мастера\nза пару минут';

  @override
  String get servicesTitle => 'Услуги';

  @override
  String get topMasters => 'Лучшие мастера';

  @override
  String get verifiedBadge => 'Проверен';

  @override
  String get verifiedNote => 'Документы проверены администратором';

  @override
  String get bestPrice => 'Лучшая цена';

  @override
  String get statRating => 'Рейтинг';

  @override
  String get statExperience => 'Опыт';

  @override
  String get statRate => 'Ставка';

  @override
  String get yearsUnit => 'лет';

  @override
  String get perHourUnit => 'тг/час';

  @override
  String get stepOpen => 'Заявка';

  @override
  String get stepChosen => 'Мастер';

  @override
  String get stepWork => 'Работа';

  @override
  String get stepDone => 'Готово';

  @override
  String codeSentTo(String phone) {
    return 'Код отправлен на $phone';
  }

  @override
  String get changeNumber => 'Изменить номер';

  @override
  String get loginSubtitle =>
      'Войдите, чтобы заказывать услуги и откликаться на заявки';

  @override
  String get welcomeTitle => 'Добро пожаловать';

  @override
  String mastersFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count мастера',
      many: '$count мастеров',
      few: '$count мастера',
      one: '$count мастер',
    );
    return '$_temp0';
  }

  @override
  String get tapToHire => 'Опишите задачу, и мастера пришлют цены';

  @override
  String get orderSectionWhat => 'Что нужно сделать';

  @override
  String get orderSectionWhere => 'Где';

  @override
  String get orderSectionBudget => 'Бюджет';
}
