import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/notifications_repository_impl.dart';

/// Оценка после завершённой сделки. true — отзыв отправлен.
Future<bool> showReviewSheet(BuildContext context, {required ServiceModule module, required String entityId, required String whom}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReviewSheet(module: module, entityId: entityId, whom: whom),
  );
  if (sent == true && context.mounted) showToast(context, AppLocalizations.of(context).reviewThanks);
  return sent ?? false;
}

class _ReviewSheet extends ConsumerStatefulWidget {
  const _ReviewSheet({required this.module, required this.entityId, required this.whom});

  final ServiceModule module;
  final String entityId;
  final String whom;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  int _rating = 5;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.rateTitle(widget.whom), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 5; i++)
            IconButton(
              key: Key('star_$i'),
              iconSize: 44,
              onPressed: () => setState(() => _rating = i),
              icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded, color: i <= _rating ? AppColors.sun : AppColors.ink3),
            ),
        ]),
        const SizedBox(height: 12),
        TextField(controller: _comment, maxLength: 500, maxLines: 3, minLines: 2, decoration: InputDecoration(labelText: l.reviewComment)),
        const SizedBox(height: 8),
        BusyButton(
          label: l.send,
          onPressed: () async {
            final text = _comment.text.trim();
            await ref.read(reviewsRepositoryProvider).leave(
                  module: widget.module,
                  entityId: widget.entityId,
                  rating: _rating,
                  comment: text.isEmpty ? null : text,
                );
            if (context.mounted) Navigator.pop(context, true);
          },
        ),
      ]),
    );
  }
}
