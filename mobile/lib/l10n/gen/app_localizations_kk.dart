// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kazakh (`kk`).
class AppLocalizationsKk extends AppLocalizations {
  AppLocalizationsKk([String locale = 'kk']) : super(locale);

  @override
  String get appTitle => 'Шеберлер жақын';

  @override
  String get loginTitle => 'Кіру';

  @override
  String get phoneLabel => 'Телефон нөмірі';

  @override
  String get codeLabel => 'SMS-тегі код';

  @override
  String get sendCode => 'Код алу';

  @override
  String get signIn => 'Кіру';

  @override
  String get tabOrders => 'Өтінімдер';

  @override
  String get tabShop => 'Дүкен';

  @override
  String get tabChats => 'Чаттар';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get comingSoon => 'Бұл бөлім жақында қосылады';

  @override
  String get tabMasters => 'Шеберлер';

  @override
  String get searchHint => 'Аты бойынша іздеу';

  @override
  String get allCities => 'Барлық қалалар';

  @override
  String get allCategories => 'Барлығы';

  @override
  String rateFrom(String rate) {
    return 'сағатына $rate тг-ден';
  }

  @override
  String experienceYears(int years) {
    return 'Тәжірибе: $years жыл';
  }

  @override
  String get noRatingYet => 'Баға жоқ';

  @override
  String reviewsCount(int count) {
    return '$count баға';
  }

  @override
  String get mastersEmpty => 'Сұранысыңыз бойынша шебер табылмады';

  @override
  String get loadError => 'Деректерді жүктеу мүмкін болмады';

  @override
  String get retry => 'Қайталау';

  @override
  String get aboutMaster => 'Шебер туралы';

  @override
  String get availableNow => 'Тапсырыс қабылдайды';

  @override
  String get unavailableNow => 'Қазір бос емес';

  @override
  String get city => 'Қала';

  @override
  String get hireMaster => 'Шеберді жалдау';

  @override
  String get hireSoon => 'Өтінімдер келесі нұсқада қосылады';

  @override
  String get loginAction => 'Кіру';

  @override
  String get myOrders => 'Менің өтінімдерім';

  @override
  String get orderFeed => 'Лента';

  @override
  String get newOrder => 'Жаңа өтінім';

  @override
  String get loginRequired => 'Өтінімдермен жұмыс істеу үшін жүйеге кіріңіз';

  @override
  String get feedForSpecialists =>
      'Лента анкетасы бекітілген шеберлерге қолжетімді';

  @override
  String get noOrders => 'Әзірге өтінім жоқ';

  @override
  String get orderTitleLabel => 'Не істеу керек';

  @override
  String get orderDescriptionLabel => 'Сипаттама';

  @override
  String get streetLabel => 'Мекенжай (көше, үй)';

  @override
  String get addressDetailsLabel => 'Пәтер, қабат, домофон';

  @override
  String get budgetFromLabel => 'Бюджет, бастап, тг';

  @override
  String get budgetToLabel => 'Бюджет, дейін, тг';

  @override
  String get categoryLabel => 'Санат';

  @override
  String get publish => 'Жариялау';

  @override
  String get requiredField => 'Міндетті өріс';

  @override
  String bidsCount(int count) {
    return '$count жауап';
  }

  @override
  String get statusOPEN => 'Ашық';

  @override
  String get statusASSIGNED => 'Шебер таңдалды';

  @override
  String get statusIN_PROGRESS => 'Жұмыста';

  @override
  String get statusCOMPLETED => 'Орындалды';

  @override
  String get statusCANCELLED => 'Бас тартылды';

  @override
  String get statusDISPUTED => 'Дау';

  @override
  String get bidsTitle => 'Жауаптар';

  @override
  String get noBids => 'Әзірге жауап жоқ. Шеберлер жақында жауап береді';

  @override
  String get acceptBid => 'Таңдау';

  @override
  String get cancelOrder => 'Өтінімнен бас тарту';

  @override
  String get yourBid => 'Сіздің жауабыңыз';

  @override
  String get priceLabel => 'Бағасы, тг';

  @override
  String get hoursLabel => 'Мерзімі, сағат';

  @override
  String get messageLabel => 'Клиентке хабарлама';

  @override
  String get sendBid => 'Жауап беру';

  @override
  String get withdrawBid => 'Жауапты қайтару';

  @override
  String get bidPENDING => 'Таңдауды күтуде';

  @override
  String get bidACCEPTED => 'Сізді таңдады!';

  @override
  String get bidREJECTED => 'Басқа шебер таңдалды';

  @override
  String get bidWITHDRAWN => 'Қайтарылды';

  @override
  String bidPrice(String price) {
    return '$price тг';
  }

  @override
  String budgetRange(String range) {
    return 'Бюджет: $range тг';
  }

  @override
  String get addressLabel => 'Мекенжай';

  @override
  String get chosenMaster => 'Таңдалған шебер';

  @override
  String get logout => 'Шығу';

  @override
  String hoursShort(String hours) {
    return '$hours сағ';
  }

  @override
  String get orderCreated => 'Өтінім жарияланды';

  @override
  String get bidSent => 'Жауап жіберілді';

  @override
  String get confirmCancel => 'Өтінімнен бас тарту керек пе?';

  @override
  String get yes => 'Иә';

  @override
  String get no => 'Жоқ';

  @override
  String get orderAddressHidden =>
      'Клиент сізді таңдаса, нақты мекенжай ашылады';

  @override
  String get heroTitle => 'Шеберді бірнеше\nминутта табамыз';

  @override
  String get servicesTitle => 'Қызметтер';

  @override
  String get topMasters => 'Үздік шеберлер';

  @override
  String get verifiedBadge => 'Тексерілген';

  @override
  String get verifiedNote => 'Құжаттарды әкімші тексерді';

  @override
  String get bestPrice => 'Үздік баға';

  @override
  String get statRating => 'Рейтинг';

  @override
  String get statExperience => 'Тәжірибе';

  @override
  String get statRate => 'Бағасы';

  @override
  String get yearsUnit => 'жыл';

  @override
  String get perHourUnit => 'тг/сағ';

  @override
  String get stepOpen => 'Өтінім';

  @override
  String get stepChosen => 'Шебер';

  @override
  String get stepWork => 'Жұмыс';

  @override
  String get stepDone => 'Дайын';

  @override
  String codeSentTo(String phone) {
    return 'Код $phone нөміріне жіберілді';
  }

  @override
  String get changeNumber => 'Нөмірді өзгерту';

  @override
  String get loginSubtitle =>
      'Қызмет тапсырыс беру және өтінімдерге жауап беру үшін кіріңіз';

  @override
  String get welcomeTitle => 'Қош келдіңіз';

  @override
  String mastersFound(int count) {
    return '$count шебер';
  }

  @override
  String get tapToHire => 'Тапсырманы сипаттаңыз, шеберлер баға ұсынады';

  @override
  String get orderSectionWhat => 'Не істеу керек';

  @override
  String get orderSectionWhere => 'Қайда';

  @override
  String get orderSectionBudget => 'Бюджет';
}
