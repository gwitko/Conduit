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
    required this.tabs,
    this.onEditKeys,
    super.key,
  });

  final TerminalSessionController session;
  final AppPalette palette;
  final Brightness brightness;
  final VoidCallback onBack;
  final VoidCallback onReconnect;

  /// The open sessions, where a title would be: the active tab names the
  /// session, so the header needs no title row of its own.
  final Widget tabs;

  /// Opens the key row editor; null hides the button.
  final VoidCallback? onEditKeys;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 4, 0),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              IconButton(
                tooltip: context.l10n.labelMachines,
                color: scheme.onSurface,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: onBack,
              ),
              Expanded(child: tabs),
              // Plain icons, no pill: the header is one 48dp row so the
              // terminal gets the height.
              if (onEditKeys != null)
                IconButton(
                  tooltip: context.l10n.appearanceEditKeys,
                  color: scheme.onSurfaceVariant,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.keyboard_alt_outlined),
                  onPressed: onEditKeys,
                ),
              IconButton(
                tooltip: context.l10n.actionReconnect,
                color: scheme.onSurfaceVariant,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: onReconnect,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
