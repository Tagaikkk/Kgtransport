import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../utils/format.dart';
import '../utils/phone.dart';
import 'theme.dart';
import 'tunduk.dart';
import 'widgets.dart';

// ------------------------------------------------------------------ заголовки

/// Красная «шапка» экрана: градиент, тюндюк-водяной знак и горы снизу.
class HeroHeader extends StatelessWidget {
  const HeroHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.child,
    this.gradient = AppColors.heroGradient,
    this.foreground = Colors.white,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? child;
  final Gradient gradient;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: Stack(children: [
          Positioned(
            right: -56,
            top: top - 40,
            child: Opacity(opacity: 0.16, child: Tunduk(size: 230, color: foreground, lattice: foreground.withValues(alpha: 0))),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 54,
            child: CustomPaint(painter: MountainsPainter(color: Colors.black.withValues(alpha: 0.08))),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 12, 12, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                const Spacer(),
                ...actions,
              ]),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: foreground, height: 1.1)),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(subtitle!, style: TextStyle(color: foreground.withValues(alpha: 0.85), fontSize: 15)),
              ],
              if (child != null) ...[const SizedBox(height: 18), Padding(padding: const EdgeInsets.only(right: 8), child: child!)],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Круглая полупрозрачная кнопка на красной шапке.
/// «Назад» в красной шапке — с подписью для TalkBack.
class HeaderBackButton extends StatelessWidget {
  const HeaderBackButton({super.key});

  @override
  Widget build(BuildContext context) => HeaderIconButton(
        icon: Icons.arrow_back,
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => Navigator.of(context).maybePop(),
      );
}

class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({super.key, required this.icon, required this.onPressed, this.tooltip, this.badge = 0, this.color = Colors.white});

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final int badge;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Badge(
        isLabelVisible: badge > 0,
        label: Text('$badge'),
        backgroundColor: AppColors.sun,
        textColor: AppColors.ink,
        child: Material(
          color: color.withValues(alpha: 0.16),
          shape: const CircleBorder(),
          child: IconButton(tooltip: tooltip, icon: Icon(icon, color: color), onPressed: onPressed),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.padding = const EdgeInsets.fromLTRB(4, 20, 4, 10)});

  final String title;
  final Widget? action;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ?action,
        ]),
      );
}

// --------------------------------------------------------------------- карточки

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.color, this.borderColor});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor ?? AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

enum Tone { ok, warn, bad, info, neutral, dark }

(Color, Color) toneColors(Tone t) => switch (t) {
      Tone.ok => (AppColors.greenSoft, AppColors.green),
      Tone.warn => (AppColors.orangeSoft, AppColors.orange),
      Tone.bad => (AppColors.redSoft, AppColors.redDeep),
      Tone.info => (AppColors.blueSoft, AppColors.blue),
      Tone.neutral => (const Color(0xFFEFEBE2), AppColors.ink2),
      Tone.dark => (AppColors.ink, Colors.white),
    };

/// Статус-«таблетка» с точкой.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.neutral, this.icon});

  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null)
          Icon(icon, size: 14, color: fg)
        else
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Иконка в цветном скруглённом квадрате.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.color = AppColors.red, this.background, this.size = 44});

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background ?? color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(size * 0.32)),
        child: Icon(icon, color: color, size: size * 0.52),
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.text, this.trailing, this.color});

  final IconData icon;
  final String text;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Icon(icon, size: 18, color: color ?? AppColors.ink3),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5))),
          ?trailing,
        ]),
      );
}

/// «Откуда → Куда» с вертикальной линией между точками.
class RouteLine extends StatelessWidget {
  const RouteLine({super.key, required this.from, required this.to, this.fromNote, this.toNote, this.dense = false});

  final String from;
  final String to;
  final String? fromNote;
  final String? toNote;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: dense ? 15 : 16.5, fontWeight: FontWeight.w700);
    Widget point(Color c, String title, String? note) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c, width: 3), color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: style, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (note != null) Text(note, style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
            ]),
          ),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      point(AppColors.red, from, fromNote),
      Padding(
        padding: const EdgeInsets.only(left: 5),
        child: Container(width: 2, height: dense ? 10 : 14, color: AppColors.line),
      ),
      point(AppColors.ink, to, toNote),
    ]);
  }
}

class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, required this.value, required this.count});

  final double? value;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (value == null || count == 0) {
      return Text(AppLocalizations.of(context).newcomer, style: const TextStyle(color: AppColors.ink3, fontSize: 13));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star_rounded, color: AppColors.sun, size: 18),
      const SizedBox(width: 2),
      Text(rating(value!), style: const TextStyle(fontWeight: FontWeight.w700)),
      Text(' ($count)', style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 44, this.color = AppColors.ink});

  final String? name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final letter = (name == null || name!.trim().isEmpty) ? '?' : name!.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(letter, style: TextStyle(color: color == AppColors.sun ? AppColors.ink : Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.4)),
    );
  }
}

/// Человек в сделке: имя, рейтинг, подпись и кнопка звонка, если телефон открыт.
class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.name, this.rating, this.ratingCount = 0, this.subtitle, this.phone, this.avatarColor = AppColors.ink});

  final String? name;
  final double? rating;
  final int ratingCount;
  final String? subtitle;
  final String? phone;
  final Color avatarColor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(children: [
      Avatar(name: name, color: avatarColor),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name ?? l.noName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 2),
          RatingBadge(value: rating, count: ratingCount),
          if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
          if (phone != null) Text(formatKgPhone(phone!), style: const TextStyle(color: AppColors.green, fontSize: 13.5, fontWeight: FontWeight.w700)),
        ]),
      ),
      if (phone != null) CallButton(phone: phone!),
    ]);
  }
}

class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: IconButton.filled(
          tooltip: '${AppLocalizations.of(context).call} ${formatKgPhone(phone)}',
          style: IconButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, fixedSize: const Size(48, 48)),
          onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
          icon: const Icon(Icons.call_rounded, size: 22),
        ),
      );
}

class PriceTag extends StatelessWidget {
  const PriceTag(this.amount, {super.key, this.caption, this.color = AppColors.ink, this.size = 22});

  final int amount;
  final String? caption;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
        Text(som(amount), style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5)),
        if (caption != null) Text(caption!, style: const TextStyle(color: AppColors.ink3, fontSize: 12)),
      ]);
}

/// Шаги сделки: пройденные — красные, текущий — с обводкой.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < current ? AppColors.red : Colors.white,
                border: Border.all(color: i <= current ? AppColors.red : AppColors.line, width: 2.5),
              ),
              child: i < current ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
            if (i < steps.length - 1) Container(width: 2.5, height: 22, color: i < current ? AppColors.red : AppColors.line),
          ]),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(steps[i],
                style: TextStyle(
                  fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                  color: i <= current ? AppColors.ink : AppColors.ink3,
                  fontSize: 15,
                )),
          ),
        ]),
    ]);
  }
}

// ------------------------------------------------------------- состояния списков

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action, this.color = AppColors.red});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(alignment: Alignment.center, children: [
            Opacity(opacity: 0.25, child: Tunduk(size: 104, color: color == AppColors.sun ? AppColors.orange : color, lattice: Colors.transparent)),
            IconTile(icon, color: color == AppColors.sun ? AppColors.ink : color, background: Colors.white, size: 56),
          ]),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.ink2)),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      );
}

/// Загрузка / ошибка с «Повторить» / данные.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, required this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) return ErrorView(error: value.error!, onRetry: onRetry);
    return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
  }
}

/// Кнопка с асинхронным действием: крутилка на время запроса, ошибка — снекбаром.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.icon, this.style, this.outlined = false, this.enabled = true});

  final String label;
  final Future<void> Function() onPressed;
  final IconData? icon;
  final ButtonStyle? style;
  final bool outlined;
  final bool enabled;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.enabled && !_busy ? _run : null;
    final child = _busy
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
        : Text(widget.label);
    if (widget.outlined) {
      return widget.icon == null
          ? OutlinedButton(style: widget.style, onPressed: onPressed, child: child)
          : OutlinedButton.icon(style: widget.style, onPressed: onPressed, icon: Icon(widget.icon), label: child);
    }
    return widget.icon == null
        ? FilledButton(style: widget.style, onPressed: onPressed, child: child)
        : FilledButton.icon(style: widget.style, onPressed: onPressed, icon: Icon(widget.icon), label: child);
  }
}

// ----------------------------------------------------------------------- диалоги

Future<bool> confirmDialog(BuildContext context, {required String title, String? message, required String confirm, bool danger = false}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.back)),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.ink, minimumSize: const Size(0, 44)) : FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Короткий текст (причина отказа и т. п.). null — пользователь закрыл диалог.
Future<String?> promptText(BuildContext context, {required String title, required String label, required String confirm, bool required = false}) {
  final l = AppLocalizations.of(context);
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: const Key('promptField'),
          controller: ctrl,
          autofocus: true,
          maxLength: 200,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.back)),
          FilledButton(
            key: const Key('promptOk'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: required && ctrl.text.trim().length < 3 ? null : () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(confirm),
          ),
        ],
      ),
    ),
  );
}

void showToast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

/// Числовое поле «− 2 +» для мест, часов, грузчиков.
class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.value, required this.onChanged, this.min = 0, this.max = 99, this.step = 1, this.label});

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final int step;
  final String? label;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, int? next, String k) => Material(
          color: next == null ? const Color(0xFFF1EEE6) : AppColors.ink,
          shape: const CircleBorder(),
          child: IconButton(
            key: Key('${label ?? 'stepper'}_$k'),
            visualDensity: VisualDensity.compact,
            onPressed: next == null ? null : () => onChanged(next),
            icon: Icon(icon, size: 18, color: next == null ? AppColors.ink3 : Colors.white),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.remove, value - step >= min ? value - step : null, 'minus'),
      SizedBox(width: 40, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
      btn(Icons.add, value + step <= max ? value + step : null, 'plus'),
    ]);
  }
}
