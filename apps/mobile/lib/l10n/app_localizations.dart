import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ky.dart';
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
    Locale('ky'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'KG Transport'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вход'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Введите номер телефона — пришлём код в WhatsApp'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In ru, this message translates to:
  /// **'Номер телефона'**
  String get phoneLabel;

  /// No description provided for @phoneInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите 9 цифр номера'**
  String get phoneInvalid;

  /// No description provided for @getCode.
  ///
  /// In ru, this message translates to:
  /// **'Получить код'**
  String get getCode;

  /// No description provided for @getCodeSms.
  ///
  /// In ru, this message translates to:
  /// **'Получить код по SMS'**
  String get getCodeSms;

  /// No description provided for @otpTitle.
  ///
  /// In ru, this message translates to:
  /// **'Код подтверждения'**
  String get otpTitle;

  /// No description provided for @otpSentWhatsapp.
  ///
  /// In ru, this message translates to:
  /// **'Отправили код в WhatsApp на {phone}'**
  String otpSentWhatsapp(String phone);

  /// No description provided for @otpSentSms.
  ///
  /// In ru, this message translates to:
  /// **'Отправили SMS с кодом на {phone}'**
  String otpSentSms(String phone);

  /// No description provided for @resendIn.
  ///
  /// In ru, this message translates to:
  /// **'Отправить снова через {seconds} с'**
  String resendIn(int seconds);

  /// No description provided for @resend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить код снова'**
  String get resend;

  /// No description provided for @changeNumber.
  ///
  /// In ru, this message translates to:
  /// **'Изменить номер'**
  String get changeNumber;

  /// No description provided for @roleClient.
  ///
  /// In ru, this message translates to:
  /// **'Заказчик'**
  String get roleClient;

  /// No description provided for @roleDriver.
  ///
  /// In ru, this message translates to:
  /// **'Водитель'**
  String get roleDriver;

  /// No description provided for @language.
  ///
  /// In ru, this message translates to:
  /// **'Язык'**
  String get language;

  /// No description provided for @yourName.
  ///
  /// In ru, this message translates to:
  /// **'Ваше имя'**
  String get yourName;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @myGarage.
  ///
  /// In ru, this message translates to:
  /// **'Мой гараж'**
  String get myGarage;

  /// No description provided for @verification.
  ///
  /// In ru, this message translates to:
  /// **'Проверка документов'**
  String get verification;

  /// No description provided for @moduleIntercity.
  ///
  /// In ru, this message translates to:
  /// **'Межгород'**
  String get moduleIntercity;

  /// No description provided for @moduleCargo.
  ///
  /// In ru, this message translates to:
  /// **'Грузоперевозки'**
  String get moduleCargo;

  /// No description provided for @moduleSpecial.
  ///
  /// In ru, this message translates to:
  /// **'Спецтехника'**
  String get moduleSpecial;

  /// No description provided for @comingSoon.
  ///
  /// In ru, this message translates to:
  /// **'Скоро'**
  String get comingSoon;

  /// No description provided for @activeVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Активный транспорт'**
  String get activeVehicle;

  /// No description provided for @noActiveVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите машину в гараже'**
  String get noActiveVehicle;

  /// No description provided for @addVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить транспорт'**
  String get addVehicle;

  /// No description provided for @emptyGarage.
  ///
  /// In ru, this message translates to:
  /// **'В гараже пока нет транспорта'**
  String get emptyGarage;

  /// No description provided for @active.
  ///
  /// In ru, this message translates to:
  /// **'Активная'**
  String get active;

  /// No description provided for @makeActive.
  ///
  /// In ru, this message translates to:
  /// **'Сделать активной'**
  String get makeActive;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @category.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get category;

  /// No description provided for @make.
  ///
  /// In ru, this message translates to:
  /// **'Марка'**
  String get make;

  /// No description provided for @model.
  ///
  /// In ru, this message translates to:
  /// **'Модель'**
  String get model;

  /// No description provided for @year.
  ///
  /// In ru, this message translates to:
  /// **'Год выпуска'**
  String get year;

  /// No description provided for @plate.
  ///
  /// In ru, this message translates to:
  /// **'Госномер'**
  String get plate;

  /// No description provided for @plateHint.
  ///
  /// In ru, this message translates to:
  /// **'01 KG 123 ABC'**
  String get plateHint;

  /// No description provided for @color.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get color;

  /// No description provided for @specSeats.
  ///
  /// In ru, this message translates to:
  /// **'Пассажирских мест'**
  String get specSeats;

  /// No description provided for @specPayloadKg.
  ///
  /// In ru, this message translates to:
  /// **'Грузоподъёмность, кг'**
  String get specPayloadKg;

  /// No description provided for @specCargoVolumeM3.
  ///
  /// In ru, this message translates to:
  /// **'Объём кузова, м³'**
  String get specCargoVolumeM3;

  /// No description provided for @specLiftCapacityT.
  ///
  /// In ru, this message translates to:
  /// **'Грузоподъёмность крана, т'**
  String get specLiftCapacityT;

  /// No description provided for @specBoomReachM.
  ///
  /// In ru, this message translates to:
  /// **'Вылет стрелы, м'**
  String get specBoomReachM;

  /// No description provided for @specBucketVolumeM3.
  ///
  /// In ru, this message translates to:
  /// **'Объём ковша, м³'**
  String get specBucketVolumeM3;

  /// No description provided for @requiredField.
  ///
  /// In ru, this message translates to:
  /// **'Обязательное поле'**
  String get requiredField;

  /// No description provided for @invalidNumber.
  ///
  /// In ru, this message translates to:
  /// **'Введите число'**
  String get invalidNumber;

  /// No description provided for @photos.
  ///
  /// In ru, this message translates to:
  /// **'Фото транспорта'**
  String get photos;

  /// No description provided for @addPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Добавить фото'**
  String get addPhoto;

  /// No description provided for @statusDraft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get statusDraft;

  /// No description provided for @statusPending.
  ///
  /// In ru, this message translates to:
  /// **'На проверке'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In ru, this message translates to:
  /// **'Одобрено'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонено'**
  String get statusRejected;

  /// No description provided for @driverSection.
  ///
  /// In ru, this message translates to:
  /// **'Водитель'**
  String get driverSection;

  /// No description provided for @vehiclesSection.
  ///
  /// In ru, this message translates to:
  /// **'Транспорт'**
  String get vehiclesSection;

  /// No description provided for @docDriverLicenseFront.
  ///
  /// In ru, this message translates to:
  /// **'ВУ — лицевая сторона'**
  String get docDriverLicenseFront;

  /// No description provided for @docDriverLicenseBack.
  ///
  /// In ru, this message translates to:
  /// **'ВУ — оборотная сторона'**
  String get docDriverLicenseBack;

  /// No description provided for @docSelfieWithLicense.
  ///
  /// In ru, this message translates to:
  /// **'Селфи с ВУ в руке'**
  String get docSelfieWithLicense;

  /// No description provided for @docVehicleRegFront.
  ///
  /// In ru, this message translates to:
  /// **'Техпаспорт — лицевая сторона'**
  String get docVehicleRegFront;

  /// No description provided for @docVehicleRegBack.
  ///
  /// In ru, this message translates to:
  /// **'Техпаспорт — оборотная сторона'**
  String get docVehicleRegBack;

  /// No description provided for @docOperatorLicense.
  ///
  /// In ru, this message translates to:
  /// **'Удостоверение машиниста'**
  String get docOperatorLicense;

  /// No description provided for @licenseNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер ВУ'**
  String get licenseNumber;

  /// No description provided for @licenseExpires.
  ///
  /// In ru, this message translates to:
  /// **'ВУ действует до'**
  String get licenseExpires;

  /// No description provided for @upload.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить'**
  String get upload;

  /// No description provided for @reupload.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить заново'**
  String get reupload;

  /// No description provided for @submitForReview.
  ///
  /// In ru, this message translates to:
  /// **'Отправить на проверку'**
  String get submitForReview;

  /// No description provided for @rejectedReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина: {reason}'**
  String rejectedReason(String reason);

  /// No description provided for @pendingHint.
  ///
  /// In ru, this message translates to:
  /// **'Документы на проверке. Обычно это занимает до 24 часов.'**
  String get pendingHint;

  /// No description provided for @approvedHint.
  ///
  /// In ru, this message translates to:
  /// **'Проверка пройдена — можно принимать заказы'**
  String get approvedHint;

  /// No description provided for @camera.
  ///
  /// In ru, this message translates to:
  /// **'Камера'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In ru, this message translates to:
  /// **'Галерея'**
  String get gallery;

  /// No description provided for @networkError.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения с сервером'**
  String get networkError;

  /// No description provided for @unknownError.
  ///
  /// In ru, this message translates to:
  /// **'Что-то пошло не так'**
  String get unknownError;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// Полоса внизу экрана в веб-демо
  ///
  /// In ru, this message translates to:
  /// **'Демо: данные живут только в этой вкладке. Код для входа — 111111, документы «одобряются» через 15 сек.'**
  String get demoNotice;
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
      <String>['ky', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ky':
      return AppLocalizationsKy();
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
