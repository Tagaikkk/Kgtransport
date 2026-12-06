import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';

const _billingCodes = {'SHIFT_REQUIRED', 'BALANCE_TOO_LOW', 'INSUFFICIENT_BALANCE'};
const _verificationCodes = {'DRIVER_NOT_VERIFIED', 'VEHICLE_NOT_APPROVED'};

/// Ошибки «нет допуска к работе» ведут прямо туда, где это исправляется: кошелёк или проверка документов.
void handleWorkError(BuildContext context, Object error) {
  if (error is! ApiException || !(_billingCodes.contains(error.code) || _verificationCodes.contains(error.code))) {
    showError(context, error);
    return;
  }
  final l = AppLocalizations.of(context);
  final billing = _billingCodes.contains(error.code);
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          IconTile(billing ? Icons.account_balance_wallet_outlined : Icons.badge_outlined, size: 56, color: AppColors.red),
          const SizedBox(height: 14),
          Text(billing ? l.workBlockedBilling : l.workBlockedVerification, style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(error.message ?? l.unknownError, style: const TextStyle(color: AppColors.ink2, fontSize: 15)),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('gateAction'),
            onPressed: () {
              Navigator.pop(ctx);
              billing ? context.go('/wallet') : context.push('/verification');
            },
            child: Text(billing ? l.openWallet : l.verification),
          ),
        ]),
      ),
    ),
  );
}

/// Выполнить действие водителя; при отказе — объяснить и предложить решение.
Future<bool> runWork(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) handleWorkError(context, e);
    return false;
  }
}
