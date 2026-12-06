import '../../../core/models/market.dart';

class Tariff {
  const Tariff({
    required this.module,
    required this.shiftHours,
    required this.commissionPercent,
    required this.commissionFixed,
    required this.minBalanceToWork,
    this.shiftPrice,
    this.categoryCode,
  });

  factory Tariff.fromJson(Json j) => Tariff(
        module: ServiceModule.parse(j['module'] as String),
        categoryCode: j['category_code'] as String?,
        shiftPrice: j['shift_price'] as int?,
        shiftHours: j['shift_hours'] as int,
        commissionPercent: (j['commission_percent'] as num).toDouble(),
        commissionFixed: j['commission_fixed'] as int,
        minBalanceToWork: j['min_balance_to_work'] as int,
      );

  final ServiceModule module;
  final String? categoryCode;

  /// null — смена в этом разделе не продаётся, только комиссия.
  final int? shiftPrice;
  final int shiftHours;
  final double commissionPercent;
  final int commissionFixed;
  final int minBalanceToWork;

  bool get hasCommission => commissionPercent > 0 || commissionFixed > 0;
}

class Shift {
  const Shift({required this.module, required this.startsAt, required this.endsAt});

  factory Shift.fromJson(Json j) =>
      Shift(module: ServiceModule.parse(j['module'] as String), startsAt: parseTime(j['starts_at']), endsAt: parseTime(j['ends_at']));

  final ServiceModule module;
  final DateTime startsAt;
  final DateTime endsAt;
}

/// Допуск к работе в разделе: через смену или через комиссию с баланса.
class ModuleAccess {
  const ModuleAccess({required this.module, required this.canWork, this.tariff, this.via, this.blockedReason});

  factory ModuleAccess.fromJson(Json j) => ModuleAccess(
        module: ServiceModule.parse(j['module'] as String),
        tariff: j['tariff'] == null ? null : Tariff.fromJson(j['tariff'] as Json),
        canWork: j['can_work'] as bool,
        via: j['via'] as String?,
        blockedReason: j['blocked_reason'] as String?,
      );

  final ServiceModule module;
  final Tariff? tariff;
  final bool canWork;

  /// shift | commission
  final String? via;

  /// SHIFT_REQUIRED | BALANCE_TOO_LOW | SHIFT_NOT_AVAILABLE
  final String? blockedReason;
}

class Wallet {
  const Wallet({required this.balance, required this.shifts, required this.modules});

  factory Wallet.fromJson(Json j) => Wallet(
        balance: j['balance'] as int,
        shifts: jsonList(j['shifts']).map(Shift.fromJson).toList(),
        modules: jsonList(j['modules']).map(ModuleAccess.fromJson).toList(),
      );

  final int balance;
  final List<Shift> shifts;
  final List<ModuleAccess> modules;

  Shift? shiftFor(ServiceModule m) => shifts.where((s) => s.module == m && s.endsAt.isAfter(DateTime.now())).firstOrNull;
  ModuleAccess? accessFor(ServiceModule m) => modules.where((a) => a.module == m).firstOrNull;
}

class LedgerLine {
  const LedgerLine({required this.id, required this.amount, required this.balanceAfter, required this.type, required this.createdAt, this.module, this.description});

  factory LedgerLine.fromJson(Json j) => LedgerLine(
        id: j['id'] as int,
        amount: j['amount'] as int,
        balanceAfter: j['balance_after'] as int,
        type: j['type'] as String,
        module: j['module'] == null ? null : ServiceModule.parse(j['module'] as String),
        description: j['description'] as String?,
        createdAt: parseTime(j['created_at']),
      );

  final int id;
  final int amount;
  final int balanceAfter;

  /// topup | shift_purchase | commission | commission_refund | bonus | adjustment
  final String type;
  final ServiceModule? module;
  final String? description;
  final DateTime createdAt;
}

enum PaymentStatus { created, pending, succeeded, failed, cancelled, refunded }

class Payment {
  const Payment({required this.id, required this.provider, required this.amount, required this.status, this.paymentUrl, this.failureReason});

  factory Payment.fromJson(Json j) => Payment(
        id: j['id'] as String,
        provider: j['provider'] as String,
        amount: j['amount'] as int,
        status: PaymentStatus.values.byName(j['status'] as String),
        paymentUrl: j['payment_url'] as String?,
        failureReason: j['failure_reason'] as String?,
      );

  final String id;
  final String provider;
  final int amount;
  final PaymentStatus status;

  /// Страница оплаты агрегатора (Freedom Pay); у тестового провайдера — null, платёж сразу проведён.
  final String? paymentUrl;
  final String? failureReason;

  bool get isFinal => status != PaymentStatus.created && status != PaymentStatus.pending;
}

/// Пределы пополнения — как TOPUP_MIN / TOPUP_MAX на backend.
const topupMin = 5000;
const topupMax = 5000000;

abstract interface class WalletRepository {
  Future<Wallet> wallet();
  Future<List<LedgerLine>> history({int? beforeId});
  Future<List<String>> providers();
  Future<Payment> topup(int amount, String provider);
  Future<Payment> payment(String id);
  Future<Shift> buyShift(ServiceModule module, {required String idempotencyKey});
}
