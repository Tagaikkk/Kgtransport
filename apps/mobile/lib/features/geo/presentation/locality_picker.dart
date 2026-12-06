import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../data/geo_repository_impl.dart';
import '../domain/locality.dart';

/// Популярные направления — для пустого поиска и подсказок на главной.
final popularLocalitiesProvider = FutureProvider<List<Locality>>((ref) => ref.watch(localityRepositoryProvider).search(''));

/// Выбор города/села: поиск с автодополнением (ң/ө/ү можно не набирать).
Future<Locality?> pickLocality(BuildContext context, {required String title}) => showModalBottomSheet<Locality>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LocalitySheet(title: title),
    );

class _LocalitySheet extends ConsumerStatefulWidget {
  const _LocalitySheet({required this.title});

  final String title;

  @override
  ConsumerState<_LocalitySheet> createState() => _LocalitySheetState();
}

class _LocalitySheetState extends ConsumerState<_LocalitySheet> {
  Timer? _debounce;
  String _query = '';
  late Future<List<Locality>> _results = ref.read(localityRepositoryProvider).search('');

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _query = q;
        _results = ref.read(localityRepositoryProvider).search(q);
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Padding(
        padding: EdgeInsets.only(left: 16, right: 16, bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            key: const Key('localitySearch'),
            autofocus: true,
            onChanged: _onChanged,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.searchLocality),
          ),
          const SizedBox(height: 8),
          if (_query.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 4), child: Text(l.popular, style: const TextStyle(color: AppColors.ink3))),
          Expanded(
            child: FutureBuilder<List<Locality>>(
              future: _results,
              builder: (context, snap) {
                if (snap.hasError) return Center(child: Text(l.networkError));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!;
                if (items.isEmpty) return EmptyState(icon: Icons.travel_explore, title: l.nothingFound);
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(indent: 56),
                  itemBuilder: (_, i) {
                    final loc = items[i];
                    return ListTile(
                      key: Key('locality_${loc.id}'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: IconTile(loc.kind == 'city' ? Icons.location_city : Icons.holiday_village_outlined, size: 40),
                      title: Text(localized(context, loc.nameRu, loc.nameKy), style: const TextStyle(fontWeight: FontWeight.w600)),
                      onTap: () => Navigator.pop(context, loc),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
