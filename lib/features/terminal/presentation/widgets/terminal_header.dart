import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:flutter/material.dart';

class TerminalHeader extends StatelessWidget {
  const TerminalHeader({
    required this.session,
    required this.palette,
    required this.brightness,
    required this.onBack,
    required this.onReconnect,
    this.onEditKeys,
    super.key,
  });

  final TerminalSessionController session;
  final AppPalette palette;
  final Brightness brightness;
  final VoidCallback onBack;
  final VoidCallback onReconnect;

  /// Opens the key row editor; null hides the button.
  final VoidCallback? onEditKeys;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 12, 4),
        child: Row(
          children: [
            IconButton(
              tooltip: context.l10n.labelMachines,
              color: scheme.onSurface,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: onBack,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    session.host.endpoint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // One tonal toolbar for the header actions, like the home
            // screen's Lock and Settings pill.
            DecoratedBox(
              decoration: ShapeDecoration(
                color: scheme.surfaceContainerHigh,
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEditKeys != null)
                      IconButton(
                        tooltip: context.l10n.appearanceEditKeys,
                        color: scheme.onSurface,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.keyboard_alt_outlined, size: 22),
                        onPressed: onEditKeys,
                      ),
                    IconButton(
                      tooltip: context.l10n.actionReconnect,
                      color: scheme.onSurface,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.refresh_rounded, size: 22),
                      onPressed: onReconnect,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
