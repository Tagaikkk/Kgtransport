import '../core/network/api_exception.dart';
import '../core/network/file_uploader.dart';
import '../core/ui/widgets.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/garage/domain/vehicle.dart';
import '../features/profile/domain/profile.dart';
import '../features/verification/domain/verification.dart';

/// Веб-демо без сервера: тот же UI, а «backend» живёт в памяти вкладки и повторяет
/// правила настоящего API (коды ошибок, обязательные характеристики, полнота документов).
/// Модерацию изображает таймер: через [reviewDelay] после отправки всё одобряется.
class DemoBackend implements AuthRepository, ProfileRepository, GarageRepository, VerificationRepository, FileUploader {
  DemoBackend(this._locale);

  static const demoCode = '111111';
  static const reviewDelay = Duration(seconds: 15);

  final String Function() _locale;
  bool get _ky => _locale() == 'ky';

  bool _session = false;
  int _attemptsLeft = 5;
  String _phone = '';
  String? _fullName;
  String _userLocale = 'ru';
  UserRole _role = UserRole.client;

  VerificationStatus _driverStatus = VerificationStatus.draft;
  String? _licenseNumber;
  String? _licenseExpires;
  DateTime? _submittedAt;
  final _docs = <_Doc>[];
  final _vehicles = <_Vehicle>[];
  String? _activeVehicleId;
  int _seq = 0;

  String _id(String p) => '$p-${++_seq}';
  Future<void> _latency() => Future<void>.delayed(const Duration(milliseconds: 350));

  ApiException _error(String code, int status, String ru, String ky, [Map<String, dynamic> details = const {}]) =>
      ApiException(code: code, status: status, message: _ky ? ky : ru, details: details);

  // ------------------------------------------------- для рынка (DemoMarket)
  String get userId => 'demo-user';
  String? get userName => _fullName;
  String get userPhone => _phone;

  bool get driverApproved {
    _tickModeration();
    return _driverStatus == VerificationStatus.approved;
  }

  Vehicle? vehicleOf(String id) {
    _tickModeration();
    final v = _vehicles.where((x) => x.id == id).firstOrNull;
    return v == null ? null : _toVehicle(v);
  }

  /// Кнопка демо «Готовый автопарк»: профиль одобрен, в гараже минивэн, Портер и автокран.
  Future<void> seedFleet() async {
    await _latency();
    _fullName ??= _ky ? 'Демо айдоочу' : 'Демо водитель';
    _driverStatus = VerificationStatus.approved;
    _licenseNumber ??= 'AA1234567';
    _licenseExpires ??= '2031-05-01';
    final fleet = <(String, String, String, String, String, Map<String, num?>)>[
      ('minivan', 'Toyota', 'Alphard', '01KG555DMO', 'белый', {'seats': 6}),
      ('porter', 'Hyundai', 'Porter II', '01KG556DMO', 'синий', {'payload_kg': 1500}),
      ('crane', 'Zoomlion', 'QY25V', '01KG557DMO', 'жёлтый', {'lift_capacity_t': 25, 'boom_reach_m': 31.5}),
    ];
    for (final (cat, make, model, plate, color, specs) in fleet) {
      if (_vehicles.any((v) => v.plate == plate)) continue;
      _vehicles.add(_Vehicle(id: _id('v'), categoryCode: cat, make: make, model: model, plate: plate, color: color, year: 2019, specs: specs)
        ..status = VerificationStatus.approved);
    }
    _activeVehicleId ??= _vehicles.first.id;
  }

  // ------------------------------------------------------------------ auth
  @override
  Future<bool> hasSession() async => _session;

  @override
  Future<OtpRequestResult> requestOtp(String phone, {OtpChannel channel = OtpChannel.whatsapp}) async {
    await _latency();
    _phone = phone;
    _attemptsLeft = 5;
    return OtpRequestResult(phone: phone, channel: channel, codeLength: 6, resendAfter: 60);
  }

  @override
  Future<Profile> verifyOtp(String phone, String code) async {
    await _latency();
    if (_attemptsLeft <= 0) {
      throw _error('OTP_TOO_MANY_ATTEMPTS', 429, 'Слишком много попыток. Запросите новый код.',
          'Аракеттер өтө көп болду. Жаңы код сураңыз.');
    }
    if (code != demoCode) {
      _attemptsLeft--;
      throw _error('OTP_INVALID', 400, 'Неверный код. Осталось попыток: $_attemptsLeft',
          'Код туура эмес. Калган аракеттер: $_attemptsLeft');
    }
    _session = true;
    _userLocale = _locale();
    return _profile();
  }

  @override
  Future<void> logout() async => _session = false;

  // --------------------------------------------------------------- profile
  Profile _profile() {
    _tickModeration();
    final active = _vehicles.where((v) => v.id == _activeVehicleId).firstOrNull;
    return Profile(
      id: 'demo-user',
      phone: _phone,
      fullName: _fullName,
      locale: _userLocale,
      activeRole: _role,
      driver: DriverInfo(
        status: _driverStatus,
        activeVehicle: active == null
            ? null
            : ActiveVehicle(
                id: active.id,
                categoryName: _category(active.categoryCode).name,
                make: active.make,
                model: active.model,
                plateNumber: active.plate,
                status: active.status,
              ),
      ),
    );
  }

  @override
  Future<Profile> me() async => _profile();

  @override
  Future<Profile> update({String? fullName, String? locale}) async {
    await _latency();
    if (fullName != null) _fullName = fullName.trim().isEmpty ? null : fullName.trim();
    if (locale != null) _userLocale = locale;
    return _profile();
  }

  @override
  Future<Profile> switchRole(UserRole role) async {
    await _latency();
    _role = role;
    return _profile();
  }

  // ---------------------------------------------------------------- garage
  VehicleCategory _category(String code) => categoriesFor(_ky).firstWhere((c) => c.code == code);

  @override
  Future<List<VehicleCategory>> categories() async {
    await _latency();
    return categoriesFor(_ky);
  }

  @override
  Future<List<Vehicle>> vehicles() async {
    await _latency();
    _tickModeration();
    return [for (final v in _vehicles) _toVehicle(v)];
  }

  Vehicle _toVehicle(_Vehicle v) => Vehicle(
        id: v.id,
        categoryCode: v.categoryCode,
        categoryName: _category(v.categoryCode).name,
        make: v.make,
        model: v.model,
        year: v.year,
        color: v.color,
        plateNumber: v.plate,
        specs: v.specs,
        status: v.status,
        isActive: v.id == _activeVehicleId,
        photos: [for (final p in v.photos) VehiclePhoto(id: p, url: p, kind: 'other')],
      );

  @override
  Future<Vehicle> create(VehicleDraft draft) async {
    await _latency();
    final cat = _category(draft.categoryCode);
    final missing = cat.requiredSpecs.where((f) => draft.specs[f] == null).toList();
    if (missing.isNotEmpty) {
      throw _error('VEHICLE_SPEC_REQUIRED', 422, 'Заполните характеристики: ${missing.join(', ')}',
          'Мүнөздөмөлөрдү толтуруңуз: ${missing.join(', ')}', {'fields': missing});
    }
    final plate = normalizePlate(draft.plateNumber);
    if (plate == null) {
      throw _error('INVALID_PLATE', 422, 'Неверный госномер', 'Мамлекеттик номер туура эмес', {
        'fields': ['plate_number'],
      });
    }
    if (_vehicles.any((v) => v.plate == plate)) {
      throw _error('PLATE_ALREADY_REGISTERED', 409, 'Машина с таким госномером уже зарегистрирована',
          'Мындай мамлекеттик номердеги унаа катталган', {
        'fields': ['plate_number'],
      });
    }
    final v = _Vehicle(
      id: _id('v'),
      categoryCode: cat.code,
      make: draft.make,
      model: draft.model,
      plate: plate,
      year: draft.year,
      color: draft.color,
      specs: {for (final f in cat.requiredSpecs) f: draft.specs[f]},
    );
    _vehicles.add(v);
    _activeVehicleId ??= v.id;
    return _toVehicle(v);
  }

  @override
  Future<void> setActive(String vehicleId) async {
    await _latency();
    _activeVehicleId = vehicleId;
  }

  @override
  Future<void> archive(String vehicleId) async {
    await _latency();
    _vehicles.removeWhere((v) => v.id == vehicleId);
    _docs.removeWhere((d) => d.vehicleId == vehicleId);
    if (_activeVehicleId == vehicleId) _activeVehicleId = _vehicles.firstOrNull?.id;
  }

  @override
  Future<Vehicle> addPhoto(String vehicleId, String fileKey, {String kind = 'other'}) async {
    await _latency();
    final v = _vehicles.firstWhere((x) => x.id == vehicleId);
    if (v.photos.length >= 10) {
      throw _error('PHOTO_LIMIT_REACHED', 422, 'Можно загрузить не более 10 фото', '10 сүрөттөн ашык жүктөөгө болбойт');
    }
    v.photos.add(fileKey);
    return _toVehicle(v);
  }

  /// В демо файл никуда не уходит: «ключом» служит локальный blob:-адрес картинки.
  @override
  Future<String> upload(String filePath, UploadPurpose purpose) async {
    await _latency();
    return filePath;
  }

  // ---------------------------------------------------------- verification
  void _tickModeration() {
    final at = _submittedAt;
    if (at == null || DateTime.now().difference(at) < reviewDelay) return;
    _submittedAt = null;
    if (_driverStatus == VerificationStatus.pending) _driverStatus = VerificationStatus.approved;
    for (final v in _vehicles.where((v) => v.status == VerificationStatus.pending)) {
      v.status = VerificationStatus.approved;
    }
    for (final d in _docs.where((d) => d.status == VerificationStatus.pending)) {
      d.status = VerificationStatus.approved;
    }
  }

  List<VerificationDocument> _docsOf(String? vehicleId) => [
        for (final d in _docs.where((d) => d.vehicleId == vehicleId))
          VerificationDocument(id: d.id, type: d.type, vehicleId: d.vehicleId, status: d.status),
      ];

  List<String> _missingDriver() => [
        for (final t in driverRequiredDocs)
          if (!_docs.any((d) => d.vehicleId == null && d.type == t)) t,
        if (_licenseNumber == null) 'license_number',
        if (_licenseExpires == null) 'license_expires_at',
      ];

  List<String> _missingVehicle(_Vehicle v) => [
        for (final t in vehicleRequiredDocs)
          if (!_docs.any((d) => d.vehicleId == v.id && d.type == t)) t,
        if (v.photos.isEmpty) 'photos',
      ];

  VerificationOverview _overview() {
    _tickModeration();
    return VerificationOverview(
      driver: DriverVerification(
        status: _driverStatus,
        licenseNumber: _licenseNumber,
        licenseExpiresAt: _licenseExpires,
        documents: _docsOf(null),
        missing: _missingDriver(),
      ),
      vehicles: [
        for (final v in _vehicles)
          VehicleVerification(
            id: v.id,
            plateNumber: v.plate,
            status: v.status,
            documents: _docsOf(v.id),
            missing: _missingVehicle(v),
            photosCount: v.photos.length,
          ),
      ],
    );
  }

  @override
  Future<VerificationOverview> overview() async {
    await _latency();
    return _overview();
  }

  @override
  Future<void> addDocument(String type, String fileKey, {String? vehicleId}) async {
    await _latency();
    _docs.add(_Doc(id: _id('d'), type: type, vehicleId: vehicleId));
  }

  @override
  Future<VerificationOverview> submit({String? licenseNumber, String? licenseExpiresAt, List<String>? vehicleIds}) async {
    await _latency();
    final driverEditable = _driverStatus.isEditable;
    if (driverEditable) {
      _licenseNumber = licenseNumber ?? _licenseNumber;
      _licenseExpires = licenseExpiresAt ?? _licenseExpires;
    }
    final vehicles = _vehicles.where((v) => v.status.isEditable).toList();
    final missing = <String, List<String>>{
      if (driverEditable && _missingDriver().isNotEmpty) 'driver': _missingDriver(),
      for (final v in vehicles)
        if (_missingVehicle(v).isNotEmpty) v.id: _missingVehicle(v),
    };
    if (!driverEditable && vehicles.isEmpty) {
      throw _error('NOTHING_TO_SUBMIT', 409, 'Нет данных для отправки на проверку', 'Текшерүүгө жөнөтө турган маалымат жок');
    }
    if (missing.isNotEmpty) {
      throw _error('VERIFICATION_INCOMPLETE', 422, 'Загрузите недостающие документы и данные',
          'Жетишпеген документтерди жана маалыматтарды жүктөңүз', {'missing': missing});
    }
    if (driverEditable) _driverStatus = VerificationStatus.pending;
    for (final v in vehicles) {
      v.status = VerificationStatus.pending;
    }
    _submittedAt = DateTime.now();
    return _overview();
  }
}

class _Vehicle {
  _Vehicle({
    required this.id,
    required this.categoryCode,
    required this.make,
    required this.model,
    required this.plate,
    required this.specs,
    this.year,
    this.color,
  });

  final String id;
  final String categoryCode;
  final String make;
  final String model;
  final String plate;
  final int? year;
  final String? color;
  final Map<String, num?> specs;
  final photos = <String>[];
  VerificationStatus status = VerificationStatus.draft;
}

class _Doc {
  _Doc({required this.id, required this.type, this.vehicleId});

  final String id;
  final String type;
  final String? vehicleId;
  VerificationStatus status = VerificationStatus.pending;
}

/// Те же правила, что на backend: кириллица-двойники → латиница, без пробелов, 4–12 символов.
String? normalizePlate(String input) {
  const lookalikes = {'А': 'A', 'В': 'B', 'Е': 'E', 'К': 'K', 'М': 'M', 'Н': 'H', 'О': 'O', 'Р': 'P', 'С': 'C', 'Т': 'T', 'У': 'Y', 'Х': 'X'};
  final s = input.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '').split('').map((c) => lookalikes[c] ?? c).join();
  return RegExp(r'^[A-Z0-9]{4,12}$').hasMatch(s) ? s : null;
}

/// Справочник как в миграции 0002_seed_vehicle_categories.sql.
List<VehicleCategory> categoriesFor(bool ky) {
  VehicleCategory c(String code, List<String> modules, String ru, String kyName, List<String> specs) =>
      VehicleCategory(code: code, name: ky ? kyName : ru, modules: modules, requiredSpecs: specs);
  return [
    c('sedan', ['intercity'], 'Легковой автомобиль', 'Жеңил унаа', ['seats']),
    c('minivan', ['intercity'], 'Минивэн', 'Минивэн', ['seats']),
    c('microbus', ['intercity'], 'Микроавтобус', 'Микроавтобус', ['seats']),
    c('porter', ['cargo'], 'Портер (до 1,5 т)', 'Портер (1,5 т чейин)', ['payload_kg']),
    c('sprinter', ['cargo'], 'Спринтер / Газель (до 3,5 т)', 'Спринтер / Газель (3,5 т чейин)', ['payload_kg']),
    c('truck_10t', ['cargo'], 'Грузовик (до 10 т)', 'Жүк ташуучу унаа (10 т чейин)', ['payload_kg']),
    c('fura', ['cargo'], 'Фура (20+ т)', 'Фура (20+ т)', ['payload_kg']),
    c('dump_truck', ['cargo', 'special'], 'Самосвал', 'Самосвал', ['payload_kg']),
    c('excavator', ['special'], 'Экскаватор', 'Экскаватор', ['bucket_volume_m3']),
    c('backhoe', ['special'], 'Экскаватор-погрузчик', 'Экскаватор-жүктөгүч', ['bucket_volume_m3']),
    c('manipulator', ['special'], 'Манипулятор', 'Манипулятор', ['payload_kg', 'lift_capacity_t', 'boom_reach_m']),
    c('crane', ['special'], 'Автокран', 'Автокран', ['lift_capacity_t', 'boom_reach_m']),
    c('tow_truck', ['special'], 'Эвакуатор', 'Эвакуатор', ['payload_kg']),
  ];
}
