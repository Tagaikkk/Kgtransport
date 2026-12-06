import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/ui/widgets.dart';
import '../../../core/utils/phone.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/auth_repository.dart';
import 'auth_hero.dart';
import 'login_controller.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key});

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  final _code = TextEditingController();
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _startTimer(ref.read(loginControllerProvider).otp?.resendAfter ?? 60);
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      if (mounted) setState(() => _secondsLeft = (_secondsLeft - 1).clamp(0, 999));
    });
  }

  Future<void> _verify(String code, int length) async {
    if (code.length != length) return;
    await ref.read(loginControllerProvider.notifier).verify(code);
    final error = ref.read(loginControllerProvider).error;
    if (!mounted || error == null) return; // успех: роутер сам уведёт на главный экран
    _code.clear();
    if (error is ApiException && (error.code == 'OTP_EXPIRED' || error.code == 'OTP_TOO_MANY_ATTEMPTS')) _startTimer(0);
  }

  Future<void> _resend() async {
    final otp = ref.read(loginControllerProvider).otp;
    if (otp == null) return;
    if (await ref.read(loginControllerProvider.notifier).requestCode(otp.phone, channel: otp.channel)) {
      _startTimer(ref.read(loginControllerProvider).otp!.resendAfter);
    } else if (mounted) {
      final e = ref.read(loginControllerProvider).error;
      if (e is ApiException && e.details['retry_after'] is int) _startTimer(e.details['retry_after'] as int);
      showError(context, e!);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(loginControllerProvider);
    final otp = state.otp;
    if (otp == null) return const SizedBox.shrink();
    final phone = formatKgPhone(otp.phone);

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthHero(compact: true, onBack: () => context.pop()),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.otpTitle, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(otp.channel == OtpChannel.whatsapp ? l.otpSentWhatsapp(phone) : l.otpSentSms(phone)),
                  const SizedBox(height: 24),
                  TextField(
                    key: const Key('otp'),
                    controller: _code,
                    autofocus: true,
                    enabled: !state.busy,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    maxLength: otp.codeLength,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 12),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (v) => _verify(v, otp.codeLength),
                    decoration: InputDecoration(counterText: '', errorText: state.error == null ? null : errorText(context, state.error!)),
                  ),
                  const SizedBox(height: 16),
                  if (state.busy) const Center(child: CircularProgressIndicator()),
                  TextButton(
                    onPressed: _secondsLeft > 0 || state.busy ? null : _resend,
                    child: Text(_secondsLeft > 0 ? l.resendIn(_secondsLeft) : l.resend),
                  ),
                  TextButton(onPressed: () => context.pop(), child: Text(l.changeNumber)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
