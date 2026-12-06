import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../network/api_exception.dart';

enum VerificationStatus {
  draft,
  pending,
  approved,
  rejected;

  static VerificationStatus parse(String? v) => values.firstWhere((s) => s.name == v, orElse: () => draft);

  bool get isEditable => this == draft || this == rejected;
}

/// Текст ошибки для пользователя: сообщение сервера (уже на нужном языке) или локальное.
String errorText(BuildContext context, Object error) {
  final l = AppLocalizations.of(context);
  if (error is ApiException) {
    if (error.isNetwork) return l.networkError;
    return error.message ?? l.unknownError;
  }
  return l.unknownError;
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (label, color, icon) = switch (status) {
      VerificationStatus.draft => (l.statusDraft, Colors.grey, Icons.edit_note),
      VerificationStatus.pending => (l.statusPending, Colors.orange, Icons.hourglass_top),
      VerificationStatus.approved => (l.statusApproved, Colors.green, Icons.verified),
      VerificationStatus.rejected => (l.statusRejected, Colors.red, Icons.error_outline),
    };
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.4)),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off, size: 48),
          const SizedBox(height: 12),
          Text(errorText(context, error), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.tonal(onPressed: onRetry, child: Text(AppLocalizations.of(context).retry)),
        ]),
      ),
    );
  }
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorText(context, error))));
}
