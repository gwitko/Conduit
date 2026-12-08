import 'package:conduit/core/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// The M3 extended FAB for adding a machine, coloured by the theme.
///
/// Collapses to its icon while the list scrolls down and extends again on
/// the way back up, as M3 Expressive FABs do, so it hides less of the list.
class ConnectionFab extends StatelessWidget {
  const ConnectionFab({required this.onTap, this.extended = true, super.key});

  final VoidCallback onTap;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.hostFormNewTitle;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: extended ? 1 : 0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        return FloatingActionButton.extended(
          onPressed: onTap,
          tooltip: label,
          extendedPadding: EdgeInsetsDirectional.only(
            start: 16 + 4 * t,
            end: 16 + 4 * t,
          ),
          extendedIconLabelSpacing: 12 * t,
          icon: const Icon(Icons.add_rounded, size: 26),
          label: ClipRect(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: t,
              child: Opacity(opacity: t, child: Text(label)),
            ),
          ),
        );
      },
    );
  }
}
