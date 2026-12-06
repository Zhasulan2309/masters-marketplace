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
}
