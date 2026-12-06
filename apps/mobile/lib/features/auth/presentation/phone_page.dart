import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/ui/widgets.dart';
import '../../../core/utils/phone.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/auth_repository.dart';
import 'login_controller.dart';

class PhonePage extends ConsumerStatefulWidget {
  const PhonePage({super.key});

  @override
  ConsumerState<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends ConsumerState<PhonePage> {
  final _phone = TextEditingController();

  String? get _normalized => normalizeKgPhone(_phone.text);

  Future<void> _submit(OtpChannel channel) async {
    final phone = _normalized;
    if (phone == null) return;
    final ok = await ref.read(loginControllerProvider.notifier).requestCode(phone, channel: channel);
    if (!mounted) return;
    if (ok) {
      context.push('/login/otp');
    } else {
      showError(context, ref.read(loginControllerProvider).error!);
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final busy = ref.watch(loginControllerProvider).busy;
    final valid = _normalized != null;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Spacer(),
            Text(l.loginTitle, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(l.loginSubtitle),
            const SizedBox(height: 24),
            TextField(
              key: const Key('phone'),
              controller: _phone,
              autofocus: true,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: [KgPhoneInputFormatter()],
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(OtpChannel.whatsapp),
              decoration: InputDecoration(
                labelText: l.phoneLabel,
                prefixText: '+996 ',
                hintText: '700 123 456',
                border: const OutlineInputBorder(),
                helperText: _phone.text.isNotEmpty && !valid ? l.phoneInvalid : null,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('getCode'),
              onPressed: valid && !busy ? () => _submit(OtpChannel.whatsapp) : null,
              child: busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l.getCode),
            ),
            TextButton(onPressed: valid && !busy ? () => _submit(OtpChannel.sms) : null, child: Text(l.getCodeSms)),
            const Spacer(flex: 2),
            const LanguageSelector(),
          ]),
        ),
      ),
    );
  }
}

/// Переключатель языка без входа (для экрана логина и профиля).
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key, this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    return SegmentedButton<String>(
      segments: const [ButtonSegment(value: 'ru', label: Text('Русский')), ButtonSegment(value: 'ky', label: Text('Кыргызча'))],
      selected: {code},
      onSelectionChanged: (s) => onChanged != null ? onChanged!(s.first) : ref.read(localeProvider.notifier).set(s.first),
    );
  }
}
