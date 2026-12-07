import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:flutter/material.dart';

class HostFormHeader extends StatelessWidget {
  const HostFormHeader({required this.title, required this.onBack, super.key});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            tooltip: context.l10n.actionBack,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ],
      ),
    );
  }
}

/// A form section in the M3 Expressive settings style: a header with a
/// shaped icon, then each of [children] on its own tonal surface, stacked as
/// one group (large outer corners, small inner ones, 2dp gaps).
///
/// Children are group items: wrap form fields in [HostFormFields] so they get
/// padding, and pass [SwitchListTile]s directly.
class HostFormSectionCard extends StatelessWidget {
  const HostFormSectionCard({
    required this.icon,
    required this.title,
    required this.caption,
    required this.children,
    super.key,
  });

  final IconData icon;
  final String title;
  final String caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Row(
            children: [
              ShapeAvatar(icon: icon, size: 40, tone: ExpressiveTone.secondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleLarge),
                    Text(
                      caption,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ExpressiveGroup(children: children),
      ],
    );
  }
}

/// Form fields stacked inside one item of a [HostFormSectionCard].
class HostFormFields extends StatelessWidget {
  const HostFormFields({
    required this.children,
    super.key,
    this.spacing = 12,
    this.padding = const EdgeInsets.all(16),
  });

  final List<Widget> children;
  final double spacing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: children,
      ),
    );
  }
}

/// A flat tonal note (no outline) for hints and errors inside the form.
class HostFormNotice extends StatelessWidget {
  const HostFormNotice({
    required this.icon,
    required this.message,
    super.key,
    this.tone = ExpressiveTone.secondary,
    this.leading,
  });

  final IconData icon;
  final String message;
  final ExpressiveTone tone;

  /// Replaces the icon, e.g. with a progress indicator.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = tone.onContainer(colorScheme);
    return Material(
      color: tone.container(colorScheme),
      borderRadius: BorderRadius.circular(ExpressiveRadii.large),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            leading ?? Icon(icon, size: 20, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
