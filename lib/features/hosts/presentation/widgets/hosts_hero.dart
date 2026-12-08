import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_search_field.dart';
import 'package:flutter/material.dart';

class HostsHero extends StatelessWidget {
  const HostsHero({
    required this.activeSessionCount,
    required this.onSettings,
    required this.onLock,
    required this.onOpenSessions,
    required this.searchController,
    required this.onSearchChanged,
    required this.searchHasContent,
    required this.onSearchClear,
    super.key,
  });

  final int activeSessionCount;
  final VoidCallback onSettings;
  final VoidCallback onLock;
  final VoidCallback? onOpenSessions;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final bool searchHasContent;
  final VoidCallback onSearchClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // No title bar: the search pill is the top bar and carries the
          // app's two actions at its end.
          HostSearchField(
            controller: searchController,
            onChanged: onSearchChanged,
            hasContent: searchHasContent,
            onClear: onSearchClear,
            trailing: [
              _ToolbarButton(
                tooltip: l10n.hostsLock,
                icon: Icons.lock_outline_rounded,
                onPressed: onLock,
              ),
              _ToolbarButton(
                tooltip: l10n.settingsTitle,
                icon: Icons.settings_outlined,
                onPressed: onSettings,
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
