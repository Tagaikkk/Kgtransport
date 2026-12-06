import 'package:clock/clock.dart';

import '../core/models/market.dart';
import '../core/network/api_exception.dart';
import '../core/ui/widgets.dart';
import '../features/cargo/domain/cargo.dart';
import '../features/garage/domain/vehicle.dart';
import '../features/geo/domain/locality.dart';
import '../features/intercity/domain/intercity.dart';
import '../features/notifications/domain/notification.dart';
import '../features/special/domain/special.dart';
import '../features/wallet/domain/wallet.dart';
import 'demo_backend.dart';

part 'demo_localities.dart';

/// Рынок веб-демо: межгород, грузы, спецтехника, кошелёк и уведомления в памяти вкладки.
///
/// Правила повторяют backend (допуск к работе через смену или комиссию, коды ошибок, статусы),
/// а «других людей» изображают отложенные события: водители откликаются на заказ, владелец техники
/// принимает заявку, пассажир бронирует опубликованный рейс. События срабатывают при следующем
/// обращении к рынку после наступления срока — экраны и так опрашивают сервер.
class DemoMarket implements CargoRepository, WalletRepository, NotificationsRepository, ReviewsRepository {
  DemoMarket(this._backend, this._locale) {
    _seed();
  }

  late final geo = DemoGeo._(this);
  late final intercity = DemoIntercity._(this);
  late final special = DemoSpecial._(this);

  final DemoBackend _backend;
  final String Function() _locale;
  bool get _ky => _locale() == 'ky';

  static const welcomeBonus = 50000;
  static const _tariffs = {
    ServiceModule.intercity: Tariff(module: ServiceModule.intercity, shiftPrice: 20000, shiftHours: 24, commissionPercent: 5, commissionFixed: 0, minBalanceToWork: 10000),
    ServiceModule.cargo: Tariff(module: ServiceModule.cargo, shiftPrice: 30000, shiftHours: 24, commissionPercent: 10, commissionFixed: 0, minBalanceToWork: 20000),
    ServiceModule.special: Tariff(module: ServiceModule.special, shiftPrice: 50000, shiftHours: 24, commissionPercent: 0, commissionFixed: 20000, minBalanceToWork: 20000),
  };

  int _seq = 0;
  String _id(String p) => '$p-${++_seq}';
  DateTime get _now => clock.now();

  // ---------------------------------------------------------------- события
  final _events = <(DateTime, void Function())>[];

  void _after(Duration d, void Function() action) => _events.add((_now.add(d), action));

  void _tick() {
    while (true) {
      final due = _events.where((e) => !e.$1.isAfter(_now)).toList()..sort((a, b) => a.$1.compareTo(b.$1));
      if (due.isEmpty) return;
      for (final e in due) {
        _events.remove(e);
        e.$2();
      }
    }
  }

  Future<void> _io() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _tick();
  }

  ApiException _err(String code, int status, String ru, String ky) => ApiException(code: code, status: status, message: _ky ? ky : ru);

  // ----------------------------------------------------------- участники
  DriverCard _meDriver({bool phone = true}) => DriverCard(
        id: _backend.userId,
        name: _backend.userName ?? (_ky ? 'Сиз' : 'Вы'),
        rating: 4.9,
        ratingCount: 12,
        completedCount: 31,
        phone: phone ? _backend.userPhone : null,
      );

  ClientCard _meClient({bool phone = true}) =>
      ClientCard(id: _backend.userId, name: _backend.userName ?? (_ky ? 'Сиз' : 'Вы'), rating: 4.8, ratingCount: 5, phone: phone ? _backend.userPhone : null);

  static const _names = ['Бакыт', 'Нурлан', 'Айбек', 'Эрмек', 'Султан', 'Тимур', 'Данияр', 'Улан', 'Канат', 'Жыргал', 'Мирлан', 'Азамат'];
  static const _clientNames = ['Айгерим', 'Чынара', 'Элнура', 'Нургуль', 'Бектур', 'Алтынай', 'Руслан', 'Жылдыз'];

  DriverCard _driver(int i, {bool phone = false}) => DriverCard(
        id: 'd$i',
        name: _names[i % _names.length],
        rating: 4.5 + (i * 7 % 5) / 10,
        ratingCount: 20 + i * 13 % 140,
        completedCount: 40 + i * 37 % 600,
        phone: phone ? '+99670${(1000000 + i * 104729 % 8999999).toString().padLeft(7, '0')}' : null,
      );

  ClientCard _client(int i, {bool phone = false}) => ClientCard(
        id: 'c$i',
        name: _clientNames[i % _clientNames.length],
        rating: 4.6 + (i % 4) / 10,
        ratingCount: 3 + i % 20,
        phone: phone ? '+99655${(1000000 + i * 7919 % 8999999).toString().padLeft(7, '0')}' : null,
      );

  VehicleCard _card(Vehicle v) => VehicleCard(
        id: v.id,
        categoryCode: v.categoryCode,
        make: v.make,
        model: v.model,
        color: v.color,
        plateNumber: v.plateNumber,
        photoUrl: v.photos.firstOrNull?.url,
      );

  /// Машина пользователя, допущенная к разделу.
  Vehicle _myVehicle(String id, ServiceModule m) {
    final v = _backend.vehicleOf(id);
    if (v == null) throw _err('VEHICLE_NOT_FOUND', 404, 'Машина не найдена', 'Унаа табылган жок');
    if (v.status != VerificationStatus.approved) {
      throw _err('VEHICLE_NOT_APPROVED', 403, 'Машина ещё не прошла проверку', 'Унаа текшерүүдөн өтө элек');
    }
    final modules = categoriesFor(false).firstWhere((c) => c.code == v.categoryCode).modules;
    if (!modules.contains(m.name)) {
      throw _err('VEHICLE_WRONG_MODULE', 422, 'Эта машина не подходит для раздела', 'Бул унаа бөлүмгө туура келбейт');
    }
    return v;
  }

  void _requireDriver() {
    if (!_backend.driverApproved) {
      throw _err('DRIVER_NOT_VERIFIED', 403, 'Сначала пройдите проверку документов', 'Адегенде документтерди текшертиңиз');
    }
  }

  // ============================================================== КОШЕЛЁК
  int _balance = 0;
  final _ledger = <LedgerLine>[];
  final _shifts = <ServiceModule, Shift>{};
  final _payments = <String, Payment>{};

  void _post(int amount, String type, {ServiceModule? module, String? description}) {
    _balance += amount;
    _ledger.insert(
      0,
      LedgerLine(id: _ledger.length + 1, amount: amount, balanceAfter: _balance, type: type, module: module, description: description, createdAt: _now),
    );
  }

  Shift? _activeShift(ServiceModule m) {
    final s = _shifts[m];
    return s != null && s.endsAt.isAfter(_now) ? s : null;
  }

  ModuleAccess _access(ServiceModule m) {
    final t = _tariffs[m]!;
    if (_activeShift(m) != null) return ModuleAccess(module: m, tariff: t, canWork: true, via: 'shift');
    if (!t.hasCommission) return ModuleAccess(module: m, tariff: t, canWork: false, blockedReason: 'SHIFT_REQUIRED');
    if (_balance < t.minBalanceToWork) return ModuleAccess(module: m, tariff: t, canWork: false, blockedReason: 'BALANCE_TOO_LOW');
    return ModuleAccess(module: m, tariff: t, canWork: true, via: 'commission');
  }

  void _requireWork(ServiceModule m) {
    _requireDriver();
    final a = _access(m);
    if (a.canWork) return;
    final min = (_tariffs[m]!.minBalanceToWork ~/ 100).toString();
    throw a.blockedReason == 'BALANCE_TOO_LOW'
        ? _err('BALANCE_TOO_LOW', 402, 'Для работы на балансе должно быть не меньше $min сом', 'Иштөө үчүн баланста кеминде $min сом болушу керек')
        : _err('SHIFT_REQUIRED', 402, 'Купите смену, чтобы работать в этом разделе', 'Бул бөлүмдө иштөө үчүн смена сатып алыңыз');
  }

  /// Комиссия за сделку: при активной смене не берётся.
  void _commission(ServiceModule m, int dealPrice, String what) {
    if (_activeShift(m) != null) return;
    final t = _tariffs[m]!;
    final amount = (dealPrice * t.commissionPercent / 100).round() + t.commissionFixed;
    if (amount <= 0) return;
    if (_balance < amount) {
      throw _err('INSUFFICIENT_BALANCE', 402, 'Недостаточно средств для комиссии', 'Комиссия үчүн каражат жетишсиз');
    }
    _post(-amount, 'commission', module: m, description: what);
  }

  @override
  Future<Wallet> wallet() async {
    await _io();
    return Wallet(
      balance: _balance,
      shifts: [for (final m in ServiceModule.values) ?_activeShift(m)],
      modules: [for (final m in ServiceModule.values) _access(m)],
    );
  }

  @override
  Future<List<LedgerLine>> history({int? beforeId}) async {
    await _io();
    return _ledger.where((x) => beforeId == null || x.id < beforeId).take(30).toList();
  }

  @override
  Future<List<String>> providers() async => const ['test'];

  @override
  Future<Payment> topup(int amount, String provider) async {
    await _io();
    if (amount < topupMin || amount > topupMax) {
      throw _err('TOPUP_AMOUNT_INVALID', 422, 'Сумма от 50 до 50 000 сом', 'Сумма 50дөн 50 000 сомго чейин');
    }
    final p = Payment(id: _id('pay'), provider: provider, amount: amount, status: PaymentStatus.succeeded);
    _payments[p.id] = p;
    _post(amount, 'topup', description: _ky ? 'Тесттик төлөм' : 'Тестовая оплата');
    return p;
  }

  @override
  Future<Payment> payment(String id) async {
    await _io();
    return _payments[id]!;
  }

  @override
  Future<Shift> buyShift(ServiceModule module, {required String idempotencyKey}) async {
    await _io();
    _requireDriver();
    final active = _activeShift(module);
    if (active != null) return active;
    final t = _tariffs[module]!;
    if (_balance < t.shiftPrice!) {
      throw _err('INSUFFICIENT_BALANCE', 402, 'Недостаточно средств: пополните кошелёк', 'Каражат жетишсиз: капчыкты толуктаңыз');
    }
    _post(-t.shiftPrice!, 'shift_purchase', module: module);
    return _shifts[module] = Shift(module: module, startsAt: _now, endsAt: _now.add(Duration(hours: t.shiftHours)));
  }

  // ========================================================= УВЕДОМЛЕНИЯ
  final _notifications = <AppNotification>[];

  void _notify(String type, Json payload) => _notifications.insert(
        0,
        AppNotification(id: _notifications.length + 1, type: type, payload: payload, read: false, createdAt: _now),
      );

  @override
  Future<NotificationPage> list() async {
    await _io();
    return NotificationPage(unread: _notifications.where((n) => !n.read).length, items: List.of(_notifications));
  }

  @override
  Future<void> markRead({int? upToId}) async {
    for (final (i, n) in _notifications.indexed) {
      if (!n.read && (upToId == null || n.id <= upToId)) {
        _notifications[i] = AppNotification(id: n.id, type: n.type, payload: n.payload, read: true, createdAt: n.createdAt);
      }
    }
  }

  final _reviewed = <String>{};

  @override
  Future<void> leave({required ServiceModule module, required String entityId, required int rating, String? comment}) async {
    await _io();
    if (!_reviewed.add('${module.name}:$entityId')) {
      throw _err('REVIEW_ALREADY_LEFT', 409, 'Вы уже оставили отзыв', 'Сиз пикир калтыргансыз');
    }
  }

  // ============================================================== ГРУЗЫ
  final _orders = <_Order>[];
  final _presence = <String, Presence>{};
  DateTime? _lastSpawn;

  _Order _order(String id) =>
      _orders.where((o) => o.id == id).firstOrNull ?? (throw _err('ORDER_NOT_FOUND', 404, 'Заказ не найден', 'Заказ табылган жок'));

  CargoOrder _orderView(_Order o, {GeoPoint? from}) {
    final me = _backend.userId;
    final role = o.mine ? 'customer' : (o.driverIsMe ? 'driver' : 'other');
    final assigned = o.status != CargoStatus.searching && o.status != CargoStatus.cancelled && o.status != CargoStatus.expired;
    CargoOffer view(_Offer f) => CargoOffer(
          id: f.id,
          orderId: o.id,
          price: f.price,
          etaMinutes: f.eta,
          status: f.status,
          expiresAt: f.expiresAt,
          driver: f.mine
              ? _meDriver()
              : DriverCard(
                  id: f.driver.id,
                  name: f.driver.name,
                  rating: f.driver.rating,
                  ratingCount: f.driver.ratingCount,
                  completedCount: f.driver.completedCount,
                  phone: f.status == OfferStatus.accepted ? _driver(f.driverIndex, phone: true).phone : null,
                ),
          vehicle: f.vehicle,
        );
    final mineOffer = o.offers.where((f) => f.mine).lastOrNull;
    return CargoOrder(
      id: o.id,
      status: o.status,
      categoryCode: o.categoryCode,
      pickup: o.pickup,
      dropoff: o.dropoff,
      distanceM: (o.pickup.point.distanceTo(o.dropoff.point) * 1.3).round(),
      scheduledAt: o.scheduledAt,
      cargoType: o.cargoType,
      description: o.description,
      weightKg: o.weightKg,
      loadersNeeded: o.loaders,
      offeredPrice: o.offeredPrice,
      finalPrice: o.finalPrice,
      expiresAt: o.expiresAt,
      cancelReason: o.cancelReason,
      createdAt: o.createdAt,
      offersCount: o.offers.where((f) => f.status == OfferStatus.active).length,
      distanceToPickupM: from?.distanceTo(o.pickup.point),
      customer: o.mine
          ? _meClient()
          : ClientCard(
              id: o.customer.id,
              name: o.customer.name,
              rating: o.customer.rating,
              ratingCount: o.customer.ratingCount,
              phone: o.driverIsMe && assigned ? o.customer.phone : null,
            ),
      viewerRole: role,
      offers: o.mine ? [for (final f in o.offers.where((f) => f.status == OfferStatus.active || f.status == OfferStatus.accepted)) view(f)] : const [],
      myOffer: mineOffer == null || o.customer.id == me ? null : view(mineOffer),
    );
  }

  static const _cargoVehicles = [
    ('porter', 'Hyundai', 'Porter II', 'белый'),
    ('sprinter', 'Mercedes-Benz', 'Sprinter', 'серебристый'),
    ('porter', 'Kia', 'Bongo III', 'синий'),
    ('truck_10t', 'Isuzu', 'Forward', 'белый'),
    ('sprinter', 'ГАЗ', 'ГАЗель Next', 'белый'),
  ];

  _Offer _botOffer(_Order o, int i, int price, int eta) {
    final (cat, make, model, color) = _cargoVehicles[i % _cargoVehicles.length];
    return _Offer(
      id: _id('of'),
      price: price,
      eta: eta,
      expiresAt: _now.add(const Duration(minutes: 10)),
      driverIndex: i,
      driver: _driver(i),
      vehicle: VehicleCard(id: 'bv$i', categoryCode: cat, make: make, model: model, color: color, plateNumber: '01KG${(400 + i * 37) % 1000}ABC'),
    );
  }

  static int _round50(num tyiyn) => ((tyiyn / 5000).round() * 5000).toInt();

  void _scheduleBotOffers(_Order o, {Duration first = const Duration(seconds: 4)}) {
    final base = o.offeredPrice;
    final plan = [(first, 1.0, 12), (first + const Duration(seconds: 5), 1.15, 7), (first + const Duration(seconds: 11), 1.3, 20)];
    for (final (k, (delay, factor, eta)) in plan.indexed) {
      _after(delay, () {
        if (o.status != CargoStatus.searching || o.offeredPrice != base) return;
        o.offers.add(_botOffer(o, o.offers.length + k + 2, _round50(base * factor), eta));
        _notify('cargo.offer_received', {'order_id': o.id});
      });
    }
  }

  @override
  Future<CargoOrder> create(CargoOrderDraft draft) async {
    await _io();
    if (draft.offeredPrice < 20000) throw _err('PRICE_TOO_LOW', 422, 'Минимальная цена — 200 сом', 'Минималдуу баа — 200 сом');
    final o = _Order(
      id: _id('o'),
      mine: true,
      customer: _meClient(),
      pickup: draft.pickup,
      dropoff: draft.dropoff,
      cargoType: draft.cargoType,
      description: draft.description,
      weightKg: draft.weightKg,
      loaders: draft.loadersNeeded,
      offeredPrice: draft.offeredPrice,
      categoryCode: draft.categoryCode,
      scheduledAt: draft.scheduledAt,
      createdAt: _now,
      expiresAt: _now.add(const Duration(minutes: 30)),
    );
    _orders.add(o);
    _scheduleBotOffers(o);
    return _orderView(o);
  }

  @override
  Future<List<CargoOrder>> myOrders() async {
    await _io();
    return [for (final o in _orders.where((o) => o.mine).toList().reversed) _orderView(o)];
  }

  @override
  Future<CargoOrder> order(String id) async {
    await _io();
    final o = _order(id);
    final at = _presence.values.where((p) => p.status != PresenceStatus.offline).firstOrNull?.location;
    return _orderView(o, from: o.mine ? null : at);
  }

  @override
  Future<CargoOrder> raise(String id, int price) async {
    await _io();
    final o = _order(id);
    if (o.status != CargoStatus.searching) throw _err('ORDER_NOT_SEARCHING', 409, 'Заказ уже не в поиске', 'Заказ издөөдө эмес');
    if (price <= o.offeredPrice) throw _err('PRICE_NOT_HIGHER', 422, 'Новая цена должна быть выше', 'Жаңы баа жогору болушу керек');
    o.offeredPrice = price;
    _scheduleBotOffers(o, first: const Duration(seconds: 3));
    return _orderView(o);
  }

  @override
  Future<CargoOrder> accept(String orderId, String offerId) async {
    await _io();
    final o = _order(orderId);
    if (o.status != CargoStatus.searching) throw _err('ORDER_NOT_SEARCHING', 409, 'Заказ уже не в поиске', 'Заказ издөөдө эмес');
    final f = o.offers.where((x) => x.id == offerId && x.status == OfferStatus.active).firstOrNull;
    if (f == null) throw _err('OFFER_NOT_ACTIVE', 409, 'Предложение уже не действует', 'Сунуш күчүндө эмес');
    _assign(o, f);
    // водитель едет: подача → погрузка → в пути → доставлено
    for (final (i, s) in [CargoStatus.arrived, CargoStatus.loading, CargoStatus.inTransit, CargoStatus.completed].indexed) {
      _after(Duration(seconds: 12 * (i + 1)), () {
        if (o.status.next != s) return;
        o.status = s;
        _notify('cargo.status_changed', {'order_id': o.id, 'status': s.api});
      });
    }
    return _orderView(o);
  }

  void _assign(_Order o, _Offer f) {
    f.status = OfferStatus.accepted;
    for (final x in o.offers.where((x) => x != f && x.status == OfferStatus.active)) {
      x.status = OfferStatus.declined;
    }
    o.status = CargoStatus.assigned;
    o.finalPrice = f.price;
  }

  @override
  Future<void> cancel(String id, {String? reason}) async {
    await _io();
    final o = _order(id);
    if (!o.status.customerCancellable) throw _err('ORDER_NOT_CANCELLABLE', 409, 'Заказ уже нельзя отменить', 'Заказды жокко чыгарууга болбойт');
    o.status = CargoStatus.cancelled;
    o.cancelReason = reason;
    for (final f in o.offers.where((f) => f.status == OfferStatus.active)) {
      f.status = OfferStatus.expired;
    }
  }

  @override
  Future<Presence> setPresence({required String vehicleId, required PresenceStatus status, required GeoPoint at}) async {
    await _io();
    _myVehicle(vehicleId, ServiceModule.cargo);
    if (status != PresenceStatus.offline) _requireWork(ServiceModule.cargo);
    return _presence[vehicleId] = Presence(vehicleId: vehicleId, status: status, location: at);
  }

  static const _addresses = [
    'ул. Киевская, 95',
    'пр. Чуй, 150',
    'мкр. Джал, 23',
    'ул. Ахунбаева, 119',
    'рынок «Дордой»',
    'мкр. Асанбай, 12',
    'ул. Токтогула, 200',
    'Ошский рынок',
    'ж/м Ала-Тоо, 5',
    'ул. Л. Толстого, 36',
    'мкр. Восток-5, 14',
    'ул. Жибек-Жолу, 480',
  ];

  static const _cargoSeed = [
    ('moving', 'Переезд 2-комнатной квартиры', 1200, 2, 350000),
    ('construction', 'Цемент 40 мешков', 2000, 0, 180000),
    ('furniture', 'Диван и шкаф', 150, 1, 120000),
    ('appliances', 'Холодильник и стиральная машина', 160, 1, 90000),
    ('food', 'Овощи, 30 ящиков', 600, 0, 150000),
    ('other', 'Стройматериалы с рынка', 900, 0, 200000),
  ];

  void _spawnOrder(GeoPoint near, int k) {
    final (type, desc, kg, loaders, price) = _cargoSeed[k % _cargoSeed.length];
    final dLat = ((k * 37) % 9 - 4) * 0.006;
    final dLng = ((k * 53) % 9 - 4) * 0.008;
    final pickup = Place(point: GeoPoint(near.lat + dLat, near.lng + dLng), address: _addresses[k % _addresses.length]);
    final dropoff = Place(point: GeoPoint(near.lat - dLat * 2 + 0.02, near.lng + 0.05 - dLng), address: _addresses[(k + 5) % _addresses.length]);
    _orders.add(_Order(
      id: _id('o'),
      mine: false,
      customer: _client(k, phone: true),
      pickup: pickup,
      dropoff: dropoff,
      cargoType: type,
      description: desc,
      weightKg: kg,
      loaders: loaders,
      offeredPrice: price,
      createdAt: _now.subtract(Duration(minutes: k % 7)),
      expiresAt: _now.add(const Duration(minutes: 30)),
    ));
  }

  @override
  Future<List<CargoOrder>> nearby(GeoPoint at, {int radiusKm = 15}) async {
    await _io();
    bool open(_Order o) => !o.mine && o.status == CargoStatus.searching && o.pickup.point.distanceTo(at) <= radiusKm * 1000;
    final count = _orders.where(open).length;
    if (count < 4) {
      for (var k = count; k < 5; k++) {
        _spawnOrder(at, _seq + k);
      }
      _lastSpawn = _now;
    } else if (_lastSpawn == null || _now.difference(_lastSpawn!) > const Duration(seconds: 40)) {
      _spawnOrder(at, _seq);
      _lastSpawn = _now;
    }
    final list = _orders.where(open).toList()..sort((a, b) => a.pickup.point.distanceTo(at).compareTo(b.pickup.point.distanceTo(at)));
    return [for (final o in list) _orderView(o, from: at)];
  }

  @override
  Future<CargoOffer> offer(String orderId, {required String vehicleId, int? price, int? etaMinutes}) async {
    await _io();
    final v = _myVehicle(vehicleId, ServiceModule.cargo);
    _requireWork(ServiceModule.cargo);
    final o = _order(orderId);
    if (o.mine) throw _err('CANNOT_OFFER_OWN_ORDER', 409, 'Это ваш заказ', 'Бул сиздин заказ');
    if (o.status != CargoStatus.searching) throw _err('ORDER_NOT_SEARCHING', 409, 'Заказ уже не в поиске', 'Заказ издөөдө эмес');
    if (o.offers.any((f) => f.mine && f.status == OfferStatus.active)) {
      throw _err('OFFER_ALREADY_SENT', 409, 'Вы уже откликнулись', 'Сиз жооп бергенсиз');
    }
    final f = _Offer(
      id: _id('of'),
      mine: true,
      price: price ?? o.offeredPrice,
      eta: etaMinutes ?? 15,
      expiresAt: _now.add(const Duration(minutes: 5)),
      driverIndex: 0,
      driver: _meDriver(),
      vehicle: _card(v),
    );
    o.offers.add(f);
    final fair = f.price <= o.offeredPrice * 1.25;
    _after(Duration(seconds: fair ? 5 : 7), () {
      if (f.status != OfferStatus.active || o.status != CargoStatus.searching) return;
      if (!fair) {
        f.status = OfferStatus.declined;
        return;
      }
      try {
        _commission(ServiceModule.cargo, f.price, _ky ? 'Заказ үчүн комиссия' : 'Комиссия за заказ');
      } on ApiException {
        f.status = OfferStatus.expired;
        return;
      }
      _assign(o, f);
      o.driverIsMe = true;
      final p = _presence[vehicleId];
      if (p != null) _presence[vehicleId] = Presence(vehicleId: vehicleId, status: PresenceStatus.busy, location: p.location);
      _notify('cargo.offer_accepted', {'order_id': o.id});
    });
    return _orderView(o).myOffer!;
  }

  @override
  Future<void> withdraw(String offerId) async {
    await _io();
    for (final o in _orders) {
      for (final f in o.offers) {
        if (f.id == offerId && f.mine && f.status == OfferStatus.active) {
          f.status = OfferStatus.withdrawn;
          return;
        }
      }
    }
    throw _err('OFFER_NOT_ACTIVE', 409, 'Предложение уже не действует', 'Сунуш күчүндө эмес');
  }

  @override
  Future<List<CargoOrder>> jobs() async {
    await _io();
    return [for (final o in _orders.where((o) => o.driverIsMe).toList().reversed) _orderView(o)];
  }

  @override
  Future<CargoOrder> advance(String id, CargoStatus status) async {
    await _io();
    final o = _order(id);
    if (!o.driverIsMe || o.status.next != status) throw _err('ORDER_WRONG_STATUS', 409, 'Неверный шаг заказа', 'Заказдын кадамы туура эмес');
    o.status = status;
    if (status == CargoStatus.completed) {
      for (final e in _presence.entries.toList()) {
        if (e.value.status == PresenceStatus.busy) {
          _presence[e.key] = Presence(vehicleId: e.key, status: PresenceStatus.free, location: o.dropoff.point);
        }
      }
    }
    return _orderView(o);
  }

  @override
  Future<void> release(String id, {String? reason}) async {
    await _io();
    final o = _order(id);
    if (!o.driverIsMe || !o.status.driverReleasable) throw _err('ORDER_NOT_RELEASABLE', 409, 'От заказа уже нельзя отказаться', 'Заказдан баш тартууга болбойт');
    o.driverIsMe = false;
    o.status = CargoStatus.searching;
    o.finalPrice = null;
    for (final f in o.offers.where((f) => f.mine && f.status == OfferStatus.accepted)) {
      f.status = OfferStatus.withdrawn;
    }
  }

  // ============================================================ НАПОЛНЕНИЕ
  void _seed() {
    _post(welcomeBonus, 'bonus', description: _ky ? 'Демо бонус' : 'Демо-бонус');
    _seedHistory();
  }

  void _seedHistory() {
    // прошлый заказ — чтобы в «Моих заказах» было что оценить
    final o = _Order(
      id: _id('o'),
      mine: true,
      customer: _meClient(),
      pickup: const Place(point: GeoPoint(42.8765, 74.6034), address: 'ул. Киевская, 95'),
      dropoff: const Place(point: GeoPoint(42.8389, 74.6297), address: 'мкр. Джал, 23'),
      cargoType: 'furniture',
      description: 'Диван и два кресла',
      weightKg: 120,
      loaders: 1,
      offeredPrice: 90000,
      createdAt: _now.subtract(const Duration(days: 2)),
      expiresAt: _now.subtract(const Duration(days: 2)),
    );
    final f = _botOffer(o, 4, 100000, 10);
    o.offers.add(f);
    _assign(o, f);
    o.status = CargoStatus.completed;
    _orders.add(o);
  }
}

/// Общие правила и участники рынка для разделов демо.
mixin _Shared {
  DemoMarket get m;

  DemoBackend get _backend => m._backend;
  bool get _ky => m._ky;
  DateTime get _now => m._now;
  int get _seq => m._seq;
  String _id(String p) => m._id(p);
  Future<void> _io() => m._io();
  ApiException _err(String code, int status, String ru, String ky) => m._err(code, status, ru, ky);
  void _after(Duration d, void Function() action) => m._after(d, action);
  void _notify(String type, Json payload) => m._notify(type, payload);
  DriverCard _meDriver({bool phone = true}) => m._meDriver(phone: phone);
  ClientCard _meClient({bool phone = true}) => m._meClient(phone: phone);
  DriverCard _driver(int i, {bool phone = false}) => m._driver(i, phone: phone);
  ClientCard _client(int i, {bool phone = false}) => m._client(i, phone: phone);
  VehicleCard _card(Vehicle v) => m._card(v);
  Vehicle _myVehicle(String id, ServiceModule module) => m._myVehicle(id, module);
  void _requireDriver() => m._requireDriver();
  void _requireWork(ServiceModule module) => m._requireWork(module);
  void _commission(ServiceModule module, int dealPrice, String what) => m._commission(module, dealPrice, what);
}

/// Населённые пункты и «GPS».
class DemoGeo with _Shared implements LocalityRepository, LocationService {
  DemoGeo._(this.m);

  @override
  final DemoMarket m;

  late final List<Locality> _localities = [
    for (final (i, (kind, ru, ky, _, lat, lng, popular)) in _seedLocalities.indexed)
      Locality(id: i + 1, nameRu: ru, nameKy: ky, kind: kind, location: GeoPoint(lat, lng), isPopular: popular),
  ];

  Locality _loc(String ru) => _localities.firstWhere((l) => l.nameRu == ru);

  static String _norm(String s) =>
      s.toLowerCase().replaceAll('ң', 'н').replaceAll('ө', 'о').replaceAll('ү', 'у').replaceAll('ё', 'е').replaceAll('-', ' ').trim();

  @override
  Future<List<Locality>> search(String query) async {
    await _io();
    final q = _norm(query);
    if (q.isEmpty) return _localities.where((l) => l.isPopular).toList();
    final hits = <(int, Locality)>[];
    for (final (i, l) in _localities.indexed) {
      final names = _norm('${l.nameRu} ${l.nameKy} ${_seedLocalities[i].$4}');
      if (!names.contains(q)) continue;
      final prefix = names.split(' ').any((w) => w.startsWith(q));
      hits.add((prefix ? 0 : 1, l));
    }
    hits.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2.nameRu.compareTo(b.$2.nameRu));
    return [for (final h in hits.take(20)) h.$2];
  }

  /// В демо «GPS» стоит в центре Бишкека.
  @override
  Future<GeoPoint?> current() async => GeoPoint.bishkek;

}

/// Межгород: чужие рейсы на неделю вперёд, попутчики бронируют рейсы пользователя.
class DemoIntercity with _Shared implements IntercityRepository {
  DemoIntercity._(this.m) {
    _seedTrips();
    _seedHistory();
  }

  @override
  final DemoMarket m;

  Locality _loc(String ru) => m.geo._loc(ru);

  final _trips = <_Trip>[];

  _Trip _trip(String id) =>
      _trips.where((t) => t.id == id).firstOrNull ?? (throw _err('TRIP_NOT_FOUND', 404, 'Рейс не найден', 'Каттам табылган жок'));

  _Booking _booking(String id) {
    for (final t in _trips) {
      for (final b in t.bookings) {
        if (b.id == id) return b;
      }
    }
    throw _err('BOOKING_NOT_FOUND', 404, 'Бронь не найдена', 'Брондоо табылган жок');
  }

  Trip _tripView(_Trip t, {int? fromId, int? toId, bool driverView = false}) {
    final from = t.route.firstWhere((p) => p.place.id == fromId, orElse: () => t.route.first);
    final to = t.route.lastWhere((p) => p.place.id == toId, orElse: () => t.route.last);
    final confirmedMine = t.bookings.any((b) => b.passenger.id == _backend.userId && b.status == BookingStatus.confirmed);
    return Trip(
      id: t.id,
      status: t.status,
      departureAt: t.departureAt,
      from: from.place,
      to: to.place,
      price: to.priceFromOrigin - from.priceFromOrigin,
      pricePerSeat: t.route.last.priceFromOrigin,
      seatsTotal: t.seatsTotal,
      seatsAvailable: t.seatsAvailable,
      acceptsParcels: t.acceptsParcels,
      parcelPrice: t.parcelPrice,
      pickupAddress: t.pickupAddress,
      comment: t.comment,
      route: t.route,
      driver: t.mine ? _meDriver() : _driver(t.driverIndex, phone: confirmedMine),
      vehicle: t.vehicle,
      pendingCount: t.bookings.where((b) => b.status == BookingStatus.pending).length,
      confirmedCount: t.bookings.where((b) => b.status == BookingStatus.confirmed).length,
      bookings: driverView ? [for (final b in t.bookings.reversed) _bookingView(b, t, forDriver: true)] : const [],
    );
  }

  Booking _bookingView(_Booking b, _Trip t, {bool forDriver = false}) {
    final open = b.status == BookingStatus.confirmed || b.status == BookingStatus.completed;
    return Booking(
      id: b.id,
      tripId: t.id,
      kind: b.kind,
      status: b.status,
      seats: b.seats,
      priceTotal: b.price,
      from: t.route.firstWhere((p) => p.place.id == b.fromId).place,
      to: t.route.firstWhere((p) => p.place.id == b.toId).place,
      parcelDescription: b.parcelDescription,
      recipientName: b.recipientName,
      recipientPhone: b.recipientPhone,
      comment: b.comment,
      createdAt: b.createdAt,
      passenger: forDriver
          ? ClientCard(id: b.passenger.id, name: b.passenger.name, rating: b.passenger.rating, ratingCount: b.passenger.ratingCount, phone: open ? b.passenger.phone : null)
          : null,
      trip: forDriver ? null : _tripView(t, fromId: b.fromId, toId: b.toId),
    );
  }

  @override
  Future<List<Trip>> search(TripSearch q) async {
    await _io();
    String day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final found = <Trip>[];
    for (final t in _trips) {
      if (t.status != TripStatus.scheduled || t.departureAt.isBefore(_now)) continue;
      final i = t.route.indexWhere((p) => p.place.id == q.from.id);
      final j = t.route.indexWhere((p) => p.place.id == q.to.id);
      if (i < 0 || j <= i) continue;
      if (q.date != null && day(t.departureAt.toLocal()) != q.date) continue;
      if (q.parcels ? !t.acceptsParcels : t.seatsAvailable < q.seats) continue;
      found.add(_tripView(t, fromId: q.from.id, toId: q.to.id));
    }
    return found..sort((a, b) => a.departureAt.compareTo(b.departureAt));
  }

  @override
  Future<Trip> trip(String id) async {
    await _io();
    final t = _trip(id);
    return _tripView(t, driverView: t.mine);
  }

  @override
  Future<Booking> book(String tripId, BookingDraft draft) async {
    await _io();
    final t = _trip(tripId);
    if (t.mine) throw _err('CANNOT_BOOK_OWN_TRIP', 409, 'Нельзя бронировать свой рейс', 'Өз каттамыңызды брондоого болбойт');
    if (t.status != TripStatus.scheduled) throw _err('TRIP_NOT_BOOKABLE', 409, 'Рейс уже не принимает брони', 'Каттам брондоо кабыл албайт');
    final from = t.route.firstWhere((p) => p.place.id == draft.fromLocalityId);
    final to = t.route.firstWhere((p) => p.place.id == draft.toLocalityId);
    final int price;
    if (draft.kind == BookingKind.seat) {
      if (draft.seats > t.seatsAvailable) {
        throw _err('NOT_ENOUGH_SEATS', 409, 'Свободных мест: ${t.seatsAvailable}', 'Бош орундар: ${t.seatsAvailable}');
      }
      price = (to.priceFromOrigin - from.priceFromOrigin) * draft.seats;
    } else {
      if (!t.acceptsParcels) throw _err('PARCELS_NOT_ACCEPTED', 409, 'Водитель не берёт посылки', 'Айдоочу посылка албайт');
      price = t.parcelPrice!;
    }
    final b = _Booking(
      id: _id('b'),
      kind: draft.kind,
      seats: draft.kind == BookingKind.seat ? draft.seats : 0,
      price: price,
      fromId: from.place.id,
      toId: to.place.id,
      passenger: _meClient(),
      createdAt: _now,
      parcelDescription: draft.parcelDescription,
      recipientName: draft.recipientName,
      recipientPhone: draft.recipientPhone,
      comment: draft.comment,
    );
    t.bookings.add(b);
    _after(const Duration(seconds: 6), () {
      if (b.status != BookingStatus.pending) return;
      b.status = BookingStatus.confirmed;
      _notify('intercity.booking_confirmed', {'trip_id': t.id, 'booking_id': b.id});
    });
    return _bookingView(b, t);
  }

  @override
  Future<List<Booking>> myBookings() async {
    await _io();
    final all = <(DateTime, Booking)>[
      for (final t in _trips)
        for (final b in t.bookings)
          if (b.passenger.id == _backend.userId) (b.createdAt, _bookingView(b, t)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final x in all) x.$2];
  }

  @override
  Future<void> cancelBooking(String id) async {
    await _io();
    final b = _booking(id);
    if (!b.isActive) throw _err('BOOKING_NOT_CANCELLABLE', 409, 'Бронь уже не активна', 'Брондоо активдүү эмес');
    b.status = BookingStatus.cancelledByPassenger;
  }

  @override
  Future<Trip> publish(TripDraft draft) async {
    await _io();
    final v = _myVehicle(draft.vehicleId, ServiceModule.intercity);
    _requireWork(ServiceModule.intercity);
    if (draft.route.length < 2) throw _err('ROUTE_TOO_SHORT', 422, 'Укажите откуда и куда', 'Кайдан жана кайда экенин көрсөтүңүз');
    final t = _Trip(
      id: _id('t'),
      mine: true,
      driverIndex: 0,
      vehicle: _card(v),
      departureAt: draft.departureAt,
      seatsTotal: draft.seatsTotal,
      route: [
        for (final (i, s) in draft.route.indexed) RoutePoint(seq: i, priceFromOrigin: s.priceFromOrigin, place: s.place),
      ],
      acceptsParcels: draft.acceptsParcels,
      parcelPrice: draft.parcelPrice,
      pickupAddress: draft.pickupAddress,
      comment: draft.comment,
    );
    _trips.add(t);
    // попутчики находят рейс: заявка на место, потом посылка
    _after(const Duration(seconds: 8), () => _incomingBooking(t, BookingKind.seat));
    if (t.acceptsParcels) _after(const Duration(seconds: 20), () => _incomingBooking(t, BookingKind.parcel));
    return _tripView(t, driverView: true);
  }

  void _incomingBooking(_Trip t, BookingKind kind) {
    if (t.status != TripStatus.scheduled) return;
    final seats = kind == BookingKind.seat ? (t.seatsAvailable >= 2 ? 2 : t.seatsAvailable) : 0;
    if (kind == BookingKind.seat && seats == 0) return;
    final to = t.route.length > 2 && kind == BookingKind.seat ? t.route[t.route.length - 2] : t.route.last;
    final n = t.bookings.length + _seq;
    final b = _Booking(
      id: _id('b'),
      kind: kind,
      seats: seats,
      price: kind == BookingKind.seat ? to.priceFromOrigin * seats : (t.parcelPrice ?? 0),
      fromId: t.route.first.place.id,
      toId: (kind == BookingKind.seat ? to : t.route.last).place.id,
      passenger: _client(n, phone: true),
      createdAt: _now,
      parcelDescription: kind == BookingKind.parcel ? (_ky ? 'Документтер салынган конверт' : 'Конверт с документами') : null,
      recipientName: kind == BookingKind.parcel ? DemoMarket._clientNames[(n + 3) % DemoMarket._clientNames.length] : null,
      recipientPhone: kind == BookingKind.parcel ? '+996555123456' : null,
    );
    t.bookings.add(b);
    _notify('intercity.booking_requested', {'trip_id': t.id, 'booking_id': b.id});
  }

  @override
  Future<List<Trip>> myTrips() async {
    await _io();
    return [for (final t in _trips.where((t) => t.mine).toList().reversed) _tripView(t, driverView: true)];
  }

  @override
  Future<Trip> myTrip(String id) async {
    await _io();
    return _tripView(_trip(id), driverView: true);
  }

  _Trip _tripOf(_Booking b) => _trips.firstWhere((t) => t.bookings.contains(b));

  @override
  Future<void> confirmBooking(String id) async {
    await _io();
    final b = _booking(id);
    final t = _tripOf(b);
    if (b.status != BookingStatus.pending) throw _err('BOOKING_NOT_PENDING', 409, 'Заявка уже обработана', 'Өтүнмө иштетилген');
    if (b.kind == BookingKind.seat && b.seats > t.seatsTotal - t.confirmedSeats) {
      throw _err('NOT_ENOUGH_SEATS', 409, 'Не хватает мест', 'Орун жетишсиз');
    }
    _requireWork(ServiceModule.intercity);
    _commission(ServiceModule.intercity, b.price, _ky ? 'Брондоо үчүн комиссия' : 'Комиссия за бронь');
    b.status = BookingStatus.confirmed;
  }

  @override
  Future<void> rejectBooking(String id) async {
    await _io();
    final b = _booking(id);
    if (b.status != BookingStatus.pending) throw _err('BOOKING_NOT_PENDING', 409, 'Заявка уже обработана', 'Өтүнмө иштетилген');
    b.status = BookingStatus.rejected;
  }

  @override
  Future<void> startTrip(String id) async {
    await _io();
    final t = _trip(id);
    if (t.status != TripStatus.scheduled) throw _err('TRIP_WRONG_STATUS', 409, 'Рейс уже начат или закрыт', 'Каттам башталган же жабылган');
    t.status = TripStatus.inProgress;
    for (final b in t.bookings.where((b) => b.status == BookingStatus.pending)) {
      b.status = BookingStatus.rejected;
    }
  }

  @override
  Future<void> completeTrip(String id) async {
    await _io();
    final t = _trip(id);
    if (t.status != TripStatus.inProgress) throw _err('TRIP_WRONG_STATUS', 409, 'Сначала начните рейс', 'Адегенде каттамды баштаңыз');
    t.status = TripStatus.completed;
    for (final b in t.bookings.where((b) => b.status == BookingStatus.confirmed)) {
      b.status = BookingStatus.completed;
    }
  }

  @override
  Future<void> cancelTrip(String id) async {
    await _io();
    final t = _trip(id);
    if (t.status != TripStatus.scheduled) throw _err('TRIP_WRONG_STATUS', 409, 'Рейс уже начат или закрыт', 'Каттам башталган же жабылган');
    t.status = TripStatus.cancelled;
    for (final b in t.bookings.where((b) => b.isActive)) {
      b.status = BookingStatus.cancelledByDriver;
    }
  }

  static const _tripVehicles = [
    ('minivan', 'Toyota', 'Alphard', 'белый', 6),
    ('minivan', 'Honda', 'Odyssey', 'серый', 6),
    ('sedan', 'Toyota', 'Camry', 'чёрный', 4),
    ('microbus', 'Mercedes-Benz', 'Sprinter', 'белый', 14),
    ('minivan', 'Hyundai', 'Starex', 'серебристый', 7),
    ('sedan', 'Lexus', 'ES 350', 'белый', 4),
  ];

  void _seedTrips() {
    final routes = <List<(String, int)>>[
      [('Бишкек', 0), ('Кара-Балта', 300), ('Токтогул', 1200), ('Кара-Куль', 1400), ('Джалал-Абад', 1800), ('Ош', 2000)],
      [('Ош', 0), ('Джалал-Абад', 300), ('Кара-Куль', 700), ('Токтогул', 900), ('Кара-Балта', 1700), ('Бишкек', 2000)],
      [('Бишкек', 0), ('Токмок', 200), ('Балыкчы', 500), ('Чолпон-Ата', 700), ('Каракол', 1000)],
      [('Каракол', 0), ('Чолпон-Ата', 350), ('Балыкчы', 550), ('Токмок', 850), ('Бишкек', 1000)],
      [('Бишкек', 0), ('Токмок', 200), ('Балыкчы', 500), ('Кочкор', 700), ('Нарын', 1000)],
      [('Нарын', 0), ('Кочкор', 300), ('Балыкчы', 500), ('Бишкек', 1000)],
      [('Бишкек', 0), ('Кара-Балта', 300), ('Талас', 900)],
      [('Талас', 0), ('Кара-Балта', 600), ('Бишкек', 900)],
      [('Бишкек', 0), ('Токмок', 200), ('Балыкчы', 500), ('Чолпон-Ата', 700)],
      [('Джалал-Абад', 0), ('Токтогул', 900), ('Бишкек', 1800)],
      [('Ош', 0), ('Узген', 200)],
      [('Бишкек', 0), ('Кант', 100), ('Токмок', 150)],
    ];
    final start = DateTime(_now.year, _now.month, _now.day, _now.hour).add(const Duration(hours: 2));
    var n = 0;
    for (final (r, stops) in routes.indexed) {
      for (final offset in [0, 9, 22, 31, 46, 55, 70]) {
        if ((r + offset) % 3 == 2) continue; // не каждый день по каждому направлению
        final (cat, make, model, color, seats) = _tripVehicles[n % _tripVehicles.length];
        final taken = (n * 5) % (seats > 6 ? 6 : seats);
        final t = _Trip(
          id: _id('t'),
          driverIndex: n + 1,
          vehicle: VehicleCard(id: 'tv$n', categoryCode: cat, make: make, model: model, color: color, plateNumber: '0${1 + n % 9}KG${(100 + n * 71) % 1000}A${String.fromCharCode(65 + n % 26)}C'),
          departureAt: start.add(Duration(hours: offset + r % 4, minutes: (n * 15) % 60)),
          seatsTotal: seats,
          route: [
            for (final (i, (name, som)) in stops.indexed) RoutePoint(seq: i, priceFromOrigin: som * 100 * (seats > 6 ? 8 : 10) ~/ 10, place: _loc(name).name),
          ],
          acceptsParcels: n % 3 != 1,
          parcelPrice: n % 3 != 1 ? (300 + (n % 3) * 100) * 100 : null,
          pickupAddress: n.isEven ? (_ky ? 'Батыш автобекети' : 'Западный автовокзал') : null,
          comment: n % 4 == 0 ? (_ky ? 'Кондиционер бар, жүк салгыч чоң' : 'Есть кондиционер, большой багажник') : null,
        );
        for (var k = 0; k < taken; k++) {
          t.bookings.add(_Booking(
            id: _id('b'),
            kind: BookingKind.seat,
            seats: 1,
            price: t.route.last.priceFromOrigin,
            fromId: t.route.first.place.id,
            toId: t.route.last.place.id,
            passenger: _client(n + k),
            createdAt: _now,
          )..status = BookingStatus.confirmed);
        }
        _trips.add(t);
        n++;
      }
    }
  }

  void _seedHistory() {
    // прошлая поездка — чтобы в «Моих заказах» было что оценить
    final past = _trips.firstWhere((t) => t.route.first.place.ru == 'Ош' && t.route.last.place.ru == 'Бишкек');
    final old = _Trip(
      id: _id('t'),
      driverIndex: 7,
      vehicle: past.vehicle,
      departureAt: _now.subtract(const Duration(days: 3, hours: 4)),
      seatsTotal: past.seatsTotal,
      route: past.route,
    )..status = TripStatus.completed;
    old.bookings.add(_Booking(
      id: _id('b'),
      kind: BookingKind.seat,
      seats: 1,
      price: old.route.last.priceFromOrigin,
      fromId: old.route.first.place.id,
      toId: old.route.last.place.id,
      passenger: _meClient(),
      createdAt: _now.subtract(const Duration(days: 4)),
    )..status = BookingStatus.completed);
    _trips.add(old);

  }
}

/// Спецтехника: техника на карте вокруг Бишкека, владельцы принимают заявки.
class DemoSpecial with _Shared implements SpecialRepository {
  DemoSpecial._(this.m) {
    _seedListings();
  }

  @override
  final DemoMarket m;

  final _listings = <_Listing>[];
  final _requests = <_Request>[];

  _Listing _listing(String vehicleId) =>
      _listings.where((x) => x.vehicleId == vehicleId).firstOrNull ??
      (throw _err('LISTING_NOT_FOUND', 404, 'Объявление не найдено', 'Жарыя табылган жок'));

  _Request _request(String id) =>
      _requests.where((r) => r.id == id).firstOrNull ?? (throw _err('REQUEST_NOT_FOUND', 404, 'Заявка не найдена', 'Өтүнмө табылган жок'));

  Listing _listingView(_Listing x, {GeoPoint? at, bool ownerPhone = false}) => Listing(
        vehicleId: x.vehicleId,
        status: x.status,
        isPublished: x.isPublished,
        base: x.base,
        serviceRadiusKm: x.radiusKm,
        pricePerHour: x.pricePerHour,
        pricePerShift: x.pricePerShift,
        minHours: x.minHours,
        withOperator: x.withOperator,
        description: x.description,
        specs: x.specs,
        distanceM: at?.distanceTo(x.base.point),
        servesPoint: at == null ? null : at.distanceTo(x.base.point) <= x.radiusKm * 1000,
        owner: x.mine ? _meDriver() : _driver(x.ownerIndex, phone: ownerPhone),
        vehicle: x.vehicle,
        photos: x.photos,
      );

  EquipmentRequest _requestView(_Request r, {required bool forOwner}) {
    final x = _listing(r.vehicleId);
    final agreed = r.status == RequestStatus.accepted || r.status == RequestStatus.inProgress || r.status == RequestStatus.completed;
    return EquipmentRequest(
      id: r.id,
      vehicleId: r.vehicleId,
      status: r.status,
      work: r.work,
      startAt: r.startAt,
      hours: r.hours,
      comment: r.comment,
      estimatedPrice: r.estimated,
      rejectReason: r.rejectReason,
      createdAt: r.createdAt,
      customer: forOwner
          ? ClientCard(id: r.customer.id, name: r.customer.name, rating: r.customer.rating, ratingCount: r.customer.ratingCount, phone: agreed ? r.customer.phone : null)
          : null,
      listing: forOwner ? null : _listingView(x, ownerPhone: agreed),
    );
  }

  @override
  Future<List<Listing>> search(ListingFilter f) async {
    await _io();
    final out = <_Listing>[];
    for (final x in _listings) {
      if (!x.isPublished || x.status == EquipmentStatus.offline) continue;
      if (f.center.distanceTo(x.base.point) > f.radiusKm * 1000) continue;
      if (f.category != null && x.vehicle.categoryCode != f.category) continue;
      final s = x.specs;
      if (f.minLiftT != null && (s.liftCapacityT ?? 0) < f.minLiftT!) continue;
      if (f.minBoomM != null && (s.boomReachM ?? 0) < f.minBoomM!) continue;
      if (f.minBucketM3 != null && (s.bucketVolumeM3 ?? 0) < f.minBucketM3!) continue;
      if (f.minPayloadKg != null && (s.payloadKg ?? 0) < f.minPayloadKg!) continue;
      if (f.onlyFree && x.status != EquipmentStatus.free) continue;
      if (f.serves && f.center.distanceTo(x.base.point) > x.radiusKm * 1000) continue;
      out.add(x);
    }
    out.sort((a, b) => f.center.distanceTo(a.base.point).compareTo(f.center.distanceTo(b.base.point)));
    return [for (final x in out) _listingView(x, at: f.center)];
  }

  @override
  Future<Listing> listing(String vehicleId) async {
    await _io();
    return _listingView(_listing(vehicleId));
  }

  @override
  Future<EquipmentRequest> request(String vehicleId, RequestDraft draft) async {
    await _io();
    final x = _listing(vehicleId);
    if (x.mine) throw _err('CANNOT_REQUEST_OWN', 409, 'Это ваша техника', 'Бул сиздин техникаңыз');
    if (x.status == EquipmentStatus.offline || !x.isPublished) {
      throw _err('EQUIPMENT_UNAVAILABLE', 409, 'Техника сейчас не работает', 'Техника азыр иштебейт');
    }
    if (draft.hours < x.minHours) throw _err('MIN_HOURS', 422, 'Минимум ${x.minHours} ч', 'Кеминде ${x.minHours} саат');
    final r = _Request(
      id: _id('r'),
      vehicleId: vehicleId,
      mine: true,
      customer: _meClient(),
      work: draft.work,
      startAt: draft.startAt,
      hours: draft.hours,
      comment: draft.comment,
      estimated: estimatePrice(_listingView(x), draft.hours) ?? 0,
      createdAt: _now,
    );
    _requests.add(r);
    _after(const Duration(seconds: 6), () {
      if (r.status != RequestStatus.pending) return;
      r.status = RequestStatus.accepted;
      _notify('special.request_accepted', {'request_id': r.id});
    });
    return _requestView(r, forOwner: false);
  }

  @override
  Future<List<EquipmentRequest>> sentRequests() async {
    await _io();
    return [for (final r in _requests.where((r) => r.mine).toList().reversed) _requestView(r, forOwner: false)];
  }

  @override
  Future<void> cancelRequest(String id) async {
    await _io();
    final r = _request(id);
    if (r.status != RequestStatus.pending && r.status != RequestStatus.accepted) {
      throw _err('REQUEST_NOT_CANCELLABLE', 409, 'Заявку уже нельзя отменить', 'Өтүнмөнү жокко чыгарууга болбойт');
    }
    r.status = RequestStatus.cancelled;
  }

  @override
  Future<List<Listing>> myListings() async {
    await _io();
    return [for (final x in _listings.where((x) => x.mine)) _listingView(x)];
  }

  static EquipmentSpecs _specsOf(Vehicle v) {
    double? n(String k) => v.specs[k]?.toDouble();
    return EquipmentSpecs(payloadKg: n('payload_kg'), liftCapacityT: n('lift_capacity_t'), boomReachM: n('boom_reach_m'), bucketVolumeM3: n('bucket_volume_m3'));
  }

  @override
  Future<Listing> saveListing(String vehicleId, ListingDraft draft) async {
    await _io();
    final v = _myVehicle(vehicleId, ServiceModule.special);
    _requireDriver();
    if (draft.pricePerHour == null && draft.pricePerShift == null) {
      throw _err('PRICE_REQUIRED', 422, 'Укажите цену за час или за смену', 'Саатына же сменасына баа коюңуз');
    }
    var x = _listings.where((l) => l.vehicleId == vehicleId).firstOrNull;
    final isNew = x == null;
    x ??= _Listing(vehicleId: vehicleId, mine: true, ownerIndex: 0, vehicle: _card(v), specs: _specsOf(v), base: draft.base);
    if (isNew) _listings.add(x);
    x
      ..base = draft.base
      ..radiusKm = draft.serviceRadiusKm
      ..isPublished = draft.isPublished
      ..pricePerHour = draft.pricePerHour
      ..pricePerShift = draft.pricePerShift
      ..minHours = draft.minHours
      ..withOperator = draft.withOperator
      ..description = draft.description;
    if (draft.isPublished && !_requests.any((r) => r.vehicleId == vehicleId)) {
      final listing = x;
      _after(const Duration(seconds: 8), () => _incomingRequest(listing));
    }
    return _listingView(x);
  }

  void _incomingRequest(_Listing x) {
    if (!x.isPublished || x.status == EquipmentStatus.offline) return;
    final hours = x.minHours < 4 ? 4 : x.minHours;
    final start = _now.add(const Duration(days: 1));
    final r = _Request(
      id: _id('r'),
      vehicleId: x.vehicleId,
      mine: false,
      customer: _client(_seq, phone: true),
      work: Place(point: GeoPoint(x.base.point.lat + 0.02, x.base.point.lng - 0.03), address: _ky ? 'Курулуш аянтчасы, Ахунбаев к., 140' : 'Стройплощадка, ул. Ахунбаева, 140'),
      startAt: DateTime(start.year, start.month, start.day, 9),
      hours: hours,
      comment: _ky ? 'Плиталарды 5-кабатка көтөрүү' : 'Поднять плиты перекрытия на 5 этаж',
      estimated: estimatePrice(_listingView(x), hours) ?? 0,
      createdAt: _now,
    );
    _requests.add(r);
    _notify('special.request_received', {'request_id': r.id});
  }

  @override
  Future<Listing> setStatus(String vehicleId, EquipmentStatus status) async {
    await _io();
    final x = _listing(vehicleId);
    if (!x.mine) throw _err('FORBIDDEN', 403, 'Это не ваша техника', 'Бул сиздин техника эмес');
    if (status != EquipmentStatus.offline) _requireWork(ServiceModule.special);
    x.status = status;
    return _listingView(x);
  }

  @override
  Future<List<EquipmentRequest>> incomingRequests() async {
    await _io();
    final mine = {for (final x in _listings.where((x) => x.mine)) x.vehicleId};
    return [for (final r in _requests.where((r) => mine.contains(r.vehicleId)).toList().reversed) _requestView(r, forOwner: true)];
  }

  @override
  Future<EquipmentRequest> decide(String id, OwnerAction action, {String? reason}) async {
    await _io();
    final r = _request(id);
    final x = _listing(r.vehicleId);
    if (!x.mine) throw _err('FORBIDDEN', 403, 'Это не ваша техника', 'Бул сиздин техника эмес');
    final wrong = _err('REQUEST_WRONG_STATUS', 409, 'Заявка в другом статусе', 'Өтүнмө башка статуста');
    switch (action) {
      case OwnerAction.accept:
        if (r.status != RequestStatus.pending) throw wrong;
        _requireWork(ServiceModule.special);
        _commission(ServiceModule.special, r.estimated, _ky ? 'Өтүнмө үчүн комиссия' : 'Комиссия за заявку');
        r.status = RequestStatus.accepted;
      case OwnerAction.reject:
        if (r.status != RequestStatus.pending) throw wrong;
        r.status = RequestStatus.rejected;
        r.rejectReason = reason;
      case OwnerAction.start:
        if (r.status != RequestStatus.accepted) throw wrong;
        r.status = RequestStatus.inProgress;
        x.status = EquipmentStatus.busy;
      case OwnerAction.complete:
        if (r.status != RequestStatus.inProgress) throw wrong;
        r.status = RequestStatus.completed;
        x.status = EquipmentStatus.free;
    }
    return _requestView(r, forOwner: true);
  }

  static const _equipment = [
    ('crane', 'Zoomlion', 'QY25V', EquipmentSpecs(liftCapacityT: 25, boomReachM: 31.5), 0.010, 0.020, 250000, 1800000, 4),
    ('crane', 'XCMG', 'QY50K', EquipmentSpecs(liftCapacityT: 50, boomReachM: 40), -0.030, 0.050, 400000, 3000000, 4),
    ('crane', 'Ивановец', 'КС-45717', EquipmentSpecs(liftCapacityT: 25, boomReachM: 28), 0.040, -0.060, 220000, 1600000, 3),
    ('crane', 'Liebherr', 'LTM 1070', EquipmentSpecs(liftCapacityT: 70, boomReachM: 50), -0.050, -0.020, 600000, null, 4),
    ('excavator', 'Hyundai', 'R220LC-9S', EquipmentSpecs(bucketVolumeM3: 1.0), 0.020, 0.080, 300000, 2200000, 4),
    ('excavator', 'Komatsu', 'PC200-8', EquipmentSpecs(bucketVolumeM3: 0.9), -0.015, 0.110, 280000, 2000000, 4),
    ('excavator', 'CAT', '320D', EquipmentSpecs(bucketVolumeM3: 1.2), 0.060, 0.030, 320000, 2400000, 4),
    ('backhoe', 'JCB', '3CX', EquipmentSpecs(bucketVolumeM3: 1.0), -0.020, -0.050, 180000, 1300000, 2),
    ('backhoe', 'Terex', '860 SX', EquipmentSpecs(bucketVolumeM3: 1.0), 0.030, -0.110, 170000, 1200000, 2),
    ('manipulator', 'Isuzu', 'Giga + Kanglim', EquipmentSpecs(payloadKg: 10000, liftCapacityT: 7, boomReachM: 20), -0.010, 0.040, 200000, 1500000, 2),
    ('manipulator', 'Hino', 'Ranger + Unic', EquipmentSpecs(payloadKg: 5000, liftCapacityT: 3, boomReachM: 14), 0.050, -0.010, 150000, null, 2),
    ('dump_truck', 'Howo', 'ZZ3257', EquipmentSpecs(payloadKg: 25000), -0.040, 0.020, 150000, 1100000, 3),
    ('dump_truck', 'КамАЗ', '65115', EquipmentSpecs(payloadKg: 15000), 0.000, -0.090, 130000, 950000, 3),
    ('tow_truck', 'Isuzu', 'Elf эвакуатор', EquipmentSpecs(payloadKg: 3500), 0.015, -0.025, 120000, null, 1),
    ('tow_truck', 'Hino', '500 эвакуатор', EquipmentSpecs(payloadKg: 7000), -0.035, 0.070, 160000, null, 1),
    ('crane', 'Zoomlion', 'QY30', EquipmentSpecs(liftCapacityT: 30, boomReachM: 33), -0.020, 0.690, 270000, 1900000, 4), // Токмок
    ('excavator', 'Doosan', 'DX225', EquipmentSpecs(bucketVolumeM3: 1.05), -0.060, -0.720, 280000, 2000000, 4), // Кара-Балта
  ];

  void _seedListings() {
    for (final (i, (cat, make, model, specs, dLat, dLng, hour, shift, minHours)) in _equipment.indexed) {
      final base = GeoPoint(GeoPoint.bishkek.lat + dLat, GeoPoint.bishkek.lng + dLng);
      _listings.add(
        _Listing(
          vehicleId: 'eq$i',
          ownerIndex: i + 3,
          vehicle: VehicleCard(id: 'eq$i', categoryCode: cat, make: make, model: model, plateNumber: '01KG${(700 + i * 13) % 1000}EQ'),
          specs: specs,
          base: Place(point: base, address: DemoMarket._addresses[i % DemoMarket._addresses.length]),
        )
          ..status = i % 4 == 3 ? EquipmentStatus.busy : EquipmentStatus.free
          ..radiusKm = 20 + (i % 4) * 15
          ..pricePerHour = hour
          ..pricePerShift = shift
          ..minHours = minHours
          ..withOperator = cat != 'tow_truck' || i.isEven
          ..description = i % 3 == 0 ? (_ky ? 'Тажрыйбалуу машинист, документтер толук' : 'Опытный машинист, документы в порядке') : null,
      );
    }
  }

}

// ------------------------------------------------------------- состояние
class _Trip {
  _Trip({
    required this.id,
    required this.driverIndex,
    required this.vehicle,
    required this.departureAt,
    required this.seatsTotal,
    required this.route,
    this.mine = false,
    this.acceptsParcels = false,
    this.parcelPrice,
    this.pickupAddress,
    this.comment,
  });

  final String id;
  final bool mine;
  final int driverIndex;
  final VehicleCard vehicle;
  final DateTime departureAt;
  final int seatsTotal;
  final List<RoutePoint> route;
  final bool acceptsParcels;
  final int? parcelPrice;
  final String? pickupAddress;
  final String? comment;
  TripStatus status = TripStatus.scheduled;
  final bookings = <_Booking>[];

  int get confirmedSeats => bookings.where((b) => b.status == BookingStatus.confirmed).fold(0, (s, b) => s + b.seats);
  int get seatsAvailable => seatsTotal - bookings.where((b) => b.isActive).fold(0, (s, b) => s + b.seats);
}

class _Booking {
  _Booking({
    required this.id,
    required this.kind,
    required this.seats,
    required this.price,
    required this.fromId,
    required this.toId,
    required this.passenger,
    required this.createdAt,
    this.parcelDescription,
    this.recipientName,
    this.recipientPhone,
    this.comment,
  });

  final String id;
  final BookingKind kind;
  final int seats;
  final int price;
  final int fromId;
  final int toId;
  final ClientCard passenger;
  final DateTime createdAt;
  final String? parcelDescription;
  final String? recipientName;
  final String? recipientPhone;
  final String? comment;
  BookingStatus status = BookingStatus.pending;

  bool get isActive => status == BookingStatus.pending || status == BookingStatus.confirmed;
}

class _Order {
  _Order({
    required this.id,
    required this.mine,
    required this.customer,
    required this.pickup,
    required this.dropoff,
    required this.cargoType,
    required this.offeredPrice,
    required this.createdAt,
    required this.expiresAt,
    this.description,
    this.weightKg,
    this.loaders = 0,
    this.categoryCode,
    this.scheduledAt,
  });

  final String id;
  final bool mine;
  final ClientCard customer;
  final Place pickup;
  final Place dropoff;
  final String cargoType;
  final String? description;
  final int? weightKg;
  final int loaders;
  final String? categoryCode;
  final DateTime? scheduledAt;
  final DateTime createdAt;
  final DateTime expiresAt;
  int offeredPrice;
  int? finalPrice;
  String? cancelReason;
  CargoStatus status = CargoStatus.searching;
  bool driverIsMe = false;
  final offers = <_Offer>[];
}

class _Offer {
  _Offer({
    required this.id,
    required this.price,
    required this.eta,
    required this.expiresAt,
    required this.driverIndex,
    required this.driver,
    required this.vehicle,
    this.mine = false,
  });

  final String id;
  final bool mine;
  final int price;
  final int? eta;
  final DateTime expiresAt;
  final int driverIndex;
  final DriverCard driver;
  final VehicleCard vehicle;
  OfferStatus status = OfferStatus.active;
}

class _Listing {
  _Listing({required this.vehicleId, required this.ownerIndex, required this.vehicle, required this.specs, required this.base, this.mine = false});

  final String vehicleId;
  final bool mine;
  final int ownerIndex;
  final VehicleCard vehicle;
  final EquipmentSpecs specs;
  Place base;
  EquipmentStatus status = EquipmentStatus.free;
  bool isPublished = true;
  int radiusKm = 30;
  int? pricePerHour;
  int? pricePerShift;
  int minHours = 1;
  bool withOperator = true;
  String? description;
  List<String> photos = const [];
}

class _Request {
  _Request({
    required this.id,
    required this.vehicleId,
    required this.mine,
    required this.customer,
    required this.work,
    required this.startAt,
    required this.hours,
    required this.estimated,
    required this.createdAt,
    this.comment,
  });

  final String id;
  final String vehicleId;
  final bool mine;
  final ClientCard customer;
  final Place work;
  final DateTime startAt;
  final int hours;
  final String? comment;
  final int estimated;
  final DateTime createdAt;
  RequestStatus status = RequestStatus.pending;
  String? rejectReason;
}
