import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:flutter/material.dart';

/// Open sessions as a row of M3 Expressive pill tabs: the active session is a
/// tonal primary pill, the others sit on a neutral tonal surface.
class SessionTabs extends StatelessWidget {
  const SessionTabs({
    required this.workspace,
    required this.activeSession,
    required this.palette,
    required this.brightness,
    required this.onChanged,
    super.key,
  });

  final TerminalWorkspaceController workspace;
  final TerminalSessionController activeSession;
  final AppPalette palette;
  final Brightness brightness;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ShaderMask(
        // Fade the ends so tabs scrolled past the edge read as more.
        shaderCallback: (bounds) => const LinearGradient(
          colors: [
            Color(0x00000000),
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0x00000000),
          ],
          stops: [0, 0.03, 0.95, 1],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          itemCount: workspace.sessions.length,
          separatorBuilder: (context, index) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            final session = workspace.sessions[index];
            final selected = session == activeSession;
            // Number repeat tabs to the same machine: "web", "web 2".
            final repeat = workspace.sessions
                .take(index)
                .where((other) => other.host.id == session.host.id)
                .length;
            return _SessionTab(
              key: ValueKey(session),
              session: session,
              title: repeat == 0
                  ? session.title
                  : '${session.title} ${repeat + 1}',
              selected: selected,
              onTap: () {
                workspace.activate(session);
                onChanged();
              },
              onClose: () async {
                await workspace.close(session);
                onChanged();
                if (!context.mounted) return;
                if (!workspace.hasSessions &&
                    (ModalRoute.of(context)?.isCurrent ?? false)) {
                  Navigator.of(context).pop();
                }
              },
            );
          },
        ),
      ),
    );
  }
}

class _SessionTab extends StatelessWidget {
  const _SessionTab({
    required this.session,
    required this.title,
    required this.selected,
    required this.onTap,
    required this.onClose,
    super.key,
  });

  final TerminalSessionController session;
  final String title;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = selected
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;
    final foreground = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;

    // The active tab is a full pill; inactive ones are softer rounded
    // rectangles, so selection reads through shape as well as colour.
    final tab = Material(
      color: background,
      borderRadius: BorderRadius.circular(selected ? 20 : 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        // Tabs hug their title, up to a cap, instead of a fixed width.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusDot(status: session.status),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? foreground : scheme.onSurface,
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: 30,
                  child: IconButton(
                    tooltip: context.l10n.actionClose,
                    iconSize: 16,
                    padding: EdgeInsets.zero,
                    color: foreground,
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // The endpoint used to be a header subtitle; it is a long press away.
    return Tooltip(
      message: session.host.endpoint,
      triggerMode: TooltipTriggerMode.longPress,
      child: tab,
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});

  final TerminalConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      TerminalConnectionStatus.connected => scheme.tertiary,
      TerminalConnectionStatus.connecting => scheme.secondary,
      TerminalConnectionStatus.failed => scheme.error,
      TerminalConnectionStatus.idle ||
      TerminalConnectionStatus.disconnected => scheme.outline,
    };
    return SizedBox.square(
      dimension: 8,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
