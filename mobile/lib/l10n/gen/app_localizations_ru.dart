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
}
