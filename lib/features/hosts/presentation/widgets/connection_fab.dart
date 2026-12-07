import 'package:conduit/core/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// The M3 extended FAB for adding a machine, coloured by the theme.
class ConnectionFab extends StatelessWidget {
  const ConnectionFab({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onTap,
      icon: const Icon(Icons.add_rounded, size: 26),
      label: Text(context.l10n.hostFormNewTitle),
    );
  }
}
