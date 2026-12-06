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

  @override
  String get newcomer => 'Новичок';

  @override
  String get noName => 'Без имени';

  @override
  String get call => 'Позвонить';

  @override
  String get back => 'Назад';

  @override
  String get locationUnavailable =>
      'Не удалось определить местоположение — выберите точку на карте';

  @override
  String get pickPlaceHint =>
      'Передвиньте карту, чтобы булавка встала на место, и укажите адрес или ориентир';

  @override
  String get address => 'Адрес или ориентир';

  @override
  String get addressHint => 'ул. Токтогула 100, у ворот';

  @override
  String get done => 'Готово';

  @override
  String get searchLocality => 'Город или село';

  @override
  String get popular => 'Популярные';

  @override
  String get nothingFound => 'Ничего не нашли';

  @override
  String get workBlockedBilling => 'Нужен баланс или смена';

  @override
  String get workBlockedVerification => 'Нужна проверка документов';

  @override
  String get openWallet => 'Открыть кошелёк';

  @override
  String get reviewThanks => 'Спасибо за отзыв!';

  @override
  String rateTitle(String whom) {
    return 'Оцените: $whom';
  }

  @override
  String get reviewComment => 'Комментарий (необязательно)';

  @override
  String get send => 'Отправить';

  @override
  String get tripScheduled => 'По расписанию';

  @override
  String get tripInProgress => 'В пути';

  @override
  String get tripCompleted => 'Завершён';

  @override
  String get tripCancelled => 'Отменён';

  @override
  String get bookingPending => 'Ждёт водителя';

  @override
  String get bookingConfirmed => 'Подтверждено';

  @override
  String get bookingRejected => 'Отклонено';

  @override
  String get bookingCancelled => 'Отменено';

  @override
  String get bookingCompleted => 'Поездка завершена';

  @override
  String get bookingNoShow => 'Не пришёл';

  @override
  String get cargoSearching => 'Ищем водителя';

  @override
  String get cargoAssigned => 'Водитель едет';

  @override
  String get cargoArrived => 'Водитель на месте';

  @override
  String get cargoLoading => 'Погрузка';

  @override
  String get cargoInTransit => 'Везём груз';

  @override
  String get cargoCompleted => 'Доставлено';

  @override
  String get cargoCancelled => 'Отменён';

  @override
  String get cargoExpired => 'Никто не откликнулся';

  @override
  String get actionArrived => 'Я на месте';

  @override
  String get actionLoading => 'Начать погрузку';

  @override
  String get actionInTransit => 'Груз в пути';

  @override
  String get actionCompleted => 'Доставил';

  @override
  String get cargoTypeMoving => 'Переезд';

  @override
  String get cargoTypeConstruction => 'Стройматериалы';

  @override
  String get cargoTypeFurniture => 'Мебель';

  @override
  String get cargoTypeAppliances => 'Техника';

  @override
  String get cargoTypeFood => 'Продукты';

  @override
  String get cargoTypeOther => 'Другое';

  @override
  String get equipmentFree => 'Свободен';

  @override
  String get equipmentBusy => 'Занят';

  @override
  String get equipmentOffline => 'Не работает';

  @override
  String get requestPending => 'Ждёт ответа';

  @override
  String get requestAccepted => 'Принята';

  @override
  String get requestRejected => 'Отклонена';

  @override
  String get requestInProgress => 'Идут работы';

  @override
  String get requestCompleted => 'Выполнена';

  @override
  String get requestCancelled => 'Отменена';

  @override
  String get txTopup => 'Пополнение';

  @override
  String get txShift => 'Смена';

  @override
  String get txCommission => 'Комиссия';

  @override
  String get txRefund => 'Возврат комиссии';

  @override
  String get txBonus => 'Бонус';

  @override
  String get txAdjustment => 'Корректировка';

  @override
  String get nBookingRequested => 'Новая заявка на рейс';

  @override
  String get nBookingConfirmed => 'Водитель подтвердил бронь';

  @override
  String get nBookingRejected => 'Водитель отклонил бронь';

  @override
  String get nBookingCancelled => 'Пассажир отменил бронь';

  @override
  String get nTripCancelled => 'Рейс отменён водителем';

  @override
  String get nTripStarted => 'Рейс отправился';

  @override
  String get nTripCompleted => 'Рейс завершён — оцените поездку';

  @override
  String get nOfferReceived => 'Новое предложение по вашему грузу';

  @override
  String get nOfferAccepted => 'Заказчик выбрал вас — заказ ваш!';

  @override
  String get nOrderCancelled => 'Заказчик отменил заказ, комиссия возвращена';

  @override
  String get nCargoStatus => 'Статус заказа изменился';

  @override
  String get nRequestReceived => 'Новая заявка на технику';

  @override
  String get nRequestAccepted => 'Владелец принял заявку';

  @override
  String get nRequestRejected => 'Владелец отклонил заявку';

  @override
  String get nRequestCancelled => 'Заказчик отменил заявку';

  @override
  String get nSpecialStatus => 'Статус заявки изменился';

  @override
  String get nGeneric => 'Уведомление';

  @override
  String get boomShort => 'стрела';

  @override
  String get bucketShort => 'ковш';

  @override
  String get tabHome => 'Главная';

  @override
  String get tabActivity => 'Мои';

  @override
  String get tabWallet => 'Кошелёк';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get notifications => 'Уведомления';

  @override
  String get noNotifications => 'Пока тихо';

  @override
  String get noNotificationsHint =>
      'Здесь появятся брони, предложения и статусы заказов';

  @override
  String get helloAnon => 'Салам!';

  @override
  String hello(String name) {
    return 'Салам, $name!';
  }

  @override
  String get homeClientSubtitle =>
      'Поездка, груз или техника — найдём за минуты';

  @override
  String get homeDriverSubtitle => 'Рабочий режим: заказы, рейсы и техника';

  @override
  String get whatToDo => 'Что нужно сегодня?';

  @override
  String get intercityPitch =>
      'Места в машине и посылки между городами и сёлами';

  @override
  String get cargoPitch => 'Назовите цену — водители откликнутся';

  @override
  String get specialPitch => 'Краны, экскаваторы и манипуляторы на карте';

  @override
  String get becomeDriverHint =>
      'Есть машина или спецтехника? Переключитесь на «Водитель» и зарабатывайте';

  @override
  String get popularRoutes => 'Популярные направления';

  @override
  String shiftUntil(String time) {
    return 'смена до $time';
  }

  @override
  String get workingOnCommission => 'работа с комиссией';

  @override
  String get needShift => 'нужна смена';

  @override
  String get needBalance => 'пополните баланс';

  @override
  String get documentsAndGarage => 'Документы и гараж';

  @override
  String get startWorking => 'Как начать работать';

  @override
  String get driverOnboardingHint =>
      'Добавьте машину в гараж и загрузите документы — после проверки откроются заказы';

  @override
  String get myWork => 'Работа';

  @override
  String get workIntercity => 'Мои рейсы';

  @override
  String get workCargo => 'Заказы рядом';

  @override
  String get workSpecial => 'Моя техника';

  @override
  String get balance => 'Баланс';

  @override
  String get topUp => 'Пополнить';

  @override
  String get walletSubtitle =>
      'Баланс для смен и комиссий. Заказчикам платить не нужно';

  @override
  String get workAccess => 'Допуск к работе';

  @override
  String get history => 'История';

  @override
  String shiftActiveUntil(String time) {
    return 'Смена активна до $time — заказы без комиссии';
  }

  @override
  String commissionPerDeal(String value) {
    return 'Без смены: комиссия $value с каждой сделки';
  }

  @override
  String minBalanceNeeded(String sum) {
    return 'Чтобы брать заказы без смены, на балансе нужно от $sum';
  }

  @override
  String get shiftRequiredHint => 'В этом разделе работа только по сменам';

  @override
  String get moduleUnavailable => 'Раздел временно недоступен';

  @override
  String get onShift => 'На смене';

  @override
  String get canWork => 'Можно работать';

  @override
  String get cannotWork => 'Нет допуска';

  @override
  String buyShift(String price, int hours) {
    return 'Смена $price на $hours ч';
  }

  @override
  String buyShiftTitle(String module) {
    return 'Купить смену: $module';
  }

  @override
  String buyShiftMessage(String price, int hours) {
    return 'С баланса спишется $price. $hours часов — заказы без комиссии.';
  }

  @override
  String get buy => 'Купить';

  @override
  String get shiftBought => 'Смена началась — удачной работы!';

  @override
  String get noTransactions => 'Операций пока нет';

  @override
  String topupDone(String sum) {
    return 'Баланс пополнен на $sum';
  }

  @override
  String get topupNotCompleted =>
      'Оплата не завершена — если деньги списались, они придут автоматически';

  @override
  String get waitingPayment => 'Ждём подтверждения оплаты…';

  @override
  String get topupTitle => 'Пополнение баланса';

  @override
  String get amount => 'Сумма';

  @override
  String amountRange(String min, String max) {
    return 'От $min до $max';
  }

  @override
  String get paymentMethod => 'Способ оплаты';

  @override
  String get noPaymentProviders => 'Оплата временно недоступна';

  @override
  String get testPayment => 'Тестовая оплата';

  @override
  String get freedomPayHint => 'Карта, Элсом, О!Деньги, MegaPay';

  @override
  String get testPaymentHint => 'Для разработки: деньги зачисляются сразу';

  @override
  String payAmount(String sum) {
    return 'Оплатить $sum';
  }

  @override
  String get support => 'Поддержка';

  @override
  String get supportChat => 'Написать в поддержку';

  @override
  String get supportHint => 'WhatsApp, ежедневно 8:00–22:00';

  @override
  String get termsOfService => 'Правила сервиса';

  @override
  String get logoutConfirm => 'Выйти из аккаунта?';

  @override
  String get myOrders => 'Мои заказы';

  @override
  String get moduleCargoShort => 'Грузы';

  @override
  String get moduleSpecialShort => 'Техника';

  @override
  String get perSeat => 'за место';

  @override
  String get via => 'Через';

  @override
  String seatsBooked(int count, int total) {
    return 'Занято $count из $total';
  }

  @override
  String newRequests(int count) {
    return 'Новых заявок: $count';
  }

  @override
  String seatsLeft(int count) {
    return 'Мест: $count';
  }

  @override
  String get parcelsAccepted => 'Берёт посылки';

  @override
  String get noBookings => 'Поездок пока нет';

  @override
  String get noBookingsHint =>
      'Найдите рейс по пути — водитель подтвердит бронь';

  @override
  String get findTrip => 'Найти поездку';

  @override
  String get parcel => 'Посылка';

  @override
  String seatsCount(int count) {
    return 'Мест: $count';
  }

  @override
  String get pickup => 'Посадка';

  @override
  String get cancelBooking => 'Отменить бронь';

  @override
  String get cancelBookingConfirm => 'Отменить бронь?';

  @override
  String get rateDriver => 'Оценить водителя';

  @override
  String get noTrips => 'Рейсов пока нет';

  @override
  String get noTripsHint =>
      'Опубликуйте рейс: маршрут, время и цена места — пассажиры найдут вас сами';

  @override
  String get newTrip => 'Новый рейс';

  @override
  String get fromLabel => 'Откуда';

  @override
  String get toLabel => 'Куда';

  @override
  String get swap => 'Поменять местами';

  @override
  String get anyDay => 'Ближайшие';

  @override
  String get today => 'Сегодня';

  @override
  String get tomorrow => 'Завтра';

  @override
  String get pickDate => 'Дата';

  @override
  String get passengers => 'Пассажиров';

  @override
  String get sendParcel => 'Отправить посылку';

  @override
  String get sendParcelHint => 'Водитель передаст получателю';

  @override
  String get noTripsFound => 'Рейсов не нашли';

  @override
  String get noTripsFoundHint =>
      'Попробуйте другую дату или ближайший крупный город';

  @override
  String tripsFound(int count) {
    return 'Найдено рейсов: $count';
  }

  @override
  String get trip => 'Рейс';

  @override
  String tripsDone(int count) {
    return 'Поездок: $count';
  }

  @override
  String seatsFree(int count, int total) {
    return 'Свободно $count из $total мест';
  }

  @override
  String parcelPrice(String price) {
    return 'Посылка — $price';
  }

  @override
  String get contactsAfterConfirm =>
      'Телефон водителя откроется после подтверждения брони';

  @override
  String get yourTrip => 'Это ваш рейс';

  @override
  String get bookSeats => 'Забронировать';

  @override
  String get seat => 'Место';

  @override
  String get parcelWhat => 'Что отправляете';

  @override
  String get recipientName => 'Имя получателя';

  @override
  String get recipientPhone => 'Телефон получателя';

  @override
  String get commentForDriver => 'Комментарий водителю';

  @override
  String get total => 'Итого';

  @override
  String get payDriverCash => 'Оплата водителю при посадке';

  @override
  String get sendRequest => 'Отправить заявку';

  @override
  String get bookingSent => 'Заявка отправлена — ждём подтверждения водителя';

  @override
  String get tripPublished => 'Рейс опубликован — пассажиры уже видят его';

  @override
  String get noIntercityVehicle => 'Нет одобренной машины для межгорода';

  @override
  String get noIntercityVehicleHint =>
      'Добавьте легковую машину, минивэн или микроавтобус и пройдите проверку';

  @override
  String get vehicle => 'Машина';

  @override
  String get departure => 'Отправление';

  @override
  String get route => 'Маршрут';

  @override
  String get routeHint =>
      'Цена места — от точки отправления до каждой остановки. Пассажир по пути платит разницу';

  @override
  String stopN(int n) {
    return 'Остановка $n';
  }

  @override
  String get addStop => 'Добавить остановку';

  @override
  String get pricesMustGrow =>
      'Укажите цены: к концу маршрута цена не может уменьшаться';

  @override
  String get seatsAndParcels => 'Места и посылки';

  @override
  String get seatsForSale => 'Мест для пассажиров';

  @override
  String get takeParcels => 'Беру посылки';

  @override
  String get parcelPriceLabel => 'Цена посылки';

  @override
  String get details => 'Подробности';

  @override
  String get pickupAddress => 'Место посадки';

  @override
  String get pickupAddressHint => 'Западный автовокзал, у кассы 3';

  @override
  String get tripComment => 'Комментарий';

  @override
  String get tripCommentHint => 'Кондиционер, багажник свободен';

  @override
  String get publishTrip => 'Опубликовать рейс';

  @override
  String get seatPrice => 'Цена места';

  @override
  String expectedIncome(String sum) {
    return 'Доход $sum';
  }

  @override
  String get passengersList => 'Пассажиры и посылки';

  @override
  String get noPassengersYet => 'Пока никого — заявки появятся здесь';

  @override
  String get startTrip => 'Отправляюсь';

  @override
  String get cancelTrip => 'Отменить рейс';

  @override
  String get cancelTripConfirm => 'Отменить рейс?';

  @override
  String get cancelTripMessage =>
      'Все пассажиры получат уведомление. Частые отмены снижают рейтинг';

  @override
  String get completeTrip => 'Рейс завершён';

  @override
  String get reject => 'Отклонить';

  @override
  String get confirm => 'Подтвердить';

  @override
  String loadersN(int count) {
    return 'грузчиков: $count';
  }

  @override
  String get now => 'Сейчас';

  @override
  String toPickup(String distance) {
    return '$distance до подачи';
  }

  @override
  String offersN(int count) {
    return 'Предложений: $count';
  }

  @override
  String get noCargoOrders => 'Заказов пока нет';

  @override
  String get newCargoOrder => 'Заказать грузовое такси';

  @override
  String get noCargoJobs => 'Пока нет заказов';

  @override
  String get noCargoJobsHint =>
      'Выйдите на линию — заказы рядом появятся сразу';

  @override
  String get cargoOrderCreated =>
      'Заказ опубликован — водители рядом уже видят его';

  @override
  String get pickupFrom => 'Откуда забрать';

  @override
  String get deliverTo => 'Куда доставить';

  @override
  String get whatWeCarry => 'Что везём';

  @override
  String get cargoDescription => 'Описание';

  @override
  String get cargoDescriptionHint => 'Диван и 2 кресла, 3 этаж без лифта';

  @override
  String get weightKg => 'Вес';

  @override
  String get loaders => 'Грузчики';

  @override
  String get vehicleType => 'Какая машина';

  @override
  String get anyVehicle => 'Любая';

  @override
  String get when => 'Когда';

  @override
  String get planTime => 'Запланировать';

  @override
  String get yourPrice => 'Ваша цена';

  @override
  String suggestedPrice(String price) {
    return 'Обычно за такой заказ просят около $price';
  }

  @override
  String get apply => 'Подставить';

  @override
  String get auctionHint =>
      'Водители рядом увидят заказ и предложат свою цену или согласятся на вашу — вы выбираете';

  @override
  String get findDriver => 'Найти водителя';

  @override
  String get cargoOrder => 'Заказ';

  @override
  String get lookingForDrivers => 'Ищем водителей рядом…';

  @override
  String driversResponded(int count) {
    return 'Откликнулись: $count';
  }

  @override
  String get searchExpired => 'Время поиска вышло';

  @override
  String searchTimeLeft(String time) {
    return 'Поиск ещё $time';
  }

  @override
  String get raiseHint =>
      'Никто не откликается? Поднимите цену — заказ поднимется в ленте';

  @override
  String get offers => 'Предложения водителей';

  @override
  String etaMinutes(int minutes) {
    return 'приедет через $minutes мин';
  }

  @override
  String get counterOffer => 'своя цена';

  @override
  String get atYourPrice => 'за вашу цену';

  @override
  String chooseDriver(String price) {
    return 'Выбрать за $price';
  }

  @override
  String get cancelOrder => 'Отменить заказ';

  @override
  String get cancelOrderConfirm => 'Отменить заказ?';

  @override
  String get cancelAssignedHint =>
      'Водитель уже едет к вам — предупредите его звонком';

  @override
  String get expiredHint =>
      'За 30 минут никто не откликнулся. Попробуйте поднять цену или выбрать другую машину';

  @override
  String get fromCustomer => 'от заказчика';

  @override
  String get releaseOrder => 'Отказаться от заказа';

  @override
  String get releaseOrderConfirm => 'Отказаться от заказа?';

  @override
  String get reason => 'Причина';

  @override
  String get releaseHint => 'Заказ вернётся в поиск, комиссия не возвращается';

  @override
  String get noCargoVehicle => 'Нет одобренной грузовой машины';

  @override
  String get noCargoVehicleHint =>
      'Добавьте портер, спринтер, грузовик или самосвал и пройдите проверку';

  @override
  String get online => 'На линии';

  @override
  String get offline => 'Не на линии';

  @override
  String get offlineHint => 'Включите, чтобы видеть заказы рядом';

  @override
  String get myLocation => 'Моё местоположение';

  @override
  String get whereAreYou => 'Где вы сейчас?';

  @override
  String get changeLocation => 'Изменить точку';

  @override
  String get currentOrder => 'Текущий заказ';

  @override
  String get ordersNearby => 'Заказы рядом';

  @override
  String get goOnlineToSee => 'Выйдите на линию, чтобы увидеть заказы';

  @override
  String get noOrdersNearby => 'Рядом пока нет заказов';

  @override
  String get noOrdersNearbyHint =>
      'Список обновляется сам каждые несколько секунд';

  @override
  String yourOfferSent(String price) {
    return 'Ваше предложение: $price';
  }

  @override
  String get withdraw => 'Отозвать';

  @override
  String get myPrice => 'Своя цена';

  @override
  String takeFor(String price) {
    return 'Беру за $price';
  }

  @override
  String get offerSent => 'Предложение отправлено заказчику';

  @override
  String get offerYourPrice => 'Предложить свою цену';

  @override
  String customerOffers(String price) {
    return 'Заказчик предлагает $price';
  }

  @override
  String get arriveIn => 'Приеду через';

  @override
  String get min => 'мин';

  @override
  String get sendOffer => 'Отправить предложение';

  @override
  String get perHour => '/ч';

  @override
  String get shift => 'смена';

  @override
  String hoursN(int hours) {
    return '$hours ч';
  }

  @override
  String get rejectRequest => 'Отклонить заявку?';

  @override
  String get accept => 'Принять';

  @override
  String get startWork => 'Начать работы';

  @override
  String get finishWork => 'Работы выполнены';

  @override
  String get cancelRequest => 'Отменить заявку';

  @override
  String get cancelRequestConfirm => 'Отменить заявку?';

  @override
  String get rateOwner => 'Оценить исполнителя';

  @override
  String get noEquipmentRequests => 'Заявок на технику нет';

  @override
  String get openMap => 'Открыть карту техники';

  @override
  String get noIncomingRequests => 'Заявок пока нет';

  @override
  String get noIncomingRequestsHint =>
      'Опубликуйте технику и поставьте статус «Свободен» — заказчики увидят её на карте';

  @override
  String get noEquipmentFound => 'Техники по фильтрам не нашли';

  @override
  String get noEquipmentFoundHint =>
      'Увеличьте радиус поиска или ослабьте фильтры';

  @override
  String get allEquipment => 'Вся техника';

  @override
  String get searchHere => 'Искать здесь';

  @override
  String get showMap => 'Карта';

  @override
  String showList(int count) {
    return 'Списком ($count)';
  }

  @override
  String outsideRadius(int km) {
    return 'Обычно выезжает в радиусе $km км — уточните у владельца';
  }

  @override
  String get any => 'Любой';

  @override
  String get filters => 'Фильтры';

  @override
  String get reset => 'Сбросить';

  @override
  String get searchRadius => 'Радиус поиска';

  @override
  String get onlyFree => 'Только свободные';

  @override
  String get servesMyPoint => 'Выезжает ко мне';

  @override
  String get servesMyPointHint => 'Моя точка в радиусе подачи техники';

  @override
  String get showResults => 'Показать';

  @override
  String get equipment => 'Техника';

  @override
  String get pricePerHour => 'Час работы';

  @override
  String get pricePerShift => 'Смена (8 ч)';

  @override
  String get minOrder => 'Минимальный заказ';

  @override
  String get withOperator => 'С машинистом';

  @override
  String get withoutOperator => 'Без машиниста';

  @override
  String serviceRadius(int km) {
    return 'Выезжает в радиусе $km км от базы';
  }

  @override
  String ordersDone(int count) {
    return 'Выполнено заказов: $count';
  }

  @override
  String get ownerContactsAfterAccept =>
      'Телефон владельца откроется, когда он примет заявку';

  @override
  String get yourEquipment => 'Это ваша техника';

  @override
  String get orderEquipment => 'Заказать технику';

  @override
  String get workPlace => 'Место работ';

  @override
  String get startTime => 'Начало работ';

  @override
  String get hoursOfWork => 'Часов работы';

  @override
  String minHoursHint(int hours) {
    return 'Минимум $hours ч';
  }

  @override
  String get workDescription => 'Что нужно сделать';

  @override
  String get workDescriptionHint => 'Поднять плиты на 4 этаж';

  @override
  String get estimate => 'Ориентировочно';

  @override
  String get estimateHint => 'Итог — по факту работ, оплата владельцу';

  @override
  String get requestSent => 'Заявка отправлена владельцу техники';

  @override
  String get noSpecialVehicle => 'Нет одобренной спецтехники';

  @override
  String get noSpecialVehicleHint =>
      'Добавьте кран, экскаватор или другую технику в гараж и дождитесь проверки';

  @override
  String get incomingRequests => 'Входящие заявки';

  @override
  String get onMap => 'На карте';

  @override
  String get hidden => 'Скрыта';

  @override
  String get putOnMap => 'Разместить на карте';

  @override
  String get editListing => 'Цены и база';

  @override
  String get listingSettings => 'Объявление о технике';

  @override
  String get baseLocation => 'База техники';

  @override
  String get serviceRadiusLabel => 'Радиус выезда';

  @override
  String get prices => 'Цены';

  @override
  String get pricesHint => 'Укажите цену за час, за смену или обе';

  @override
  String get hoursShort => 'ч';

  @override
  String get listingDescription => 'Описание';

  @override
  String get listingDescriptionHint => 'Опыт, доп. оборудование, условия';

  @override
  String get showOnMap => 'Показывать на карте';

  @override
  String get showOnMapHint => 'Клиенты увидят технику и смогут оставить заявку';

  @override
  String get listingNeeds => 'Нужны база и хотя бы одна цена';

  @override
  String get listingPublished => 'Техника на карте';

  @override
  String get listingSaved => 'Сохранено';

  @override
  String get demoFleetTitle => 'Демо: готовый автопарк';

  @override
  String get demoFleetHint =>
      'Одобрим профиль и добавим минивэн, Портер и автокран — сразу пробуйте рейсы, грузы и спецтехнику';

  @override
  String get demoFleetButton => 'Заполнить гараж';

  @override
  String get authTagline => 'Поездки, грузы и спецтехника по всему Кыргызстану';
}
