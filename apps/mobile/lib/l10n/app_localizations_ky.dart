// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kirghiz Kyrgyz (`ky`).
class AppLocalizationsKy extends AppLocalizations {
  AppLocalizationsKy([String locale = 'ky']) : super(locale);

  @override
  String get appTitle => 'KG Transport';

  @override
  String get loginTitle => 'Кирүү';

  @override
  String get loginSubtitle =>
      'Телефон номериңизди жазыңыз — WhatsApp аркылуу код жөнөтөбүз';

  @override
  String get phoneLabel => 'Телефон номери';

  @override
  String get phoneInvalid => 'Номердин 9 санын жазыңыз';

  @override
  String get getCode => 'Код алуу';

  @override
  String get getCodeSms => 'Кодду SMS аркылуу алуу';

  @override
  String get otpTitle => 'Ырастоо коду';

  @override
  String otpSentWhatsapp(String phone) {
    return '$phone номерине WhatsApp аркылуу код жөнөттүк';
  }

  @override
  String otpSentSms(String phone) {
    return '$phone номерине SMS код жөнөттүк';
  }

  @override
  String resendIn(int seconds) {
    return '$seconds сек. кийин кайра жөнөтүү';
  }

  @override
  String get resend => 'Кодду кайра жөнөтүү';

  @override
  String get changeNumber => 'Номерди өзгөртүү';

  @override
  String get roleClient => 'Кардар';

  @override
  String get roleDriver => 'Айдоочу';

  @override
  String get language => 'Тил';

  @override
  String get yourName => 'Атыңыз';

  @override
  String get save => 'Сактоо';

  @override
  String get logout => 'Чыгуу';

  @override
  String get myGarage => 'Менин гаражым';

  @override
  String get verification => 'Документтерди текшерүү';

  @override
  String get moduleIntercity => 'Шаар аралык';

  @override
  String get moduleCargo => 'Жүк ташуу';

  @override
  String get moduleSpecial => 'Атайын техника';

  @override
  String get comingSoon => 'Жакында';

  @override
  String get activeVehicle => 'Активдүү унаа';

  @override
  String get noActiveVehicle => 'Гараждан унаа тандаңыз';

  @override
  String get addVehicle => 'Унаа кошуу';

  @override
  String get emptyGarage => 'Гаражда азырынча унаа жок';

  @override
  String get active => 'Активдүү';

  @override
  String get makeActive => 'Активдүү кылуу';

  @override
  String get delete => 'Өчүрүү';

  @override
  String get category => 'Категория';

  @override
  String get make => 'Маркасы';

  @override
  String get model => 'Модели';

  @override
  String get year => 'Чыгарылган жылы';

  @override
  String get plate => 'Мамлекеттик номери';

  @override
  String get plateHint => '01 KG 123 ABC';

  @override
  String get color => 'Түсү';

  @override
  String get specSeats => 'Жүргүнчү орундары';

  @override
  String get specPayloadKg => 'Жүк көтөрүмдүүлүгү, кг';

  @override
  String get specCargoVolumeM3 => 'Кузовдун көлөмү, м³';

  @override
  String get specLiftCapacityT => 'Крандын жүк көтөрүмдүүлүгү, т';

  @override
  String get specBoomReachM => 'Жебенин узундугу, м';

  @override
  String get specBucketVolumeM3 => 'Чөмүчтүн көлөмү, м³';

  @override
  String get requiredField => 'Милдеттүү талаа';

  @override
  String get invalidNumber => 'Сан жазыңыз';

  @override
  String get photos => 'Унаанын сүрөттөрү';

  @override
  String get addPhoto => 'Сүрөт кошуу';

  @override
  String get statusDraft => 'Долбоор';

  @override
  String get statusPending => 'Текшерүүдө';

  @override
  String get statusApproved => 'Бекитилди';

  @override
  String get statusRejected => 'Четке кагылды';

  @override
  String get driverSection => 'Айдоочу';

  @override
  String get vehiclesSection => 'Унаа';

  @override
  String get docDriverLicenseFront => 'Айдоочулук күбөлүк — алдыңкы бети';

  @override
  String get docDriverLicenseBack => 'Айдоочулук күбөлүк — арткы бети';

  @override
  String get docSelfieWithLicense => 'Күбөлүк менен селфи';

  @override
  String get docVehicleRegFront => 'Техпаспорт — алдыңкы бети';

  @override
  String get docVehicleRegBack => 'Техпаспорт — арткы бети';

  @override
  String get docOperatorLicense => 'Машинисттин күбөлүгү';

  @override
  String get licenseNumber => 'Күбөлүктүн номери';

  @override
  String get licenseExpires => 'Күбөлүктүн мөөнөтү';

  @override
  String get upload => 'Жүктөө';

  @override
  String get reupload => 'Кайра жүктөө';

  @override
  String get submitForReview => 'Текшерүүгө жөнөтүү';

  @override
  String rejectedReason(String reason) {
    return 'Себеби: $reason';
  }

  @override
  String get pendingHint =>
      'Документтер текшерүүдө. Адатта 24 саатка чейин созулат.';

  @override
  String get approvedHint =>
      'Текшерүүдөн өттүңүз — буйрутмаларды кабыл ала аласыз';

  @override
  String get camera => 'Камера';

  @override
  String get gallery => 'Галерея';

  @override
  String get networkError => 'Сервер менен байланыш жок';

  @override
  String get unknownError => 'Бир нерсе туура эмес болду';

  @override
  String get retry => 'Кайталоо';

  @override
  String get demoNotice =>
      'Демо: маалыматтар ушул өтмөктө гана сакталат. Кирүү коду — 111111, документтер 15 сек. кийин «жактырылат».';
}
