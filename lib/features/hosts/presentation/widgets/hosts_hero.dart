import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:flutter/material.dart';

class HostsHero extends StatelessWidget {
  const HostsHero({
    required this.hostCount,
    required this.activeSessionCount,
    required this.onLanguage,
    required this.onAppearance,
    required this.onTrustedKeys,
    required this.onLock,
    required this.onAbout,
    this.onKeys,
    required this.onOpenSessions,
    super.key,
  });

  final int hostCount;
  final int activeSessionCount;
  final VoidCallback onLanguage;
  final VoidCallback onAppearance;
  final VoidCallback onTrustedKeys;
  final VoidCallback onLock;
  final VoidCallback onAbout;

  /// Opens the keychain (#158); null hides the button.
  final VoidCallback? onKeys;
  final VoidCallback? onOpenSessions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _StatsPill(
                      hostCount: hostCount,
                      activeSessionCount: activeSessionCount,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // M3 Expressive toolbar: the actions share one tonal pill.
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ToolbarButton(
                        tooltip: l10n.languageTitle,
                        icon: Icons.translate_rounded,
                        onPressed: onLanguage,
                      ),
                      _ToolbarButton(
                        tooltip: l10n.hostsTrustedKeys,
                        icon: Icons.shield_outlined,
                        onPressed: onTrustedKeys,
                      ),
                      if (onKeys != null)
                        _ToolbarButton(
                          tooltip: l10n.keysTitle,
                          icon: Icons.key_rounded,
                          onPressed: onKeys!,
                        ),
                      _ToolbarButton(
                        tooltip: l10n.appearanceTitle,
                        icon: Icons.palette_outlined,
                        onPressed: onAppearance,
                      ),
                      _ToolbarButton(
                        tooltip: l10n.hostsLock,
                        icon: Icons.lock_outline_rounded,
                        onPressed: onLock,
                      ),
                      _ToolbarButton(
                        tooltip: l10n.aboutTitle,
                        icon: Icons.info_outline_rounded,
                        onPressed: onAbout,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (activeSessionCount > 0) ...[
            const SizedBox(height: 12),
            _ResumeBanner(
              activeSessionCount: activeSessionCount,
              onOpenSessions: onOpenSessions,
            ),
          ],
        ],
      ),
    );
  }
}

/// The saved and live counts in one tonal pill, sized like the toolbar.
class _StatsPill extends StatelessWidget {
  const _StatsPill({required this.hostCount, required this.activeSessionCount});

  final int hostCount;
  final int activeSessionCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final live = activeSessionCount > 0;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHigh,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Count(
              label: l10n.hostsStatSaved,
              value: hostCount,
              icon: Icons.dns_rounded,
              background: Colors.transparent,
              foreground: scheme.onSurface,
            ),
            const SizedBox(width: 2),
            _Count(
              label: l10n.hostsStatLiveSessions,
              value: activeSessionCount,
              icon: Icons.bolt_rounded,
              background: live ? scheme.primary : Colors.transparent,
              foreground: live ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({
    required this.label,
    required this.value,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: ShapeDecoration(
            color: background,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: foreground),
              const SizedBox(width: 6),
              Text(
                '$value',
                style: theme.textTheme.titleMedium?.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeBanner extends StatelessWidget {
  const _ResumeBanner({
    required this.activeSessionCount,
    required this.onOpenSessions,
  });

  final int activeSessionCount;
  final VoidCallback? onOpenSessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return Material(
      color: scheme.primary,
      borderRadius: BorderRadius.circular(ExpressiveRadii.extraLarge),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenSessions,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
          child: Row(
            children: [
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: scheme.onPrimary.withValues(alpha: 0.16),
                  shape: const ExpressiveShape(ExpressiveShapeKind.cookie6),
                ),
                child: SizedBox.square(
                  dimension: 48,
                  child: Icon(
                    Icons.terminal_rounded,
                    size: 24,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.hostsResumeSessions,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.onPrimary,
                      ),
                    ),
                    Text(
                      l10n.hostsActiveSessionCount(activeSessionCount),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onPrimary.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: scheme.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      color: Theme.of(context).colorScheme.onSurface,
      visualDensity: VisualDensity.compact,
    );
  }
}
