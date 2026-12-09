import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:flutter/material.dart';

/// Back to the open sessions; shown only while some are open.
class ResumeSessionsCard extends StatelessWidget {
  const ResumeSessionsCard({
    required this.activeSessionCount,
    required this.onOpenSessions,
    super.key,
  });

  final int activeSessionCount;
  final VoidCallback? onOpenSessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenSessions,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          child: Row(
            children: [
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.12),
                  shape: const ExpressiveShape(ExpressiveShapeKind.cookie6),
                ),
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(
                    Icons.terminal_rounded,
                    size: 22,
                    color: scheme.onPrimaryContainer,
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
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      l10n.hostsActiveSessionCount(activeSessionCount),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: scheme.onPrimaryContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
