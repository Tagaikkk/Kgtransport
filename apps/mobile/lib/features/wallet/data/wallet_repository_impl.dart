import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/market.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/wallet.dart';

class ApiWalletRepository implements WalletRepository {
  ApiWalletRepository(this._dio);

  final Dio _dio;

  @override
  Future<Wallet> wallet() => guardApi(() async => Wallet.fromJson((await _dio.get<Json>('/me/wallet')).data!));

  @override
  Future<List<LedgerLine>> history({int? beforeId}) => guardApi(() async {
        final res = await _dio.get<List<dynamic>>('/me/wallet/transactions', queryParameters: {'before_id': ?beforeId, 'limit': 30});
        return res.data!.map((e) => LedgerLine.fromJson(e as Json)).toList();
      });

  @override
  Future<List<String>> providers() => guardApi(() async {
        final res = await _dio.get<Json>('/billing/providers');
        return (res.data!['providers'] as List).cast<String>();
      });

  @override
  Future<Payment> topup(int amount, String provider) => guardApi(() async {
        final res = await _dio.post<Json>('/me/wallet/topups', data: {'amount': amount, 'provider': provider});
        return Payment.fromJson(res.data!);
      });

  @override
  Future<Payment> payment(String id) => guardApi(() async => Payment.fromJson((await _dio.get<Json>('/me/wallet/topups/$id')).data!));

  @override
  Future<Shift> buyShift(ServiceModule module, {required String idempotencyKey}) => guardApi(() async {
        final res = await _dio.post<Json>('/me/shifts', data: {'module': module.name, 'idempotency_key': idempotencyKey});
        final j = res.data!;
        return Shift(module: module, startsAt: parseTime(j['starts_at']), endsAt: parseTime(j['ends_at']));
      });
}

final walletRepositoryProvider = Provider<WalletRepository>((ref) => ApiWalletRepository(ref.watch(dioProvider)));
