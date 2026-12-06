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

  /// No description provided for @newcomer.
  ///
  /// In ru, this message translates to:
  /// **'Новичок'**
  String get newcomer;

  /// No description provided for @noName.
  ///
  /// In ru, this message translates to:
  /// **'Без имени'**
  String get noName;

  /// No description provided for @call.
  ///
  /// In ru, this message translates to:
  /// **'Позвонить'**
  String get call;

  /// No description provided for @back.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get back;

  /// No description provided for @locationUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить местоположение — выберите точку на карте'**
  String get locationUnavailable;

  /// No description provided for @pickPlaceHint.
  ///
  /// In ru, this message translates to:
  /// **'Передвиньте карту, чтобы булавка встала на место, и укажите адрес или ориентир'**
  String get pickPlaceHint;

  /// No description provided for @address.
  ///
  /// In ru, this message translates to:
  /// **'Адрес или ориентир'**
  String get address;

  /// No description provided for @addressHint.
  ///
  /// In ru, this message translates to:
  /// **'ул. Токтогула 100, у ворот'**
  String get addressHint;

  /// No description provided for @done.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get done;

  /// No description provided for @searchLocality.
  ///
  /// In ru, this message translates to:
  /// **'Город или село'**
  String get searchLocality;

  /// No description provided for @popular.
  ///
  /// In ru, this message translates to:
  /// **'Популярные'**
  String get popular;

  /// No description provided for @nothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не нашли'**
  String get nothingFound;

  /// No description provided for @workBlockedBilling.
  ///
  /// In ru, this message translates to:
  /// **'Нужен баланс или смена'**
  String get workBlockedBilling;

  /// No description provided for @workBlockedVerification.
  ///
  /// In ru, this message translates to:
  /// **'Нужна проверка документов'**
  String get workBlockedVerification;

  /// No description provided for @openWallet.
  ///
  /// In ru, this message translates to:
  /// **'Открыть кошелёк'**
  String get openWallet;

  /// No description provided for @reviewThanks.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо за отзыв!'**
  String get reviewThanks;

  /// No description provided for @rateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оцените: {whom}'**
  String rateTitle(String whom);

  /// No description provided for @reviewComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий (необязательно)'**
  String get reviewComment;

  /// No description provided for @send.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get send;

  /// No description provided for @tripScheduled.
  ///
  /// In ru, this message translates to:
  /// **'По расписанию'**
  String get tripScheduled;

  /// No description provided for @tripInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В пути'**
  String get tripInProgress;

  /// No description provided for @tripCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Завершён'**
  String get tripCompleted;

  /// No description provided for @tripCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменён'**
  String get tripCancelled;

  /// No description provided for @bookingPending.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт водителя'**
  String get bookingPending;

  /// No description provided for @bookingConfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждено'**
  String get bookingConfirmed;

  /// No description provided for @bookingRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонено'**
  String get bookingRejected;

  /// No description provided for @bookingCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменено'**
  String get bookingCancelled;

  /// No description provided for @bookingCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Поездка завершена'**
  String get bookingCompleted;

  /// No description provided for @bookingNoShow.
  ///
  /// In ru, this message translates to:
  /// **'Не пришёл'**
  String get bookingNoShow;

  /// No description provided for @cargoSearching.
  ///
  /// In ru, this message translates to:
  /// **'Ищем водителя'**
  String get cargoSearching;

  /// No description provided for @cargoAssigned.
  ///
  /// In ru, this message translates to:
  /// **'Водитель едет'**
  String get cargoAssigned;

  /// No description provided for @cargoArrived.
  ///
  /// In ru, this message translates to:
  /// **'Водитель на месте'**
  String get cargoArrived;

  /// No description provided for @cargoLoading.
  ///
  /// In ru, this message translates to:
  /// **'Погрузка'**
  String get cargoLoading;

  /// No description provided for @cargoInTransit.
  ///
  /// In ru, this message translates to:
  /// **'Везём груз'**
  String get cargoInTransit;

  /// No description provided for @cargoCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Доставлено'**
  String get cargoCompleted;

  /// No description provided for @cargoCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменён'**
  String get cargoCancelled;

  /// No description provided for @cargoExpired.
  ///
  /// In ru, this message translates to:
  /// **'Никто не откликнулся'**
  String get cargoExpired;

  /// No description provided for @actionArrived.
  ///
  /// In ru, this message translates to:
  /// **'Я на месте'**
  String get actionArrived;

  /// No description provided for @actionLoading.
  ///
  /// In ru, this message translates to:
  /// **'Начать погрузку'**
  String get actionLoading;

  /// No description provided for @actionInTransit.
  ///
  /// In ru, this message translates to:
  /// **'Груз в пути'**
  String get actionInTransit;

  /// No description provided for @actionCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Доставил'**
  String get actionCompleted;

  /// No description provided for @cargoTypeMoving.
  ///
  /// In ru, this message translates to:
  /// **'Переезд'**
  String get cargoTypeMoving;

  /// No description provided for @cargoTypeConstruction.
  ///
  /// In ru, this message translates to:
  /// **'Стройматериалы'**
  String get cargoTypeConstruction;

  /// No description provided for @cargoTypeFurniture.
  ///
  /// In ru, this message translates to:
  /// **'Мебель'**
  String get cargoTypeFurniture;

  /// No description provided for @cargoTypeAppliances.
  ///
  /// In ru, this message translates to:
  /// **'Техника'**
  String get cargoTypeAppliances;

  /// No description provided for @cargoTypeFood.
  ///
  /// In ru, this message translates to:
  /// **'Продукты'**
  String get cargoTypeFood;

  /// No description provided for @cargoTypeOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get cargoTypeOther;

  /// No description provided for @equipmentFree.
  ///
  /// In ru, this message translates to:
  /// **'Свободен'**
  String get equipmentFree;

  /// No description provided for @equipmentBusy.
  ///
  /// In ru, this message translates to:
  /// **'Занят'**
  String get equipmentBusy;

  /// No description provided for @equipmentOffline.
  ///
  /// In ru, this message translates to:
  /// **'Не работает'**
  String get equipmentOffline;

  /// No description provided for @requestPending.
  ///
  /// In ru, this message translates to:
  /// **'Ждёт ответа'**
  String get requestPending;

  /// No description provided for @requestAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Принята'**
  String get requestAccepted;

  /// No description provided for @requestRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонена'**
  String get requestRejected;

  /// No description provided for @requestInProgress.
  ///
  /// In ru, this message translates to:
  /// **'Идут работы'**
  String get requestInProgress;

  /// No description provided for @requestCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Выполнена'**
  String get requestCompleted;

  /// No description provided for @requestCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменена'**
  String get requestCancelled;

  /// No description provided for @txTopup.
  ///
  /// In ru, this message translates to:
  /// **'Пополнение'**
  String get txTopup;

  /// No description provided for @txShift.
  ///
  /// In ru, this message translates to:
  /// **'Смена'**
  String get txShift;

  /// No description provided for @txCommission.
  ///
  /// In ru, this message translates to:
  /// **'Комиссия'**
  String get txCommission;

  /// No description provided for @txRefund.
  ///
  /// In ru, this message translates to:
  /// **'Возврат комиссии'**
  String get txRefund;

  /// No description provided for @txBonus.
  ///
  /// In ru, this message translates to:
  /// **'Бонус'**
  String get txBonus;

  /// No description provided for @txAdjustment.
  ///
  /// In ru, this message translates to:
  /// **'Корректировка'**
  String get txAdjustment;

  /// No description provided for @nBookingRequested.
  ///
  /// In ru, this message translates to:
  /// **'Новая заявка на рейс'**
  String get nBookingRequested;

  /// No description provided for @nBookingConfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Водитель подтвердил бронь'**
  String get nBookingConfirmed;

  /// No description provided for @nBookingRejected.
  ///
  /// In ru, this message translates to:
  /// **'Водитель отклонил бронь'**
  String get nBookingRejected;

  /// No description provided for @nBookingCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Пассажир отменил бронь'**
  String get nBookingCancelled;

  /// No description provided for @nTripCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Рейс отменён водителем'**
  String get nTripCancelled;

  /// No description provided for @nTripStarted.
  ///
  /// In ru, this message translates to:
  /// **'Рейс отправился'**
  String get nTripStarted;

  /// No description provided for @nTripCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Рейс завершён — оцените поездку'**
  String get nTripCompleted;

  /// No description provided for @nOfferReceived.
  ///
  /// In ru, this message translates to:
  /// **'Новое предложение по вашему грузу'**
  String get nOfferReceived;

  /// No description provided for @nOfferAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Заказчик выбрал вас — заказ ваш!'**
  String get nOfferAccepted;

  /// No description provided for @nOrderCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Заказчик отменил заказ, комиссия возвращена'**
  String get nOrderCancelled;

  /// No description provided for @nCargoStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус заказа изменился'**
  String get nCargoStatus;

  /// No description provided for @nRequestReceived.
  ///
  /// In ru, this message translates to:
  /// **'Новая заявка на технику'**
  String get nRequestReceived;

  /// No description provided for @nRequestAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Владелец принял заявку'**
  String get nRequestAccepted;

  /// No description provided for @nRequestRejected.
  ///
  /// In ru, this message translates to:
  /// **'Владелец отклонил заявку'**
  String get nRequestRejected;

  /// No description provided for @nRequestCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Заказчик отменил заявку'**
  String get nRequestCancelled;

  /// No description provided for @nSpecialStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус заявки изменился'**
  String get nSpecialStatus;

  /// No description provided for @nGeneric.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление'**
  String get nGeneric;

  /// No description provided for @boomShort.
  ///
  /// In ru, this message translates to:
  /// **'стрела'**
  String get boomShort;

  /// No description provided for @bucketShort.
  ///
  /// In ru, this message translates to:
  /// **'ковш'**
  String get bucketShort;

  /// No description provided for @tabHome.
  ///
  /// In ru, this message translates to:
  /// **'Главная'**
  String get tabHome;

  /// No description provided for @tabActivity.
  ///
  /// In ru, this message translates to:
  /// **'Мои'**
  String get tabActivity;

  /// No description provided for @tabWallet.
  ///
  /// In ru, this message translates to:
  /// **'Кошелёк'**
  String get tabWallet;

  /// No description provided for @tabProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get tabProfile;

  /// No description provided for @notifications.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get notifications;

  /// No description provided for @noNotifications.
  ///
  /// In ru, this message translates to:
  /// **'Пока тихо'**
  String get noNotifications;

  /// No description provided for @noNotificationsHint.
  ///
  /// In ru, this message translates to:
  /// **'Здесь появятся брони, предложения и статусы заказов'**
  String get noNotificationsHint;

  /// No description provided for @helloAnon.
  ///
  /// In ru, this message translates to:
  /// **'Салам!'**
  String get helloAnon;

  /// No description provided for @hello.
  ///
  /// In ru, this message translates to:
  /// **'Салам, {name}!'**
  String hello(String name);

  /// No description provided for @homeClientSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Поездка, груз или техника — найдём за минуты'**
  String get homeClientSubtitle;

  /// No description provided for @homeDriverSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Рабочий режим: заказы, рейсы и техника'**
  String get homeDriverSubtitle;

  /// No description provided for @whatToDo.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сегодня?'**
  String get whatToDo;

  /// No description provided for @intercityPitch.
  ///
  /// In ru, this message translates to:
  /// **'Места в машине и посылки между городами и сёлами'**
  String get intercityPitch;

  /// No description provided for @cargoPitch.
  ///
  /// In ru, this message translates to:
  /// **'Назовите цену — водители откликнутся'**
  String get cargoPitch;

  /// No description provided for @specialPitch.
  ///
  /// In ru, this message translates to:
  /// **'Краны, экскаваторы и манипуляторы на карте'**
  String get specialPitch;

  /// No description provided for @becomeDriverHint.
  ///
  /// In ru, this message translates to:
  /// **'Есть машина или спецтехника? Переключитесь на «Водитель» и зарабатывайте'**
  String get becomeDriverHint;

  /// No description provided for @popularRoutes.
  ///
  /// In ru, this message translates to:
  /// **'Популярные направления'**
  String get popularRoutes;

  /// No description provided for @shiftUntil.
  ///
  /// In ru, this message translates to:
  /// **'смена до {time}'**
  String shiftUntil(String time);

  /// No description provided for @workingOnCommission.
  ///
  /// In ru, this message translates to:
  /// **'работа с комиссией'**
  String get workingOnCommission;

  /// No description provided for @needShift.
  ///
  /// In ru, this message translates to:
  /// **'нужна смена'**
  String get needShift;

  /// No description provided for @needBalance.
  ///
  /// In ru, this message translates to:
  /// **'пополните баланс'**
  String get needBalance;

  /// No description provided for @documentsAndGarage.
  ///
  /// In ru, this message translates to:
  /// **'Документы и гараж'**
  String get documentsAndGarage;

  /// No description provided for @startWorking.
  ///
  /// In ru, this message translates to:
  /// **'Как начать работать'**
  String get startWorking;

  /// No description provided for @driverOnboardingHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте машину в гараж и загрузите документы — после проверки откроются заказы'**
  String get driverOnboardingHint;

  /// No description provided for @myWork.
  ///
  /// In ru, this message translates to:
  /// **'Работа'**
  String get myWork;

  /// No description provided for @workIntercity.
  ///
  /// In ru, this message translates to:
  /// **'Мои рейсы'**
  String get workIntercity;

  /// No description provided for @workCargo.
  ///
  /// In ru, this message translates to:
  /// **'Заказы рядом'**
  String get workCargo;

  /// No description provided for @workSpecial.
  ///
  /// In ru, this message translates to:
  /// **'Моя техника'**
  String get workSpecial;

  /// No description provided for @balance.
  ///
  /// In ru, this message translates to:
  /// **'Баланс'**
  String get balance;

  /// No description provided for @topUp.
  ///
  /// In ru, this message translates to:
  /// **'Пополнить'**
  String get topUp;

  /// No description provided for @walletSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Баланс для смен и комиссий. Заказчикам платить не нужно'**
  String get walletSubtitle;

  /// No description provided for @workAccess.
  ///
  /// In ru, this message translates to:
  /// **'Допуск к работе'**
  String get workAccess;

  /// No description provided for @history.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get history;

  /// No description provided for @shiftActiveUntil.
  ///
  /// In ru, this message translates to:
  /// **'Смена активна до {time} — заказы без комиссии'**
  String shiftActiveUntil(String time);

  /// No description provided for @commissionPerDeal.
  ///
  /// In ru, this message translates to:
  /// **'Без смены: комиссия {value} с каждой сделки'**
  String commissionPerDeal(String value);

  /// No description provided for @minBalanceNeeded.
  ///
  /// In ru, this message translates to:
  /// **'Чтобы брать заказы без смены, на балансе нужно от {sum}'**
  String minBalanceNeeded(String sum);

  /// No description provided for @shiftRequiredHint.
  ///
  /// In ru, this message translates to:
  /// **'В этом разделе работа только по сменам'**
  String get shiftRequiredHint;

  /// No description provided for @moduleUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Раздел временно недоступен'**
  String get moduleUnavailable;

  /// No description provided for @onShift.
  ///
  /// In ru, this message translates to:
  /// **'На смене'**
  String get onShift;

  /// No description provided for @canWork.
  ///
  /// In ru, this message translates to:
  /// **'Можно работать'**
  String get canWork;

  /// No description provided for @cannotWork.
  ///
  /// In ru, this message translates to:
  /// **'Нет допуска'**
  String get cannotWork;

  /// No description provided for @buyShift.
  ///
  /// In ru, this message translates to:
  /// **'Смена {price} на {hours} ч'**
  String buyShift(String price, int hours);

  /// No description provided for @buyShiftTitle.
  ///
  /// In ru, this message translates to:
  /// **'Купить смену: {module}'**
  String buyShiftTitle(String module);

  /// No description provided for @buyShiftMessage.
  ///
  /// In ru, this message translates to:
  /// **'С баланса спишется {price}. {hours} часов — заказы без комиссии.'**
  String buyShiftMessage(String price, int hours);

  /// No description provided for @buy.
  ///
  /// In ru, this message translates to:
  /// **'Купить'**
  String get buy;

  /// No description provided for @shiftBought.
  ///
  /// In ru, this message translates to:
  /// **'Смена началась — удачной работы!'**
  String get shiftBought;

  /// No description provided for @noTransactions.
  ///
  /// In ru, this message translates to:
  /// **'Операций пока нет'**
  String get noTransactions;

  /// No description provided for @topupDone.
  ///
  /// In ru, this message translates to:
  /// **'Баланс пополнен на {sum}'**
  String topupDone(String sum);

  /// No description provided for @topupNotCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Оплата не завершена — если деньги списались, они придут автоматически'**
  String get topupNotCompleted;

  /// No description provided for @waitingPayment.
  ///
  /// In ru, this message translates to:
  /// **'Ждём подтверждения оплаты…'**
  String get waitingPayment;

  /// No description provided for @topupTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пополнение баланса'**
  String get topupTitle;

  /// No description provided for @amount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get amount;

  /// No description provided for @amountRange.
  ///
  /// In ru, this message translates to:
  /// **'От {min} до {max}'**
  String amountRange(String min, String max);

  /// No description provided for @paymentMethod.
  ///
  /// In ru, this message translates to:
  /// **'Способ оплаты'**
  String get paymentMethod;

  /// No description provided for @noPaymentProviders.
  ///
  /// In ru, this message translates to:
  /// **'Оплата временно недоступна'**
  String get noPaymentProviders;

  /// No description provided for @testPayment.
  ///
  /// In ru, this message translates to:
  /// **'Тестовая оплата'**
  String get testPayment;

  /// No description provided for @freedomPayHint.
  ///
  /// In ru, this message translates to:
  /// **'Карта, Элсом, О!Деньги, MegaPay'**
  String get freedomPayHint;

  /// No description provided for @testPaymentHint.
  ///
  /// In ru, this message translates to:
  /// **'Для разработки: деньги зачисляются сразу'**
  String get testPaymentHint;

  /// No description provided for @payAmount.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить {sum}'**
  String payAmount(String sum);

  /// No description provided for @support.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get support;

  /// No description provided for @supportChat.
  ///
  /// In ru, this message translates to:
  /// **'Написать в поддержку'**
  String get supportChat;

  /// No description provided for @supportHint.
  ///
  /// In ru, this message translates to:
  /// **'WhatsApp, ежедневно 8:00–22:00'**
  String get supportHint;

  /// No description provided for @termsOfService.
  ///
  /// In ru, this message translates to:
  /// **'Правила сервиса'**
  String get termsOfService;

  /// No description provided for @logoutConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта?'**
  String get logoutConfirm;

  /// No description provided for @myOrders.
  ///
  /// In ru, this message translates to:
  /// **'Мои заказы'**
  String get myOrders;

  /// No description provided for @moduleCargoShort.
  ///
  /// In ru, this message translates to:
  /// **'Грузы'**
  String get moduleCargoShort;

  /// No description provided for @moduleSpecialShort.
  ///
  /// In ru, this message translates to:
  /// **'Техника'**
  String get moduleSpecialShort;

  /// No description provided for @perSeat.
  ///
  /// In ru, this message translates to:
  /// **'за место'**
  String get perSeat;

  /// No description provided for @via.
  ///
  /// In ru, this message translates to:
  /// **'Через'**
  String get via;

  /// No description provided for @seatsBooked.
  ///
  /// In ru, this message translates to:
  /// **'Занято {count} из {total}'**
  String seatsBooked(int count, int total);

  /// No description provided for @newRequests.
  ///
  /// In ru, this message translates to:
  /// **'Новых заявок: {count}'**
  String newRequests(int count);

  /// No description provided for @seatsLeft.
  ///
  /// In ru, this message translates to:
  /// **'Мест: {count}'**
  String seatsLeft(int count);

  /// No description provided for @parcelsAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Берёт посылки'**
  String get parcelsAccepted;

  /// No description provided for @noBookings.
  ///
  /// In ru, this message translates to:
  /// **'Поездок пока нет'**
  String get noBookings;

  /// No description provided for @noBookingsHint.
  ///
  /// In ru, this message translates to:
  /// **'Найдите рейс по пути — водитель подтвердит бронь'**
  String get noBookingsHint;

  /// No description provided for @findTrip.
  ///
  /// In ru, this message translates to:
  /// **'Найти поездку'**
  String get findTrip;

  /// No description provided for @parcel.
  ///
  /// In ru, this message translates to:
  /// **'Посылка'**
  String get parcel;

  /// No description provided for @seatsCount.
  ///
  /// In ru, this message translates to:
  /// **'Мест: {count}'**
  String seatsCount(int count);

  /// No description provided for @pickup.
  ///
  /// In ru, this message translates to:
  /// **'Посадка'**
  String get pickup;

  /// No description provided for @cancelBooking.
  ///
  /// In ru, this message translates to:
  /// **'Отменить бронь'**
  String get cancelBooking;

  /// No description provided for @cancelBookingConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отменить бронь?'**
  String get cancelBookingConfirm;

  /// No description provided for @rateDriver.
  ///
  /// In ru, this message translates to:
  /// **'Оценить водителя'**
  String get rateDriver;

  /// No description provided for @noTrips.
  ///
  /// In ru, this message translates to:
  /// **'Рейсов пока нет'**
  String get noTrips;

  /// No description provided for @noTripsHint.
  ///
  /// In ru, this message translates to:
  /// **'Опубликуйте рейс: маршрут, время и цена места — пассажиры найдут вас сами'**
  String get noTripsHint;

  /// No description provided for @newTrip.
  ///
  /// In ru, this message translates to:
  /// **'Новый рейс'**
  String get newTrip;

  /// No description provided for @fromLabel.
  ///
  /// In ru, this message translates to:
  /// **'Откуда'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In ru, this message translates to:
  /// **'Куда'**
  String get toLabel;

  /// No description provided for @swap.
  ///
  /// In ru, this message translates to:
  /// **'Поменять местами'**
  String get swap;

  /// No description provided for @anyDay.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшие'**
  String get anyDay;

  /// No description provided for @today.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get tomorrow;

  /// No description provided for @pickDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get pickDate;

  /// No description provided for @passengers.
  ///
  /// In ru, this message translates to:
  /// **'Пассажиров'**
  String get passengers;

  /// No description provided for @sendParcel.
  ///
  /// In ru, this message translates to:
  /// **'Отправить посылку'**
  String get sendParcel;

  /// No description provided for @sendParcelHint.
  ///
  /// In ru, this message translates to:
  /// **'Водитель передаст получателю'**
  String get sendParcelHint;

  /// No description provided for @noTripsFound.
  ///
  /// In ru, this message translates to:
  /// **'Рейсов не нашли'**
  String get noTripsFound;

  /// No description provided for @noTripsFoundHint.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте другую дату или ближайший крупный город'**
  String get noTripsFoundHint;

  /// No description provided for @tripsFound.
  ///
  /// In ru, this message translates to:
  /// **'Найдено рейсов: {count}'**
  String tripsFound(int count);

  /// No description provided for @trip.
  ///
  /// In ru, this message translates to:
  /// **'Рейс'**
  String get trip;

  /// No description provided for @tripsDone.
  ///
  /// In ru, this message translates to:
  /// **'Поездок: {count}'**
  String tripsDone(int count);

  /// No description provided for @seatsFree.
  ///
  /// In ru, this message translates to:
  /// **'Свободно {count} из {total} мест'**
  String seatsFree(int count, int total);

  /// No description provided for @parcelPrice.
  ///
  /// In ru, this message translates to:
  /// **'Посылка — {price}'**
  String parcelPrice(String price);

  /// No description provided for @contactsAfterConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Телефон водителя откроется после подтверждения брони'**
  String get contactsAfterConfirm;

  /// No description provided for @yourTrip.
  ///
  /// In ru, this message translates to:
  /// **'Это ваш рейс'**
  String get yourTrip;

  /// No description provided for @bookSeats.
  ///
  /// In ru, this message translates to:
  /// **'Забронировать'**
  String get bookSeats;

  /// No description provided for @seat.
  ///
  /// In ru, this message translates to:
  /// **'Место'**
  String get seat;

  /// No description provided for @parcelWhat.
  ///
  /// In ru, this message translates to:
  /// **'Что отправляете'**
  String get parcelWhat;

  /// No description provided for @recipientName.
  ///
  /// In ru, this message translates to:
  /// **'Имя получателя'**
  String get recipientName;

  /// No description provided for @recipientPhone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон получателя'**
  String get recipientPhone;

  /// No description provided for @commentForDriver.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий водителю'**
  String get commentForDriver;

  /// No description provided for @total.
  ///
  /// In ru, this message translates to:
  /// **'Итого'**
  String get total;

  /// No description provided for @payDriverCash.
  ///
  /// In ru, this message translates to:
  /// **'Оплата водителю при посадке'**
  String get payDriverCash;

  /// No description provided for @sendRequest.
  ///
  /// In ru, this message translates to:
  /// **'Отправить заявку'**
  String get sendRequest;

  /// No description provided for @bookingSent.
  ///
  /// In ru, this message translates to:
  /// **'Заявка отправлена — ждём подтверждения водителя'**
  String get bookingSent;

  /// No description provided for @tripPublished.
  ///
  /// In ru, this message translates to:
  /// **'Рейс опубликован — пассажиры уже видят его'**
  String get tripPublished;

  /// No description provided for @noIntercityVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Нет одобренной машины для межгорода'**
  String get noIntercityVehicle;

  /// No description provided for @noIntercityVehicleHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте легковую машину, минивэн или микроавтобус и пройдите проверку'**
  String get noIntercityVehicleHint;

  /// No description provided for @vehicle.
  ///
  /// In ru, this message translates to:
  /// **'Машина'**
  String get vehicle;

  /// No description provided for @departure.
  ///
  /// In ru, this message translates to:
  /// **'Отправление'**
  String get departure;

  /// No description provided for @route.
  ///
  /// In ru, this message translates to:
  /// **'Маршрут'**
  String get route;

  /// No description provided for @routeHint.
  ///
  /// In ru, this message translates to:
  /// **'Цена места — от точки отправления до каждой остановки. Пассажир по пути платит разницу'**
  String get routeHint;

  /// No description provided for @stopN.
  ///
  /// In ru, this message translates to:
  /// **'Остановка {n}'**
  String stopN(int n);

  /// No description provided for @addStop.
  ///
  /// In ru, this message translates to:
  /// **'Добавить остановку'**
  String get addStop;

  /// No description provided for @pricesMustGrow.
  ///
  /// In ru, this message translates to:
  /// **'Укажите цены: к концу маршрута цена не может уменьшаться'**
  String get pricesMustGrow;

  /// No description provided for @seatsAndParcels.
  ///
  /// In ru, this message translates to:
  /// **'Места и посылки'**
  String get seatsAndParcels;

  /// No description provided for @seatsForSale.
  ///
  /// In ru, this message translates to:
  /// **'Мест для пассажиров'**
  String get seatsForSale;

  /// No description provided for @takeParcels.
  ///
  /// In ru, this message translates to:
  /// **'Беру посылки'**
  String get takeParcels;

  /// No description provided for @parcelPriceLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цена посылки'**
  String get parcelPriceLabel;

  /// No description provided for @details.
  ///
  /// In ru, this message translates to:
  /// **'Подробности'**
  String get details;

  /// No description provided for @pickupAddress.
  ///
  /// In ru, this message translates to:
  /// **'Место посадки'**
  String get pickupAddress;

  /// No description provided for @pickupAddressHint.
  ///
  /// In ru, this message translates to:
  /// **'Западный автовокзал, у кассы 3'**
  String get pickupAddressHint;

  /// No description provided for @tripComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get tripComment;

  /// No description provided for @tripCommentHint.
  ///
  /// In ru, this message translates to:
  /// **'Кондиционер, багажник свободен'**
  String get tripCommentHint;

  /// No description provided for @publishTrip.
  ///
  /// In ru, this message translates to:
  /// **'Опубликовать рейс'**
  String get publishTrip;

  /// No description provided for @seatPrice.
  ///
  /// In ru, this message translates to:
  /// **'Цена места'**
  String get seatPrice;

  /// No description provided for @expectedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход {sum}'**
  String expectedIncome(String sum);

  /// No description provided for @passengersList.
  ///
  /// In ru, this message translates to:
  /// **'Пассажиры и посылки'**
  String get passengersList;

  /// No description provided for @noPassengersYet.
  ///
  /// In ru, this message translates to:
  /// **'Пока никого — заявки появятся здесь'**
  String get noPassengersYet;

  /// No description provided for @startTrip.
  ///
  /// In ru, this message translates to:
  /// **'Отправляюсь'**
  String get startTrip;

  /// No description provided for @cancelTrip.
  ///
  /// In ru, this message translates to:
  /// **'Отменить рейс'**
  String get cancelTrip;

  /// No description provided for @cancelTripConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отменить рейс?'**
  String get cancelTripConfirm;

  /// No description provided for @cancelTripMessage.
  ///
  /// In ru, this message translates to:
  /// **'Все пассажиры получат уведомление. Частые отмены снижают рейтинг'**
  String get cancelTripMessage;

  /// No description provided for @completeTrip.
  ///
  /// In ru, this message translates to:
  /// **'Рейс завершён'**
  String get completeTrip;

  /// No description provided for @reject.
  ///
  /// In ru, this message translates to:
  /// **'Отклонить'**
  String get reject;

  /// No description provided for @confirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get confirm;

  /// No description provided for @loadersN.
  ///
  /// In ru, this message translates to:
  /// **'грузчиков: {count}'**
  String loadersN(int count);

  /// No description provided for @now.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас'**
  String get now;

  /// No description provided for @toPickup.
  ///
  /// In ru, this message translates to:
  /// **'{distance} до подачи'**
  String toPickup(String distance);

  /// No description provided for @offersN.
  ///
  /// In ru, this message translates to:
  /// **'Предложений: {count}'**
  String offersN(int count);

  /// No description provided for @noCargoOrders.
  ///
  /// In ru, this message translates to:
  /// **'Заказов пока нет'**
  String get noCargoOrders;

  /// No description provided for @newCargoOrder.
  ///
  /// In ru, this message translates to:
  /// **'Заказать грузовое такси'**
  String get newCargoOrder;

  /// No description provided for @noCargoJobs.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет заказов'**
  String get noCargoJobs;

  /// No description provided for @noCargoJobsHint.
  ///
  /// In ru, this message translates to:
  /// **'Выйдите на линию — заказы рядом появятся сразу'**
  String get noCargoJobsHint;

  /// No description provided for @cargoOrderCreated.
  ///
  /// In ru, this message translates to:
  /// **'Заказ опубликован — водители рядом уже видят его'**
  String get cargoOrderCreated;

  /// No description provided for @pickupFrom.
  ///
  /// In ru, this message translates to:
  /// **'Откуда забрать'**
  String get pickupFrom;

  /// No description provided for @deliverTo.
  ///
  /// In ru, this message translates to:
  /// **'Куда доставить'**
  String get deliverTo;

  /// No description provided for @whatWeCarry.
  ///
  /// In ru, this message translates to:
  /// **'Что везём'**
  String get whatWeCarry;

  /// No description provided for @cargoDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get cargoDescription;

  /// No description provided for @cargoDescriptionHint.
  ///
  /// In ru, this message translates to:
  /// **'Диван и 2 кресла, 3 этаж без лифта'**
  String get cargoDescriptionHint;

  /// No description provided for @weightKg.
  ///
  /// In ru, this message translates to:
  /// **'Вес'**
  String get weightKg;

  /// No description provided for @loaders.
  ///
  /// In ru, this message translates to:
  /// **'Грузчики'**
  String get loaders;

  /// No description provided for @vehicleType.
  ///
  /// In ru, this message translates to:
  /// **'Какая машина'**
  String get vehicleType;

  /// No description provided for @anyVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Любая'**
  String get anyVehicle;

  /// No description provided for @when.
  ///
  /// In ru, this message translates to:
  /// **'Когда'**
  String get when;

  /// No description provided for @planTime.
  ///
  /// In ru, this message translates to:
  /// **'Запланировать'**
  String get planTime;

  /// No description provided for @yourPrice.
  ///
  /// In ru, this message translates to:
  /// **'Ваша цена'**
  String get yourPrice;

  /// No description provided for @suggestedPrice.
  ///
  /// In ru, this message translates to:
  /// **'Обычно за такой заказ просят около {price}'**
  String suggestedPrice(String price);

  /// No description provided for @apply.
  ///
  /// In ru, this message translates to:
  /// **'Подставить'**
  String get apply;

  /// No description provided for @auctionHint.
  ///
  /// In ru, this message translates to:
  /// **'Водители рядом увидят заказ и предложат свою цену или согласятся на вашу — вы выбираете'**
  String get auctionHint;

  /// No description provided for @findDriver.
  ///
  /// In ru, this message translates to:
  /// **'Найти водителя'**
  String get findDriver;

  /// No description provided for @cargoOrder.
  ///
  /// In ru, this message translates to:
  /// **'Заказ'**
  String get cargoOrder;

  /// No description provided for @lookingForDrivers.
  ///
  /// In ru, this message translates to:
  /// **'Ищем водителей рядом…'**
  String get lookingForDrivers;

  /// No description provided for @driversResponded.
  ///
  /// In ru, this message translates to:
  /// **'Откликнулись: {count}'**
  String driversResponded(int count);

  /// No description provided for @searchExpired.
  ///
  /// In ru, this message translates to:
  /// **'Время поиска вышло'**
  String get searchExpired;

  /// No description provided for @searchTimeLeft.
  ///
  /// In ru, this message translates to:
  /// **'Поиск ещё {time}'**
  String searchTimeLeft(String time);

  /// No description provided for @raiseHint.
  ///
  /// In ru, this message translates to:
  /// **'Никто не откликается? Поднимите цену — заказ поднимется в ленте'**
  String get raiseHint;

  /// No description provided for @offers.
  ///
  /// In ru, this message translates to:
  /// **'Предложения водителей'**
  String get offers;

  /// No description provided for @etaMinutes.
  ///
  /// In ru, this message translates to:
  /// **'приедет через {minutes} мин'**
  String etaMinutes(int minutes);

  /// No description provided for @counterOffer.
  ///
  /// In ru, this message translates to:
  /// **'своя цена'**
  String get counterOffer;

  /// No description provided for @atYourPrice.
  ///
  /// In ru, this message translates to:
  /// **'за вашу цену'**
  String get atYourPrice;

  /// No description provided for @chooseDriver.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать за {price}'**
  String chooseDriver(String price);

  /// No description provided for @cancelOrder.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заказ'**
  String get cancelOrder;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заказ?'**
  String get cancelOrderConfirm;

  /// No description provided for @cancelAssignedHint.
  ///
  /// In ru, this message translates to:
  /// **'Водитель уже едет к вам — предупредите его звонком'**
  String get cancelAssignedHint;

  /// No description provided for @expiredHint.
  ///
  /// In ru, this message translates to:
  /// **'За 30 минут никто не откликнулся. Попробуйте поднять цену или выбрать другую машину'**
  String get expiredHint;

  /// No description provided for @fromCustomer.
  ///
  /// In ru, this message translates to:
  /// **'от заказчика'**
  String get fromCustomer;

  /// No description provided for @releaseOrder.
  ///
  /// In ru, this message translates to:
  /// **'Отказаться от заказа'**
  String get releaseOrder;

  /// No description provided for @releaseOrderConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отказаться от заказа?'**
  String get releaseOrderConfirm;

  /// No description provided for @reason.
  ///
  /// In ru, this message translates to:
  /// **'Причина'**
  String get reason;

  /// No description provided for @releaseHint.
  ///
  /// In ru, this message translates to:
  /// **'Заказ вернётся в поиск, комиссия не возвращается'**
  String get releaseHint;

  /// No description provided for @noCargoVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Нет одобренной грузовой машины'**
  String get noCargoVehicle;

  /// No description provided for @noCargoVehicleHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте портер, спринтер, грузовик или самосвал и пройдите проверку'**
  String get noCargoVehicleHint;

  /// No description provided for @online.
  ///
  /// In ru, this message translates to:
  /// **'На линии'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In ru, this message translates to:
  /// **'Не на линии'**
  String get offline;

  /// No description provided for @offlineHint.
  ///
  /// In ru, this message translates to:
  /// **'Включите, чтобы видеть заказы рядом'**
  String get offlineHint;

  /// No description provided for @myLocation.
  ///
  /// In ru, this message translates to:
  /// **'Моё местоположение'**
  String get myLocation;

  /// No description provided for @whereAreYou.
  ///
  /// In ru, this message translates to:
  /// **'Где вы сейчас?'**
  String get whereAreYou;

  /// No description provided for @changeLocation.
  ///
  /// In ru, this message translates to:
  /// **'Изменить точку'**
  String get changeLocation;

  /// No description provided for @currentOrder.
  ///
  /// In ru, this message translates to:
  /// **'Текущий заказ'**
  String get currentOrder;

  /// No description provided for @ordersNearby.
  ///
  /// In ru, this message translates to:
  /// **'Заказы рядом'**
  String get ordersNearby;

  /// No description provided for @goOnlineToSee.
  ///
  /// In ru, this message translates to:
  /// **'Выйдите на линию, чтобы увидеть заказы'**
  String get goOnlineToSee;

  /// No description provided for @noOrdersNearby.
  ///
  /// In ru, this message translates to:
  /// **'Рядом пока нет заказов'**
  String get noOrdersNearby;

  /// No description provided for @noOrdersNearbyHint.
  ///
  /// In ru, this message translates to:
  /// **'Список обновляется сам каждые несколько секунд'**
  String get noOrdersNearbyHint;

  /// No description provided for @yourOfferSent.
  ///
  /// In ru, this message translates to:
  /// **'Ваше предложение: {price}'**
  String yourOfferSent(String price);

  /// No description provided for @withdraw.
  ///
  /// In ru, this message translates to:
  /// **'Отозвать'**
  String get withdraw;

  /// No description provided for @myPrice.
  ///
  /// In ru, this message translates to:
  /// **'Своя цена'**
  String get myPrice;

  /// No description provided for @takeFor.
  ///
  /// In ru, this message translates to:
  /// **'Беру за {price}'**
  String takeFor(String price);

  /// No description provided for @offerSent.
  ///
  /// In ru, this message translates to:
  /// **'Предложение отправлено заказчику'**
  String get offerSent;

  /// No description provided for @offerYourPrice.
  ///
  /// In ru, this message translates to:
  /// **'Предложить свою цену'**
  String get offerYourPrice;

  /// No description provided for @customerOffers.
  ///
  /// In ru, this message translates to:
  /// **'Заказчик предлагает {price}'**
  String customerOffers(String price);

  /// No description provided for @arriveIn.
  ///
  /// In ru, this message translates to:
  /// **'Приеду через'**
  String get arriveIn;

  /// No description provided for @min.
  ///
  /// In ru, this message translates to:
  /// **'мин'**
  String get min;

  /// No description provided for @sendOffer.
  ///
  /// In ru, this message translates to:
  /// **'Отправить предложение'**
  String get sendOffer;

  /// No description provided for @perHour.
  ///
  /// In ru, this message translates to:
  /// **'/ч'**
  String get perHour;

  /// No description provided for @shift.
  ///
  /// In ru, this message translates to:
  /// **'смена'**
  String get shift;

  /// No description provided for @hoursN.
  ///
  /// In ru, this message translates to:
  /// **'{hours} ч'**
  String hoursN(int hours);

  /// No description provided for @rejectRequest.
  ///
  /// In ru, this message translates to:
  /// **'Отклонить заявку?'**
  String get rejectRequest;

  /// No description provided for @accept.
  ///
  /// In ru, this message translates to:
  /// **'Принять'**
  String get accept;

  /// No description provided for @startWork.
  ///
  /// In ru, this message translates to:
  /// **'Начать работы'**
  String get startWork;

  /// No description provided for @finishWork.
  ///
  /// In ru, this message translates to:
  /// **'Работы выполнены'**
  String get finishWork;

  /// No description provided for @cancelRequest.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заявку'**
  String get cancelRequest;

  /// No description provided for @cancelRequestConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заявку?'**
  String get cancelRequestConfirm;

  /// No description provided for @rateOwner.
  ///
  /// In ru, this message translates to:
  /// **'Оценить исполнителя'**
  String get rateOwner;

  /// No description provided for @noEquipmentRequests.
  ///
  /// In ru, this message translates to:
  /// **'Заявок на технику нет'**
  String get noEquipmentRequests;

  /// No description provided for @openMap.
  ///
  /// In ru, this message translates to:
  /// **'Открыть карту техники'**
  String get openMap;

  /// No description provided for @noIncomingRequests.
  ///
  /// In ru, this message translates to:
  /// **'Заявок пока нет'**
  String get noIncomingRequests;

  /// No description provided for @noIncomingRequestsHint.
  ///
  /// In ru, this message translates to:
  /// **'Опубликуйте технику и поставьте статус «Свободен» — заказчики увидят её на карте'**
  String get noIncomingRequestsHint;

  /// No description provided for @noEquipmentFound.
  ///
  /// In ru, this message translates to:
  /// **'Техники по фильтрам не нашли'**
  String get noEquipmentFound;

  /// No description provided for @noEquipmentFoundHint.
  ///
  /// In ru, this message translates to:
  /// **'Увеличьте радиус поиска или ослабьте фильтры'**
  String get noEquipmentFoundHint;

  /// No description provided for @allEquipment.
  ///
  /// In ru, this message translates to:
  /// **'Вся техника'**
  String get allEquipment;

  /// No description provided for @searchHere.
  ///
  /// In ru, this message translates to:
  /// **'Искать здесь'**
  String get searchHere;

  /// No description provided for @showMap.
  ///
  /// In ru, this message translates to:
  /// **'Карта'**
  String get showMap;

  /// No description provided for @showList.
  ///
  /// In ru, this message translates to:
  /// **'Списком ({count})'**
  String showList(int count);

  /// No description provided for @outsideRadius.
  ///
  /// In ru, this message translates to:
  /// **'Обычно выезжает в радиусе {km} км — уточните у владельца'**
  String outsideRadius(int km);

  /// No description provided for @any.
  ///
  /// In ru, this message translates to:
  /// **'Любой'**
  String get any;

  /// No description provided for @filters.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры'**
  String get filters;

  /// No description provided for @reset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get reset;

  /// No description provided for @searchRadius.
  ///
  /// In ru, this message translates to:
  /// **'Радиус поиска'**
  String get searchRadius;

  /// No description provided for @onlyFree.
  ///
  /// In ru, this message translates to:
  /// **'Только свободные'**
  String get onlyFree;

  /// No description provided for @servesMyPoint.
  ///
  /// In ru, this message translates to:
  /// **'Выезжает ко мне'**
  String get servesMyPoint;

  /// No description provided for @servesMyPointHint.
  ///
  /// In ru, this message translates to:
  /// **'Моя точка в радиусе подачи техники'**
  String get servesMyPointHint;

  /// No description provided for @showResults.
  ///
  /// In ru, this message translates to:
  /// **'Показать'**
  String get showResults;

  /// No description provided for @equipment.
  ///
  /// In ru, this message translates to:
  /// **'Техника'**
  String get equipment;

  /// No description provided for @pricePerHour.
  ///
  /// In ru, this message translates to:
  /// **'Час работы'**
  String get pricePerHour;

  /// No description provided for @pricePerShift.
  ///
  /// In ru, this message translates to:
  /// **'Смена (8 ч)'**
  String get pricePerShift;

  /// No description provided for @minOrder.
  ///
  /// In ru, this message translates to:
  /// **'Минимальный заказ'**
  String get minOrder;

  /// No description provided for @withOperator.
  ///
  /// In ru, this message translates to:
  /// **'С машинистом'**
  String get withOperator;

  /// No description provided for @withoutOperator.
  ///
  /// In ru, this message translates to:
  /// **'Без машиниста'**
  String get withoutOperator;

  /// No description provided for @serviceRadius.
  ///
  /// In ru, this message translates to:
  /// **'Выезжает в радиусе {km} км от базы'**
  String serviceRadius(int km);

  /// No description provided for @ordersDone.
  ///
  /// In ru, this message translates to:
  /// **'Выполнено заказов: {count}'**
  String ordersDone(int count);

  /// No description provided for @ownerContactsAfterAccept.
  ///
  /// In ru, this message translates to:
  /// **'Телефон владельца откроется, когда он примет заявку'**
  String get ownerContactsAfterAccept;

  /// No description provided for @yourEquipment.
  ///
  /// In ru, this message translates to:
  /// **'Это ваша техника'**
  String get yourEquipment;

  /// No description provided for @orderEquipment.
  ///
  /// In ru, this message translates to:
  /// **'Заказать технику'**
  String get orderEquipment;

  /// No description provided for @workPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место работ'**
  String get workPlace;

  /// No description provided for @startTime.
  ///
  /// In ru, this message translates to:
  /// **'Начало работ'**
  String get startTime;

  /// No description provided for @hoursOfWork.
  ///
  /// In ru, this message translates to:
  /// **'Часов работы'**
  String get hoursOfWork;

  /// No description provided for @minHoursHint.
  ///
  /// In ru, this message translates to:
  /// **'Минимум {hours} ч'**
  String minHoursHint(int hours);

  /// No description provided for @workDescription.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать'**
  String get workDescription;

  /// No description provided for @workDescriptionHint.
  ///
  /// In ru, this message translates to:
  /// **'Поднять плиты на 4 этаж'**
  String get workDescriptionHint;

  /// No description provided for @estimate.
  ///
  /// In ru, this message translates to:
  /// **'Ориентировочно'**
  String get estimate;

  /// No description provided for @estimateHint.
  ///
  /// In ru, this message translates to:
  /// **'Итог — по факту работ, оплата владельцу'**
  String get estimateHint;

  /// No description provided for @requestSent.
  ///
  /// In ru, this message translates to:
  /// **'Заявка отправлена владельцу техники'**
  String get requestSent;

  /// No description provided for @noSpecialVehicle.
  ///
  /// In ru, this message translates to:
  /// **'Нет одобренной спецтехники'**
  String get noSpecialVehicle;

  /// No description provided for @noSpecialVehicleHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте кран, экскаватор или другую технику в гараж и дождитесь проверки'**
  String get noSpecialVehicleHint;

  /// No description provided for @incomingRequests.
  ///
  /// In ru, this message translates to:
  /// **'Входящие заявки'**
  String get incomingRequests;

  /// No description provided for @onMap.
  ///
  /// In ru, this message translates to:
  /// **'На карте'**
  String get onMap;

  /// No description provided for @hidden.
  ///
  /// In ru, this message translates to:
  /// **'Скрыта'**
  String get hidden;

  /// No description provided for @putOnMap.
  ///
  /// In ru, this message translates to:
  /// **'Разместить на карте'**
  String get putOnMap;

  /// No description provided for @editListing.
  ///
  /// In ru, this message translates to:
  /// **'Цены и база'**
  String get editListing;

  /// No description provided for @listingSettings.
  ///
  /// In ru, this message translates to:
  /// **'Объявление о технике'**
  String get listingSettings;

  /// No description provided for @baseLocation.
  ///
  /// In ru, this message translates to:
  /// **'База техники'**
  String get baseLocation;

  /// No description provided for @serviceRadiusLabel.
  ///
  /// In ru, this message translates to:
  /// **'Радиус выезда'**
  String get serviceRadiusLabel;

  /// No description provided for @prices.
  ///
  /// In ru, this message translates to:
  /// **'Цены'**
  String get prices;

  /// No description provided for @pricesHint.
  ///
  /// In ru, this message translates to:
  /// **'Укажите цену за час, за смену или обе'**
  String get pricesHint;

  /// No description provided for @hoursShort.
  ///
  /// In ru, this message translates to:
  /// **'ч'**
  String get hoursShort;

  /// No description provided for @listingDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get listingDescription;

  /// No description provided for @listingDescriptionHint.
  ///
  /// In ru, this message translates to:
  /// **'Опыт, доп. оборудование, условия'**
  String get listingDescriptionHint;

  /// No description provided for @showOnMap.
  ///
  /// In ru, this message translates to:
  /// **'Показывать на карте'**
  String get showOnMap;

  /// No description provided for @showOnMapHint.
  ///
  /// In ru, this message translates to:
  /// **'Клиенты увидят технику и смогут оставить заявку'**
  String get showOnMapHint;

  /// No description provided for @listingNeeds.
  ///
  /// In ru, this message translates to:
  /// **'Нужны база и хотя бы одна цена'**
  String get listingNeeds;

  /// No description provided for @listingPublished.
  ///
  /// In ru, this message translates to:
  /// **'Техника на карте'**
  String get listingPublished;

  /// No description provided for @listingSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get listingSaved;

  /// No description provided for @demoFleetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Демо: готовый автопарк'**
  String get demoFleetTitle;

  /// No description provided for @demoFleetHint.
  ///
  /// In ru, this message translates to:
  /// **'Одобрим профиль и добавим минивэн, Портер и автокран — сразу пробуйте рейсы, грузы и спецтехнику'**
  String get demoFleetHint;

  /// No description provided for @demoFleetButton.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить гараж'**
  String get demoFleetButton;

  /// No description provided for @authTagline.
  ///
  /// In ru, this message translates to:
  /// **'Поездки, грузы и спецтехника по всему Кыргызстану'**
  String get authTagline;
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
