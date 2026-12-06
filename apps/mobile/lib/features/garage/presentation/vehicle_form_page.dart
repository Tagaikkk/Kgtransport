import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/vehicle.dart';
import 'garage_controller.dart';
import 'spec_labels.dart';

/// Форма машины: поля характеристик строятся из required_specs выбранной категории
/// (их задаёт backend → новая категория техники не требует релиза приложения).
class VehicleFormPage extends ConsumerStatefulWidget {
  const VehicleFormPage({super.key});

  @override
  ConsumerState<VehicleFormPage> createState() => _VehicleFormPageState();
}

class _VehicleFormPageState extends ConsumerState<VehicleFormPage> {
  final _form = GlobalKey<FormState>();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _plate = TextEditingController();
  final _color = TextEditingController();
  final _specs = {for (final f in specFields) f: TextEditingController()};
  VehicleCategory? _category;
  bool _saving = false;
  Set<String> _serverErrors = {};

  @override
  void dispose() {
    for (final c in [_make, _model, _year, _plate, _color, ..._specs.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _serverErrors = {});
    if (!_form.currentState!.validate() || _category == null) return;
    final cat = _category!;
    setState(() => _saving = true);
    try {
      await ref.read(garageProvider.notifier).create(VehicleDraft(
            categoryCode: cat.code,
            make: _make.text.trim(),
            model: _model.text.trim(),
            plateNumber: _plate.text.trim(),
            year: int.tryParse(_year.text),
            color: _color.text.trim().isEmpty ? null : _color.text.trim(),
            specs: {
              for (final f in cat.requiredSpecs) f: ?num.tryParse(_specs[f]!.text.replaceAll(',', '.')),
            },
          ));
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverErrors = e.fieldErrors);
      showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? AppLocalizations.of(context).requiredField : null;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.addVehicle)),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(categoriesProvider)),
        data: (cats) => Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButtonFormField<VehicleCategory>(
              key: const Key('category'),
              isExpanded: true, // длинные названия («Спринтер / Газель (до 3,5 т)») не ломают строку
              initialValue: _category,
              decoration: InputDecoration(labelText: l.category, border: const OutlineInputBorder()),
              items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(c.name, overflow: TextOverflow.ellipsis))],
              validator: (v) => v == null ? l.requiredField : null,
              onChanged: (c) => setState(() => _category = c),
            ),
            const SizedBox(height: 12),
            _field(_make, l.make, key: 'make', validator: _required),
            _field(_model, l.model, key: 'model', validator: _required),
            _field(_plate, l.plate, key: 'plate', hint: l.plateHint, validator: _required, caps: true),
            _field(_year, l.year, key: 'year', number: true),
            _field(_color, l.color, key: 'color'),
            if (_category != null)
              for (final f in _category!.requiredSpecs)
                _field(
                  _specs[f]!,
                  specLabel(l, f),
                  key: 'spec_$f',
                  number: true,
                  decimal: !integerSpecs.contains(f),
                  serverError: _serverErrors.contains(f) ? l.requiredField : null,
                  validator: (v) => _required(v) ?? (num.tryParse((v ?? '').replaceAll(',', '.')) == null ? l.invalidNumber : null),
                ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('saveVehicle'),
              onPressed: _saving ? null : _save,
              child: _saving ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l.save),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    required String key,
    String? hint,
    bool number = false,
    bool decimal = false,
    bool caps = false,
    String? serverError,
    FormFieldValidator<String>? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: Key(key),
        controller: c,
        textCapitalization: caps ? TextCapitalization.characters : TextCapitalization.sentences,
        keyboardType: number ? TextInputType.numberWithOptions(decimal: decimal) : TextInputType.text,
        inputFormatters: number ? [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))] : null,
        validator: validator,
        decoration: InputDecoration(labelText: label, hintText: hint, errorText: serverError, border: const OutlineInputBorder()),
      ),
    );
  }
}
