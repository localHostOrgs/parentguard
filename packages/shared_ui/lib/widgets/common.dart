import 'package:flutter/material.dart';
import 'package:shared_ui/models/app_limit.dart';
import 'package:shared_ui/theme/app_theme.dart';
// ---------------------------------------------------------------------------
// Formatting helpers
// ---------------------------------------------------------------------------

/// 135 -> "2h 15m", 25 -> "25 min"
String fmtMinutes(int m) {
  if (m < 60) return '$m min';
  final h = m ~/ 60;
  final r = m % 60;
  return r == 0 ? '${h}h' : '${h}h ${r}m';
}

/// 24-hour clock, e.g. "06:30"
String fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String fmtClock(DateTime d) => fmtTime(TimeOfDay.fromDateTime(d));

// ---------------------------------------------------------------------------
// Layout
// ---------------------------------------------------------------------------

/// Scrolling page with comfortable side padding. Capped in width so the
/// prototype also looks fine in a browser window or on a tablet.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Rounded white card used everywhere (the "rounded cards" from the proposal).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.card,
    this.borderColor = AppColors.line,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Small uppercase label, like "SCREEN TIME" in the mockups.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    required this.icon,
    this.color = AppColors.tealDark,
    this.background = AppColors.tealTint,
  });

  final String text;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress bar that turns amber near the limit and red when it is reached.
class UsageBar extends StatelessWidget {
  const UsageBar({super.key, required this.limit});

  final AppLimit limit;

  Color get _color {
    if (limit.reached) return AppColors.danger;
    if (limit.nearly) return AppColors.amberBar;
    return AppColors.teal;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${limit.category}: ${limit.usedMin} of ${limit.dailyLimitMin} minutes used',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: limit.fraction,
          minHeight: 10,
          backgroundColor: AppColors.line,
          color: _color,
        ),
      ),
    );
  }
}

/// The always-visible "screen is being shared" indicator. Used on BOTH sides
/// so the parent and the child both see exactly the same truth.
class LiveShareBanner extends StatelessWidget {
  const LiveShareBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.dangerTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.danger),
        ),
        child: Row(
          children: [
            const Icon(Icons.fiber_manual_record,
                color: AppColors.danger, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
            ),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: icon == null
          ? FilledButton(onPressed: onPressed, child: Text(label))
          : FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
            ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: icon == null
          ? OutlinedButton(onPressed: onPressed, child: Text(label))
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
            ),
    );
  }
}

/// A line with a leading icon, used for "what this means" lists.
class IconLine extends StatelessWidget {
  const IconLine({
    super.key,
    required this.icon,
    required this.text,
    this.color = AppColors.tealDark,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.3))),
        ],
      ),
    );
  }
}

/// Demo-only: jump back to the launcher to switch between parent and child.
class SwitchAppButton extends StatelessWidget {
  const SwitchAppButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Demo: switch between parent and child app',
      icon: const Icon(Icons.swap_horiz),
      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
  }
}
