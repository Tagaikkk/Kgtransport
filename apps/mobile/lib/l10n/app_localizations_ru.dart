// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'KG Transport';

  @override
  String get loginTitle => 'Вход';

  @override
  String get loginSubtitle => 'Введите номер телефона — пришлём код в WhatsApp';

  @override
  String get phoneLabel => 'Номер телефона';

  @override
  String get phoneInvalid => 'Введите 9 цифр номера';

  @override
  String get getCode => 'Получить код';

  @override
  String get getCodeSms => 'Получить код по SMS';

  @override
  String get otpTitle => 'Код подтверждения';

  @override
  String otpSentWhatsapp(String phone) {
    return 'Отправили код в WhatsApp на $phone';
  }

  @override
  String otpSentSms(String phone) {
    return 'Отправили SMS с кодом на $phone';
  }

  @override
  String resendIn(int seconds) {
    return 'Отправить снова через $seconds с';
  }

  @override
  String get resend => 'Отправить код снова';

  @override
  String get changeNumber => 'Изменить номер';

  @override
  String get roleClient => 'Заказчик';

  @override
  String get roleDriver => 'Водитель';

  @override
  String get language => 'Язык';

  @override
  String get yourName => 'Ваше имя';

  @override
  String get save => 'Сохранить';

  @override
  String get logout => 'Выйти';

  @override
  String get myGarage => 'Мой гараж';

  @override
  String get verification => 'Проверка документов';

  @override
  String get moduleIntercity => 'Межгород';

  @override
  String get moduleCargo => 'Грузоперевозки';

  @override
  String get moduleSpecial => 'Спецтехника';

  @override
  String get comingSoon => 'Скоро';

  @override
  String get activeVehicle => 'Активный транспорт';

  @override
  String get noActiveVehicle => 'Выберите машину в гараже';

  @override
  String get addVehicle => 'Добавить транспорт';

  @override
  String get emptyGarage => 'В гараже пока нет транспорта';

  @override
  String get active => 'Активная';

  @override
  String get makeActive => 'Сделать активной';

  @override
  String get delete => 'Удалить';

  @override
  String get category => 'Категория';

  @override
  String get make => 'Марка';

  @override
  String get model => 'Модель';

  @override
  String get year => 'Год выпуска';

  @override
  String get plate => 'Госномер';

  @override
  String get plateHint => '01 KG 123 ABC';

  @override
  String get color => 'Цвет';

  @override
  String get specSeats => 'Пассажирских мест';

  @override
  String get specPayloadKg => 'Грузоподъёмность, кг';

  @override
  String get specCargoVolumeM3 => 'Объём кузова, м³';

  @override
  String get specLiftCapacityT => 'Грузоподъёмность крана, т';

  @override
  String get specBoomReachM => 'Вылет стрелы, м';

  @override
  String get specBucketVolumeM3 => 'Объём ковша, м³';

  @override
  String get requiredField => 'Обязательное поле';

  @override
  String get invalidNumber => 'Введите число';

  @override
  String get photos => 'Фото транспорта';

  @override
  String get addPhoto => 'Добавить фото';

  @override
  String get statusDraft => 'Черновик';

  @override
  String get statusPending => 'На проверке';

  @override
  String get statusApproved => 'Одобрено';

  @override
  String get statusRejected => 'Отклонено';

  @override
  String get driverSection => 'Водитель';

  @override
  String get vehiclesSection => 'Транспорт';

  @override
  String get docDriverLicenseFront => 'ВУ — лицевая сторона';

  @override
  String get docDriverLicenseBack => 'ВУ — оборотная сторона';

  @override
  String get docSelfieWithLicense => 'Селфи с ВУ в руке';

  @override
  String get docVehicleRegFront => 'Техпаспорт — лицевая сторона';

  @override
  String get docVehicleRegBack => 'Техпаспорт — оборотная сторона';

  @override
  String get docOperatorLicense => 'Удостоверение машиниста';

  @override
  String get licenseNumber => 'Номер ВУ';

  @override
  String get licenseExpires => 'ВУ действует до';

  @override
  String get upload => 'Загрузить';

  @override
  String get reupload => 'Загрузить заново';

  @override
  String get submitForReview => 'Отправить на проверку';

  @override
  String rejectedReason(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get pendingHint =>
      'Документы на проверке. Обычно это занимает до 24 часов.';

  @override
  String get approvedHint => 'Проверка пройдена — можно принимать заказы';

  @override
  String get camera => 'Камера';

  @override
  String get gallery => 'Галерея';

  @override
  String get networkError => 'Нет соединения с сервером';

  @override
  String get unknownError => 'Что-то пошло не так';

  @override
  String get retry => 'Повторить';

  @override
  String get demoNotice =>
      'Демо: данные живут только в этой вкладке. Код для входа — 111111, документы «одобряются» через 15 сек.';
}
