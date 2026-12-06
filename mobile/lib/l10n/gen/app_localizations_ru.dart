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
}
