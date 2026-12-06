import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_kk.dart';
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
/// import 'gen/app_localizations.dart';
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
    Locale('kk'),
    Locale('ru')
  ];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мастера рядом'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get loginTitle;

  /// No description provided for @phoneLabel.
  ///
  /// In ru, this message translates to:
  /// **'Номер телефона'**
  String get phoneLabel;

  /// No description provided for @codeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Код из SMS'**
  String get codeLabel;

  /// No description provided for @sendCode.
  ///
  /// In ru, this message translates to:
  /// **'Получить код'**
  String get sendCode;

  /// No description provided for @signIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get signIn;

  /// No description provided for @tabOrders.
  ///
  /// In ru, this message translates to:
  /// **'Заявки'**
  String get tabOrders;

  /// No description provided for @tabShop.
  ///
  /// In ru, this message translates to:
  /// **'Магазин'**
  String get tabShop;

  /// No description provided for @tabChats.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get tabChats;

  /// No description provided for @tabProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get tabProfile;

  /// No description provided for @comingSoon.
  ///
  /// In ru, this message translates to:
  /// **'Скоро здесь появится раздел'**
  String get comingSoon;

  /// No description provided for @tabMasters.
  ///
  /// In ru, this message translates to:
  /// **'Мастера'**
  String get tabMasters;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по имени'**
  String get searchHint;

  /// No description provided for @allCities.
  ///
  /// In ru, this message translates to:
  /// **'Все города'**
  String get allCities;

  /// No description provided for @allCategories.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get allCategories;

  /// No description provided for @rateFrom.
  ///
  /// In ru, this message translates to:
  /// **'от {rate} тг/ч'**
  String rateFrom(String rate);

  /// No description provided for @experienceYears.
  ///
  /// In ru, this message translates to:
  /// **'Стаж: {years, plural, one{{years} год} few{{years} года} many{{years} лет} other{{years} года}}'**
  String experienceYears(int years);

  /// No description provided for @noRatingYet.
  ///
  /// In ru, this message translates to:
  /// **'Нет оценок'**
  String get noRatingYet;

  /// No description provided for @reviewsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} оценка} few{{count} оценки} many{{count} оценок} other{{count} оценки}}'**
  String reviewsCount(int count);

  /// No description provided for @mastersEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Мастеров по вашему запросу не найдено'**
  String get mastersEmpty;

  /// No description provided for @loadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @aboutMaster.
  ///
  /// In ru, this message translates to:
  /// **'О мастере'**
  String get aboutMaster;

  /// No description provided for @availableNow.
  ///
  /// In ru, this message translates to:
  /// **'Принимает заказы'**
  String get availableNow;

  /// No description provided for @unavailableNow.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас занят'**
  String get unavailableNow;

  /// No description provided for @city.
  ///
  /// In ru, this message translates to:
  /// **'Город'**
  String get city;

  /// No description provided for @hireMaster.
  ///
  /// In ru, this message translates to:
  /// **'Нанять мастера'**
  String get hireMaster;

  /// No description provided for @hireSoon.
  ///
  /// In ru, this message translates to:
  /// **'Заявки появятся в следующей версии'**
  String get hireSoon;

  /// No description provided for @loginAction.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get loginAction;

  /// No description provided for @myOrders.
  ///
  /// In ru, this message translates to:
  /// **'Мои заявки'**
  String get myOrders;

  /// No description provided for @orderFeed.
  ///
  /// In ru, this message translates to:
  /// **'Лента'**
  String get orderFeed;

  /// No description provided for @newOrder.
  ///
  /// In ru, this message translates to:
  /// **'Новая заявка'**
  String get newOrder;

  /// No description provided for @loginRequired.
  ///
  /// In ru, this message translates to:
  /// **'Войдите, чтобы работать с заявками'**
  String get loginRequired;

  /// No description provided for @feedForSpecialists.
  ///
  /// In ru, this message translates to:
  /// **'Лента доступна мастерам с одобренной анкетой'**
  String get feedForSpecialists;

  /// No description provided for @noOrders.
  ///
  /// In ru, this message translates to:
  /// **'Заявок пока нет'**
  String get noOrders;

  /// No description provided for @orderTitleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать'**
  String get orderTitleLabel;

  /// No description provided for @orderDescriptionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get orderDescriptionLabel;

  /// No description provided for @streetLabel.
  ///
  /// In ru, this message translates to:
  /// **'Адрес (улица, дом)'**
  String get streetLabel;

  /// No description provided for @addressDetailsLabel.
  ///
  /// In ru, this message translates to:
  /// **'Квартира, этаж, домофон'**
  String get addressDetailsLabel;

  /// No description provided for @budgetFromLabel.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет от, тг'**
  String get budgetFromLabel;

  /// No description provided for @budgetToLabel.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет до, тг'**
  String get budgetToLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get categoryLabel;

  /// No description provided for @publish.
  ///
  /// In ru, this message translates to:
  /// **'Опубликовать'**
  String get publish;

  /// No description provided for @requiredField.
  ///
  /// In ru, this message translates to:
  /// **'Обязательное поле'**
  String get requiredField;

  /// No description provided for @bidsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} отклик} few{{count} отклика} many{{count} откликов} other{{count} отклика}}'**
  String bidsCount(int count);

  /// No description provided for @statusOPEN.
  ///
  /// In ru, this message translates to:
  /// **'Открыта'**
  String get statusOPEN;

  /// No description provided for @statusASSIGNED.
  ///
  /// In ru, this message translates to:
  /// **'Мастер выбран'**
  String get statusASSIGNED;

  /// No description provided for @statusIN_PROGRESS.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get statusIN_PROGRESS;

  /// No description provided for @statusCOMPLETED.
  ///
  /// In ru, this message translates to:
  /// **'Выполнена'**
  String get statusCOMPLETED;

  /// No description provided for @statusCANCELLED.
  ///
  /// In ru, this message translates to:
  /// **'Отменена'**
  String get statusCANCELLED;

  /// No description provided for @statusDISPUTED.
  ///
  /// In ru, this message translates to:
  /// **'Спор'**
  String get statusDISPUTED;

  /// No description provided for @bidsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отклики'**
  String get bidsTitle;

  /// No description provided for @noBids.
  ///
  /// In ru, this message translates to:
  /// **'Откликов пока нет. Мастера скоро ответят'**
  String get noBids;

  /// No description provided for @acceptBid.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать'**
  String get acceptBid;

  /// No description provided for @cancelOrder.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заявку'**
  String get cancelOrder;

  /// No description provided for @yourBid.
  ///
  /// In ru, this message translates to:
  /// **'Ваш отклик'**
  String get yourBid;

  /// No description provided for @priceLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цена, тг'**
  String get priceLabel;

  /// No description provided for @hoursLabel.
  ///
  /// In ru, this message translates to:
  /// **'Срок, часов'**
  String get hoursLabel;

  /// No description provided for @messageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение клиенту'**
  String get messageLabel;

  /// No description provided for @sendBid.
  ///
  /// In ru, this message translates to:
  /// **'Откликнуться'**
  String get sendBid;

  /// No description provided for @withdrawBid.
  ///
  /// In ru, this message translates to:
  /// **'Отозвать отклик'**
  String get withdrawBid;

  /// No description provided for @bidPENDING.
  ///
  /// In ru, this message translates to:
  /// **'Ожидает выбора'**
  String get bidPENDING;

  /// No description provided for @bidACCEPTED.
  ///
  /// In ru, this message translates to:
  /// **'Вас выбрали!'**
  String get bidACCEPTED;

  /// No description provided for @bidREJECTED.
  ///
  /// In ru, this message translates to:
  /// **'Выбран другой мастер'**
  String get bidREJECTED;

  /// No description provided for @bidWITHDRAWN.
  ///
  /// In ru, this message translates to:
  /// **'Отозван'**
  String get bidWITHDRAWN;

  /// No description provided for @bidPrice.
  ///
  /// In ru, this message translates to:
  /// **'{price} тг'**
  String bidPrice(String price);

  /// No description provided for @budgetRange.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет: {range} тг'**
  String budgetRange(String range);

  /// No description provided for @addressLabel.
  ///
  /// In ru, this message translates to:
  /// **'Адрес'**
  String get addressLabel;

  /// No description provided for @chosenMaster.
  ///
  /// In ru, this message translates to:
  /// **'Выбран мастер'**
  String get chosenMaster;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @hoursShort.
  ///
  /// In ru, this message translates to:
  /// **'{hours} ч'**
  String hoursShort(String hours);

  /// No description provided for @orderCreated.
  ///
  /// In ru, this message translates to:
  /// **'Заявка опубликована'**
  String get orderCreated;

  /// No description provided for @bidSent.
  ///
  /// In ru, this message translates to:
  /// **'Отклик отправлен'**
  String get bidSent;

  /// No description provided for @confirmCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заявку?'**
  String get confirmCancel;

  /// No description provided for @yes.
  ///
  /// In ru, this message translates to:
  /// **'Да'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get no;

  /// No description provided for @orderAddressHidden.
  ///
  /// In ru, this message translates to:
  /// **'Точный адрес откроется, если клиент выберет вас'**
  String get orderAddressHidden;

  /// No description provided for @heroTitle.
  ///
  /// In ru, this message translates to:
  /// **'Найдём мастера\nза пару минут'**
  String get heroTitle;

  /// No description provided for @servicesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Услуги'**
  String get servicesTitle;

  /// No description provided for @topMasters.
  ///
  /// In ru, this message translates to:
  /// **'Лучшие мастера'**
  String get topMasters;

  /// No description provided for @verifiedBadge.
  ///
  /// In ru, this message translates to:
  /// **'Проверен'**
  String get verifiedBadge;

  /// No description provided for @verifiedNote.
  ///
  /// In ru, this message translates to:
  /// **'Документы проверены администратором'**
  String get verifiedNote;

  /// No description provided for @bestPrice.
  ///
  /// In ru, this message translates to:
  /// **'Лучшая цена'**
  String get bestPrice;

  /// No description provided for @statRating.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг'**
  String get statRating;

  /// No description provided for @statExperience.
  ///
  /// In ru, this message translates to:
  /// **'Опыт'**
  String get statExperience;

  /// No description provided for @statRate.
  ///
  /// In ru, this message translates to:
  /// **'Ставка'**
  String get statRate;

  /// No description provided for @yearsUnit.
  ///
  /// In ru, this message translates to:
  /// **'лет'**
  String get yearsUnit;

  /// No description provided for @perHourUnit.
  ///
  /// In ru, this message translates to:
  /// **'тг/час'**
  String get perHourUnit;

  /// No description provided for @stepOpen.
  ///
  /// In ru, this message translates to:
  /// **'Заявка'**
  String get stepOpen;

  /// No description provided for @stepChosen.
  ///
  /// In ru, this message translates to:
  /// **'Мастер'**
  String get stepChosen;

  /// No description provided for @stepWork.
  ///
  /// In ru, this message translates to:
  /// **'Работа'**
  String get stepWork;

  /// No description provided for @stepDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get stepDone;

  /// No description provided for @codeSentTo.
  ///
  /// In ru, this message translates to:
  /// **'Код отправлен на {phone}'**
  String codeSentTo(String phone);

  /// No description provided for @changeNumber.
  ///
  /// In ru, this message translates to:
  /// **'Изменить номер'**
  String get changeNumber;

  /// No description provided for @loginSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Войдите, чтобы заказывать услуги и откликаться на заявки'**
  String get loginSubtitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добро пожаловать'**
  String get welcomeTitle;

  /// No description provided for @mastersFound.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} мастер} few{{count} мастера} many{{count} мастеров} other{{count} мастера}}'**
  String mastersFound(int count);

  /// No description provided for @tapToHire.
  ///
  /// In ru, this message translates to:
  /// **'Опишите задачу, и мастера пришлют цены'**
  String get tapToHire;

  /// No description provided for @orderSectionWhat.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать'**
  String get orderSectionWhat;

  /// No description provided for @orderSectionWhere.
  ///
  /// In ru, this message translates to:
  /// **'Где'**
  String get orderSectionWhere;

  /// No description provided for @orderSectionBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет'**
  String get orderSectionBudget;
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
      <String>['kk', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'kk':
      return AppLocalizationsKk();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
