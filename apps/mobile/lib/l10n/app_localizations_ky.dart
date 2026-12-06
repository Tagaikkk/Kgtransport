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

  @override
  String get newcomer => 'Жаңы';

  @override
  String get noName => 'Аты жок';

  @override
  String get call => 'Чалуу';

  @override
  String get back => 'Артка';

  @override
  String get locationUnavailable =>
      'Жайгашкан жерди аныктоо мүмкүн болбоду — картадан тандаңыз';

  @override
  String get pickPlaceHint =>
      'Картаны жылдырып, белгини керектүү жерге коюңуз жана дарек же багыт жазыңыз';

  @override
  String get address => 'Дарек же багыт';

  @override
  String get addressHint => 'Токтогул көч. 100, дарбаза жанында';

  @override
  String get done => 'Даяр';

  @override
  String get searchLocality => 'Шаар же айыл';

  @override
  String get popular => 'Популярдуу';

  @override
  String get nothingFound => 'Эч нерсе табылган жок';

  @override
  String get workBlockedBilling => 'Баланс же смена керек';

  @override
  String get workBlockedVerification => 'Документтерди текшерүү керек';

  @override
  String get openWallet => 'Капчыкты ачуу';

  @override
  String get reviewThanks => 'Пикириңиз үчүн рахмат!';

  @override
  String rateTitle(String whom) {
    return 'Баалаңыз: $whom';
  }

  @override
  String get reviewComment => 'Комментарий (милдеттүү эмес)';

  @override
  String get send => 'Жөнөтүү';

  @override
  String get tripScheduled => 'Пландалган';

  @override
  String get tripInProgress => 'Жолдо';

  @override
  String get tripCompleted => 'Аяктады';

  @override
  String get tripCancelled => 'Жокко чыгарылды';

  @override
  String get bookingPending => 'Айдоочуну күтүүдө';

  @override
  String get bookingConfirmed => 'Ырасталды';

  @override
  String get bookingRejected => 'Четке кагылды';

  @override
  String get bookingCancelled => 'Жокко чыгарылды';

  @override
  String get bookingCompleted => 'Сапар аяктады';

  @override
  String get bookingNoShow => 'Келген жок';

  @override
  String get cargoSearching => 'Айдоочу изделүүдө';

  @override
  String get cargoAssigned => 'Айдоочу келе жатат';

  @override
  String get cargoArrived => 'Айдоочу келди';

  @override
  String get cargoLoading => 'Жүктөө';

  @override
  String get cargoInTransit => 'Жүк жолдо';

  @override
  String get cargoCompleted => 'Жеткирилди';

  @override
  String get cargoCancelled => 'Жокко чыгарылды';

  @override
  String get cargoExpired => 'Эч ким жооп берген жок';

  @override
  String get actionArrived => 'Мен келдим';

  @override
  String get actionLoading => 'Жүктөөнү баштоо';

  @override
  String get actionInTransit => 'Жүк жолдо';

  @override
  String get actionCompleted => 'Жеткирдим';

  @override
  String get cargoTypeMoving => 'Көчүү';

  @override
  String get cargoTypeConstruction => 'Курулуш материалдары';

  @override
  String get cargoTypeFurniture => 'Эмерек';

  @override
  String get cargoTypeAppliances => 'Тиричилик техникасы';

  @override
  String get cargoTypeFood => 'Азык-түлүк';

  @override
  String get cargoTypeOther => 'Башка';

  @override
  String get equipmentFree => 'Бош';

  @override
  String get equipmentBusy => 'Бош эмес';

  @override
  String get equipmentOffline => 'Иштебейт';

  @override
  String get requestPending => 'Жооп күтүүдө';

  @override
  String get requestAccepted => 'Кабыл алынды';

  @override
  String get requestRejected => 'Четке кагылды';

  @override
  String get requestInProgress => 'Иш жүрүүдө';

  @override
  String get requestCompleted => 'Аткарылды';

  @override
  String get requestCancelled => 'Жокко чыгарылды';

  @override
  String get txTopup => 'Толуктоо';

  @override
  String get txShift => 'Смена';

  @override
  String get txCommission => 'Комиссия';

  @override
  String get txRefund => 'Комиссияны кайтаруу';

  @override
  String get txBonus => 'Бонус';

  @override
  String get txAdjustment => 'Оңдоо';

  @override
  String get nBookingRequested => 'Каттамга жаңы өтүнмө';

  @override
  String get nBookingConfirmed => 'Айдоочу брондоону ырастады';

  @override
  String get nBookingRejected => 'Айдоочу брондоону четке какты';

  @override
  String get nBookingCancelled => 'Жүргүнчү брондоону жокко чыгарды';

  @override
  String get nTripCancelled => 'Айдоочу каттамды жокко чыгарды';

  @override
  String get nTripStarted => 'Каттам жолго чыкты';

  @override
  String get nTripCompleted => 'Каттам аяктады — сапарды баалаңыз';

  @override
  String get nOfferReceived => 'Жүгүңүзгө жаңы сунуш';

  @override
  String get nOfferAccepted => 'Кардар сизди тандады — заказ сиздики!';

  @override
  String get nOrderCancelled =>
      'Кардар заказды жокко чыгарды, комиссия кайтарылды';

  @override
  String get nCargoStatus => 'Заказдын абалы өзгөрдү';

  @override
  String get nRequestReceived => 'Техникага жаңы өтүнмө';

  @override
  String get nRequestAccepted => 'Ээси өтүнмөнү кабыл алды';

  @override
  String get nRequestRejected => 'Ээси өтүнмөнү четке какты';

  @override
  String get nRequestCancelled => 'Кардар өтүнмөнү жокко чыгарды';

  @override
  String get nSpecialStatus => 'Өтүнмөнүн абалы өзгөрдү';

  @override
  String get nGeneric => 'Билдирүү';

  @override
  String get boomShort => 'жебе';

  @override
  String get bucketShort => 'чөмүч';

  @override
  String get tabHome => 'Башкы';

  @override
  String get tabActivity => 'Меники';

  @override
  String get tabWallet => 'Капчык';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get notifications => 'Билдирүүлөр';

  @override
  String get noNotifications => 'Азырынча тынч';

  @override
  String get noNotificationsHint =>
      'Бул жерде брондоолор, сунуштар жана заказдардын абалы чыгат';

  @override
  String get helloAnon => 'Салам!';

  @override
  String hello(String name) {
    return 'Салам, $name!';
  }

  @override
  String get homeClientSubtitle =>
      'Сапар, жүк же техника — бир нече мүнөттө табабыз';

  @override
  String get homeDriverSubtitle =>
      'Жумуш режими: заказдар, каттамдар жана техника';

  @override
  String get whatToDo => 'Бүгүн эмне керек?';

  @override
  String get intercityPitch => 'Шаар жана айылдар ортосунда орун жана посылка';

  @override
  String get cargoPitch => 'Баа айтыңыз — айдоочулар жооп берет';

  @override
  String get specialPitch =>
      'Крандар, экскаваторлор жана манипуляторлор картада';

  @override
  String get becomeDriverHint =>
      'Унааңыз же атайын техникаңыз барбы? «Айдоочу» режимине өтүп, акча табыңыз';

  @override
  String get popularRoutes => 'Популярдуу багыттар';

  @override
  String shiftUntil(String time) {
    return 'смена $time чейин';
  }

  @override
  String get workingOnCommission => 'комиссия менен иштөө';

  @override
  String get needShift => 'смена керек';

  @override
  String get needBalance => 'балансты толуктаңыз';

  @override
  String get documentsAndGarage => 'Документтер жана гараж';

  @override
  String get startWorking => 'Иштеп баштоо';

  @override
  String get driverOnboardingHint =>
      'Гаражга унаа кошуп, документтерди жүктөңүз — текшерүүдөн кийин заказдар ачылат';

  @override
  String get myWork => 'Жумуш';

  @override
  String get workIntercity => 'Менин каттамдарым';

  @override
  String get workCargo => 'Жакынкы заказдар';

  @override
  String get workSpecial => 'Менин техникам';

  @override
  String get balance => 'Баланс';

  @override
  String get topUp => 'Толуктоо';

  @override
  String get walletSubtitle =>
      'Смена жана комиссия үчүн баланс. Кардарлар төлөбөйт';

  @override
  String get workAccess => 'Жумушка уруксат';

  @override
  String get history => 'Тарых';

  @override
  String shiftActiveUntil(String time) {
    return 'Смена $time чейин — заказдар комиссиясыз';
  }

  @override
  String commissionPerDeal(String value) {
    return 'Сменасыз: ар бир келишимден $value комиссия';
  }

  @override
  String minBalanceNeeded(String sum) {
    return 'Сменасыз заказ алуу үчүн баланста $sum кем эмес болушу керек';
  }

  @override
  String get shiftRequiredHint => 'Бул бөлүмдө иш сменалар менен гана';

  @override
  String get moduleUnavailable => 'Бөлүм убактылуу жеткиликсиз';

  @override
  String get onShift => 'Сменада';

  @override
  String get canWork => 'Иштесе болот';

  @override
  String get cannotWork => 'Уруксат жок';

  @override
  String buyShift(String price, int hours) {
    return 'Смена $price, $hours саат';
  }

  @override
  String buyShiftTitle(String module) {
    return 'Смена сатып алуу: $module';
  }

  @override
  String buyShiftMessage(String price, int hours) {
    return 'Баланстан $price кармалат. $hours саат — заказдар комиссиясыз.';
  }

  @override
  String get buy => 'Сатып алуу';

  @override
  String get shiftBought => 'Смена башталды — ийгиликтүү иш!';

  @override
  String get noTransactions => 'Азырынча операциялар жок';

  @override
  String topupDone(String sum) {
    return 'Баланс $sum толукталды';
  }

  @override
  String get topupNotCompleted =>
      'Төлөм аяктаган жок — акча кармалган болсо, автоматтык түрдө түшөт';

  @override
  String get waitingPayment => 'Төлөмдүн ырасталышын күтөбүз…';

  @override
  String get topupTitle => 'Балансты толуктоо';

  @override
  String get amount => 'Сумма';

  @override
  String amountRange(String min, String max) {
    return '$min баштап $max чейин';
  }

  @override
  String get paymentMethod => 'Төлөө ыкмасы';

  @override
  String get noPaymentProviders => 'Төлөм убактылуу жеткиликсиз';

  @override
  String get testPayment => 'Сыноо төлөмү';

  @override
  String get freedomPayHint => 'Карта, Элсом, О!Деньги, MegaPay';

  @override
  String get testPaymentHint => 'Иштеп чыгуу үчүн: акча дароо түшөт';

  @override
  String payAmount(String sum) {
    return '$sum төлөө';
  }

  @override
  String get support => 'Колдоо';

  @override
  String get supportChat => 'Колдоо кызматына жазуу';

  @override
  String get supportHint => 'WhatsApp, күн сайын 8:00–22:00';

  @override
  String get termsOfService => 'Кызматтын эрежелери';

  @override
  String get logoutConfirm => 'Аккаунттан чыгасызбы?';

  @override
  String get myOrders => 'Менин заказдарым';

  @override
  String get moduleCargoShort => 'Жүктөр';

  @override
  String get moduleSpecialShort => 'Техника';

  @override
  String get perSeat => 'бир орун';

  @override
  String get via => 'Аркылуу';

  @override
  String seatsBooked(int count, int total) {
    return '$total орундан $count ээленди';
  }

  @override
  String newRequests(int count) {
    return 'Жаңы өтүнмөлөр: $count';
  }

  @override
  String seatsLeft(int count) {
    return 'Орун: $count';
  }

  @override
  String get parcelsAccepted => 'Посылка алат';

  @override
  String get noBookings => 'Азырынча сапарлар жок';

  @override
  String get noBookingsHint =>
      'Жолдош каттам табыңыз — айдоочу брондоону ырастайт';

  @override
  String get findTrip => 'Сапар табуу';

  @override
  String get parcel => 'Посылка';

  @override
  String seatsCount(int count) {
    return 'Орун: $count';
  }

  @override
  String get pickup => 'Отуруу жери';

  @override
  String get cancelBooking => 'Брондоону жокко чыгаруу';

  @override
  String get cancelBookingConfirm => 'Брондоону жокко чыгарасызбы?';

  @override
  String get rateDriver => 'Айдоочуну баалоо';

  @override
  String get noTrips => 'Азырынча каттамдар жок';

  @override
  String get noTripsHint =>
      'Каттам жарыялаңыз: багыт, убакыт жана орундун баасы — жүргүнчүлөр өздөрү табат';

  @override
  String get newTrip => 'Жаңы каттам';

  @override
  String get fromLabel => 'Кайдан';

  @override
  String get toLabel => 'Кайда';

  @override
  String get swap => 'Алмаштыруу';

  @override
  String get anyDay => 'Жакынкы';

  @override
  String get today => 'Бүгүн';

  @override
  String get tomorrow => 'Эртең';

  @override
  String get pickDate => 'Күнү';

  @override
  String get passengers => 'Жүргүнчүлөр';

  @override
  String get sendParcel => 'Посылка жөнөтүү';

  @override
  String get sendParcelHint => 'Айдоочу алуучуга тапшырат';

  @override
  String get noTripsFound => 'Каттам табылган жок';

  @override
  String get noTripsFoundHint =>
      'Башка күндү же жакынкы чоң шаарды тандап көрүңүз';

  @override
  String tripsFound(int count) {
    return 'Табылган каттамдар: $count';
  }

  @override
  String get trip => 'Каттам';

  @override
  String tripsDone(int count) {
    return 'Сапарлар: $count';
  }

  @override
  String seatsFree(int count, int total) {
    return '$total орундан $count бош';
  }

  @override
  String parcelPrice(String price) {
    return 'Посылка — $price';
  }

  @override
  String get contactsAfterConfirm =>
      'Айдоочунун телефону брондоо ырасталгандан кийин ачылат';

  @override
  String get yourTrip => 'Бул сиздин каттамыңыз';

  @override
  String get bookSeats => 'Брондоо';

  @override
  String get seat => 'Орун';

  @override
  String get parcelWhat => 'Эмне жөнөтөсүз';

  @override
  String get recipientName => 'Алуучунун аты';

  @override
  String get recipientPhone => 'Алуучунун телефону';

  @override
  String get commentForDriver => 'Айдоочуга комментарий';

  @override
  String get total => 'Жалпы';

  @override
  String get payDriverCash => 'Төлөм отурганда айдоочуга';

  @override
  String get sendRequest => 'Өтүнмө жөнөтүү';

  @override
  String get bookingSent => 'Өтүнмө жөнөтүлдү — айдоочунун ырастоосун күтөбүз';

  @override
  String get tripPublished => 'Каттам жарыяланды — жүргүнчүлөр көрүп жатышат';

  @override
  String get noIntercityVehicle => 'Шаар аралык үчүн ырасталган унаа жок';

  @override
  String get noIntercityVehicleHint =>
      'Жеңил унаа, минивэн же микроавтобус кошуп, текшерүүдөн өтүңүз';

  @override
  String get vehicle => 'Унаа';

  @override
  String get departure => 'Жөнөө';

  @override
  String get route => 'Багыт';

  @override
  String get routeHint =>
      'Орундун баасы — жөнөгөн жерден ар бир аялдамага чейин. Жолдогу жүргүнчү айырманы төлөйт';

  @override
  String stopN(int n) {
    return '$n-аялдама';
  }

  @override
  String get addStop => 'Аялдама кошуу';

  @override
  String get pricesMustGrow =>
      'Бааларды жазыңыз: багыттын аягына карай баа азайбашы керек';

  @override
  String get seatsAndParcels => 'Орундар жана посылкалар';

  @override
  String get seatsForSale => 'Жүргүнчүлөр үчүн орун';

  @override
  String get takeParcels => 'Посылка алам';

  @override
  String get parcelPriceLabel => 'Посылканын баасы';

  @override
  String get details => 'Кошумча';

  @override
  String get pickupAddress => 'Отуруу жери';

  @override
  String get pickupAddressHint => 'Батыш автобекети, 3-касса жанында';

  @override
  String get tripComment => 'Комментарий';

  @override
  String get tripCommentHint => 'Кондиционер бар, жүк салгыч бош';

  @override
  String get publishTrip => 'Каттамды жарыялоо';

  @override
  String get seatPrice => 'Орундун баасы';

  @override
  String expectedIncome(String sum) {
    return 'Киреше $sum';
  }

  @override
  String get passengersList => 'Жүргүнчүлөр жана посылкалар';

  @override
  String get noPassengersYet =>
      'Азырынча эч ким жок — өтүнмөлөр бул жерде чыгат';

  @override
  String get startTrip => 'Жолго чыгам';

  @override
  String get cancelTrip => 'Каттамды жокко чыгаруу';

  @override
  String get cancelTripConfirm => 'Каттамды жокко чыгарасызбы?';

  @override
  String get cancelTripMessage =>
      'Бардык жүргүнчүлөр билдирүү алат. Көп жокко чыгаруу рейтингди төмөндөтөт';

  @override
  String get completeTrip => 'Каттам аяктады';

  @override
  String get reject => 'Четке кагуу';

  @override
  String get confirm => 'Ырастоо';

  @override
  String loadersN(int count) {
    return 'жүк ташуучу: $count';
  }

  @override
  String get now => 'Азыр';

  @override
  String toPickup(String distance) {
    return 'жүк алуучу жерге $distance';
  }

  @override
  String offersN(int count) {
    return 'Сунуштар: $count';
  }

  @override
  String get noCargoOrders => 'Азырынча заказдар жок';

  @override
  String get newCargoOrder => 'Жүк таксиге заказ берүү';

  @override
  String get noCargoJobs => 'Азырынча заказдар жок';

  @override
  String get noCargoJobsHint =>
      'Линияга чыгыңыз — жакынкы заказдар дароо чыгат';

  @override
  String get cargoOrderCreated =>
      'Заказ жарыяланды — жакынкы айдоочулар көрүп жатышат';

  @override
  String get pickupFrom => 'Кайдан алуу';

  @override
  String get deliverTo => 'Кайда жеткирүү';

  @override
  String get whatWeCarry => 'Эмне ташыйбыз';

  @override
  String get cargoDescription => 'Сүрөттөмө';

  @override
  String get cargoDescriptionHint => 'Диван жана 2 кресло, 3-кабат, лифт жок';

  @override
  String get weightKg => 'Салмагы';

  @override
  String get loaders => 'Жүк ташуучулар';

  @override
  String get vehicleType => 'Кандай унаа';

  @override
  String get anyVehicle => 'Каалаган';

  @override
  String get when => 'Качан';

  @override
  String get planTime => 'Пландаштыруу';

  @override
  String get yourPrice => 'Сиздин баа';

  @override
  String suggestedPrice(String price) {
    return 'Мындай заказга адатта $price чамасында сурашат';
  }

  @override
  String get apply => 'Коюу';

  @override
  String get auctionHint =>
      'Жакынкы айдоочулар заказды көрүп, өз баасын сунуштайт же сиздикине макул болот — сиз тандайсыз';

  @override
  String get findDriver => 'Айдоочу табуу';

  @override
  String get cargoOrder => 'Заказ';

  @override
  String get lookingForDrivers => 'Жакынкы айдоочуларды издеп жатабыз…';

  @override
  String driversResponded(int count) {
    return 'Жооп бергендер: $count';
  }

  @override
  String get searchExpired => 'Издөө убактысы бүттү';

  @override
  String searchTimeLeft(String time) {
    return 'Издөө дагы $time';
  }

  @override
  String get raiseHint =>
      'Эч ким жооп бербейби? Бааны көтөрүңүз — заказ тизмеде өйдө чыгат';

  @override
  String get offers => 'Айдоочулардын сунуштары';

  @override
  String etaMinutes(int minutes) {
    return '$minutes мүнөттө келет';
  }

  @override
  String get counterOffer => 'өз баасы';

  @override
  String get atYourPrice => 'сиздин баага';

  @override
  String chooseDriver(String price) {
    return '$price тандоо';
  }

  @override
  String get cancelOrder => 'Заказды жокко чыгаруу';

  @override
  String get cancelOrderConfirm => 'Заказды жокко чыгарасызбы?';

  @override
  String get cancelAssignedHint =>
      'Айдоочу сизге келе жатат — чалып эскертиңиз';

  @override
  String get expiredHint =>
      '30 мүнөттө эч ким жооп берген жок. Бааны көтөрүп же башка унаа тандап көрүңүз';

  @override
  String get fromCustomer => 'кардардан';

  @override
  String get releaseOrder => 'Заказдан баш тартуу';

  @override
  String get releaseOrderConfirm => 'Заказдан баш тартасызбы?';

  @override
  String get reason => 'Себеби';

  @override
  String get releaseHint => 'Заказ издөөгө кайтат, комиссия кайтарылбайт';

  @override
  String get noCargoVehicle => 'Ырасталган жүк унаасы жок';

  @override
  String get noCargoVehicleHint =>
      'Портер, спринтер, жүк ташуучу же самосвал кошуп, текшерүүдөн өтүңүз';

  @override
  String get online => 'Линияда';

  @override
  String get offline => 'Линияда эмес';

  @override
  String get offlineHint => 'Жакынкы заказдарды көрүү үчүн күйгүзүңүз';

  @override
  String get myLocation => 'Менин жайгашкан жерим';

  @override
  String get whereAreYou => 'Азыр кайдасыз?';

  @override
  String get changeLocation => 'Жерди өзгөртүү';

  @override
  String get currentOrder => 'Учурдагы заказ';

  @override
  String get ordersNearby => 'Жакынкы заказдар';

  @override
  String get goOnlineToSee => 'Заказдарды көрүү үчүн линияга чыгыңыз';

  @override
  String get noOrdersNearby => 'Жакын жерде азырынча заказ жок';

  @override
  String get noOrdersNearbyHint =>
      'Тизме ар бир нече секунд сайын өзү жаңыланат';

  @override
  String yourOfferSent(String price) {
    return 'Сиздин сунуш: $price';
  }

  @override
  String get withdraw => 'Кайра алуу';

  @override
  String get myPrice => 'Өз баам';

  @override
  String takeFor(String price) {
    return '$price алам';
  }

  @override
  String get offerSent => 'Сунуш кардарга жөнөтүлдү';

  @override
  String get offerYourPrice => 'Өз баамды сунуштоо';

  @override
  String customerOffers(String price) {
    return 'Кардар $price сунуштайт';
  }

  @override
  String get arriveIn => 'Келем';

  @override
  String get min => 'мүн';

  @override
  String get sendOffer => 'Сунуш жөнөтүү';

  @override
  String get perHour => '/саат';

  @override
  String get shift => 'смена';

  @override
  String hoursN(int hours) {
    return '$hours саат';
  }

  @override
  String get rejectRequest => 'Өтүнмөнү четке кагасызбы?';

  @override
  String get accept => 'Кабыл алуу';

  @override
  String get startWork => 'Ишти баштоо';

  @override
  String get finishWork => 'Иш бүттү';

  @override
  String get cancelRequest => 'Өтүнмөнү жокко чыгаруу';

  @override
  String get cancelRequestConfirm => 'Өтүнмөнү жокко чыгарасызбы?';

  @override
  String get rateOwner => 'Аткаруучуну баалоо';

  @override
  String get noEquipmentRequests => 'Техникага өтүнмөлөр жок';

  @override
  String get openMap => 'Техника картасын ачуу';

  @override
  String get noIncomingRequests => 'Азырынча өтүнмөлөр жок';

  @override
  String get noIncomingRequestsHint =>
      'Техниканы жарыялап, «Бош» абалын коюңуз — кардарлар картадан көрүшөт';

  @override
  String get noEquipmentFound => 'Чыпкалар боюнча техника табылган жок';

  @override
  String get noEquipmentFoundHint =>
      'Издөө радиусун чоңойтуңуз же чыпкаларды азайтыңыз';

  @override
  String get allEquipment => 'Бардык техника';

  @override
  String get searchHere => 'Ушул жерден издөө';

  @override
  String get showMap => 'Карта';

  @override
  String showList(int count) {
    return 'Тизме ($count)';
  }

  @override
  String outsideRadius(int km) {
    return 'Адатта $km км радиуста чыгат — ээсинен тактаңыз';
  }

  @override
  String get any => 'Каалаган';

  @override
  String get filters => 'Чыпкалар';

  @override
  String get reset => 'Тазалоо';

  @override
  String get searchRadius => 'Издөө радиусу';

  @override
  String get onlyFree => 'Бош гана';

  @override
  String get servesMyPoint => 'Мага чыгат';

  @override
  String get servesMyPointHint => 'Менин жерим техниканын чыгуу радиусунда';

  @override
  String get showResults => 'Көрсөтүү';

  @override
  String get equipment => 'Техника';

  @override
  String get pricePerHour => 'Иштин сааты';

  @override
  String get pricePerShift => 'Смена (8 саат)';

  @override
  String get minOrder => 'Минималдуу заказ';

  @override
  String get withOperator => 'Машинист менен';

  @override
  String get withoutOperator => 'Машинистсиз';

  @override
  String serviceRadius(int km) {
    return 'Базадан $km км радиуста чыгат';
  }

  @override
  String ordersDone(int count) {
    return 'Аткарылган заказдар: $count';
  }

  @override
  String get ownerContactsAfterAccept =>
      'Ээси өтүнмөнү кабыл алганда телефону ачылат';

  @override
  String get yourEquipment => 'Бул сиздин техникаңыз';

  @override
  String get orderEquipment => 'Техника заказ кылуу';

  @override
  String get workPlace => 'Иш жери';

  @override
  String get startTime => 'Иштин башталышы';

  @override
  String get hoursOfWork => 'Иш сааты';

  @override
  String minHoursHint(int hours) {
    return 'Кеминде $hours саат';
  }

  @override
  String get workDescription => 'Эмне кылуу керек';

  @override
  String get workDescriptionHint => 'Плиталарды 4-кабатка көтөрүү';

  @override
  String get estimate => 'Болжолдуу';

  @override
  String get estimateHint => 'Жыйынтык — иштин натыйжасы боюнча, төлөм ээсине';

  @override
  String get requestSent => 'Өтүнмө техниканын ээсине жөнөтүлдү';

  @override
  String get noSpecialVehicle => 'Жактырылган атайын техника жок';

  @override
  String get noSpecialVehicleHint =>
      'Гаражга кран, экскаватор же башка техника кошуп, текшерүүнү күтүңүз';

  @override
  String get incomingRequests => 'Келген өтүнмөлөр';

  @override
  String get onMap => 'Картада';

  @override
  String get hidden => 'Жашырылган';

  @override
  String get putOnMap => 'Картага жайгаштыруу';

  @override
  String get editListing => 'Баалар жана база';

  @override
  String get listingSettings => 'Техника жөнүндө жарыя';

  @override
  String get baseLocation => 'Техниканын базасы';

  @override
  String get serviceRadiusLabel => 'Чыгуу радиусу';

  @override
  String get prices => 'Баалар';

  @override
  String get pricesHint => 'Саатына, сменасына же экөөнө тең баа коюңуз';

  @override
  String get hoursShort => 'с';

  @override
  String get listingDescription => 'Сүрөттөмө';

  @override
  String get listingDescriptionHint => 'Тажрыйба, кошумча жабдуу, шарттар';

  @override
  String get showOnMap => 'Картада көрсөтүү';

  @override
  String get showOnMapHint =>
      'Кардарлар техниканы көрүп, өтүнмө калтыра алышат';

  @override
  String get listingNeeds => 'База жана жок дегенде бир баа керек';

  @override
  String get listingPublished => 'Техника картада';

  @override
  String get listingSaved => 'Сакталды';

  @override
  String get demoFleetTitle => 'Демо: даяр автопарк';

  @override
  String get demoFleetHint =>
      'Профилди жактырып, минивэн, Портер жана автокран кошобуз — каттамдарды, жүктөрдү жана атайын техниканы дароо сынап көрүңүз';

  @override
  String get demoFleetButton => 'Гаражды толтуруу';

  @override
  String get authTagline =>
      'Кыргызстан боюнча каттамдар, жүктөр жана атайын техника';
}
