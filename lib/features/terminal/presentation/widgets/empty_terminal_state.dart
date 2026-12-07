import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:flutter/material.dart';

class EmptyTerminalState extends StatelessWidget {
  const EmptyTerminalState({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ShapeAvatar(
              icon: Icons.terminal_rounded,
              shape: ExpressiveShapeKind.cookie6,
              size: 96,
            ),
            const SizedBox(height: 24),
            Text(
              context.l10n.terminalNoSessions,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.hostsPickMachine,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              label: Text(context.l10n.terminalBackToMachines),
            ),
          ],
        ),
      ),
    );
  }
}
