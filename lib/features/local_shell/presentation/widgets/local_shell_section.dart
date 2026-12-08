import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/local_shell/domain/local_shell_instance.dart';
import 'package:conduit/features/local_shell/domain/local_shell_state.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_controller.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_setup_page.dart';
import 'package:flutter/material.dart';

class LocalShellSection extends StatelessWidget {
  const LocalShellSection({
    required this.controller,
    required this.activeInstanceIds,
    required this.onAdd,
    required this.onOpenInstance,
    required this.onManageInstance,
    super.key,
  });

  final LocalShellController controller;
  final Set<String> activeInstanceIds;
  final VoidCallback onAdd;
  final Future<void> Function(LocalShellInstance instance) onOpenInstance;
  final void Function(LocalShellInstance instance) onManageInstance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isUnsupported) return const SizedBox.shrink();
        final instances = controller.instances;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(
                showAdd: !controller.isChecking && instances.isNotEmpty,
                onAdd: onAdd,
              ),
              const SizedBox(height: 10),
              if (controller.isChecking)
                const _CheckingCard()
              else if (instances.isEmpty)
                _SetupPromptCard(onTap: onAdd)
              else
                for (final instance in instances) ...[
                  _InstanceCard(
                    instance: instance,
                    distroName:
                        controller.distroById(instance.distroId)?.name ??
                        instance.distroId,
                    state: controller.stateFor(instance.id),
                    active: activeInstanceIds.contains(instance.id),
                    onOpen: () => onOpenInstance(instance),
                    onManage: () => onManageInstance(instance),
                  ),
                  if (instance != instances.last) const SizedBox(height: 3),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.showAdd, required this.onAdd});

  final bool showAdd;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.labelDevice, style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(
                context.l10n.localShellHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (showAdd)
          IconButton.filledTonal(
            tooltip: context.l10n.localShellNew,
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
          ),
      ],
    );
  }
}

/// A quiet placeholder the size of a shell card while the device is probed,
/// so launch shows no spinner and nothing jumps when the real card lands.
class _CheckingCard extends StatelessWidget {
  const _CheckingCard();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bar = colorScheme.onSurface.withValues(alpha: 0.08);
    return Semantics(
      label: context.l10n.localShellChecking,
      child: ExcludeSemantics(
        child: _CardShell(
          highlighted: false,
          child: Row(
            children: [
              const Opacity(opacity: 0.5, child: _Avatar(ready: false)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SkeletonBar(width: 120, color: bar),
                    const SizedBox(height: 8),
                    _SkeletonBar(width: 180, color: bar),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 12,
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    );
  }
}

class _SetupPromptCard extends StatelessWidget {
  const _SetupPromptCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return _CardShell(
      onTap: onTap,
      highlighted: false,
      child: Row(
        children: [
          const _Avatar(ready: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.localShellSetUp,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.localShellSetupCaption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _InstanceCard extends StatelessWidget {
  const _InstanceCard({
    required this.instance,
    required this.distroName,
    required this.state,
    required this.active,
    required this.onOpen,
    required this.onManage,
  });

  final LocalShellInstance instance;
  final String distroName;
  final LocalShellState state;
  final bool active;
  final Future<void> Function() onOpen;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ready = state.isReady;
    return _CardShell(
      onTap: () {
        if (ready) {
          onOpen();
        } else if (!state.isBusy) {
          onManage();
        }
      },
      highlighted: ready && active,
      child: Row(
        children: [
          _Avatar(ready: ready),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  instance.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  _statusLine(context.l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: state.stage == LocalShellStage.failed
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _trailing(context),
        ],
      ),
    );
  }

  Widget _trailing(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    if (state.isBusy) {
      return SizedBox(
        width: 36,
        height: 36,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: state.progress,
            ),
          ),
        ),
      );
    }
    return IconButton(
      tooltip: context.l10n.actionManage,
      iconSize: 18,
      onPressed: onManage,
      icon: Icon(Icons.tune_rounded, color: colorScheme.onSurfaceVariant),
    );
  }

  String _statusLine(AppLocalizations l10n) {
    return switch (state.stage) {
      LocalShellStage.ready => l10n.localShellStatusReady(
        distroName,
        formatLocalShellBytes(state.diskUsageBytes),
      ),
      LocalShellStage.checking => l10n.localShellStatusChecking(distroName),
      LocalShellStage.notInstalled => l10n.localShellStatusIncomplete(
        distroName,
      ),
      LocalShellStage.downloading => l10n.localShellStatusDownloading(
        ((state.progress ?? 0) * 100).toStringAsFixed(0),
      ),
      LocalShellStage.extracting => l10n.localShellStatusUnpacking,
      LocalShellStage.configuring => l10n.localShellStatusConfiguring,
      LocalShellStage.failed =>
        state.error?.message ?? l10n.localShellStatusFailed,
      LocalShellStage.unsupported => l10n.localShellErrorUnavailable,
    };
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.highlighted,
    required this.child,
    this.onTap,
  });

  final bool highlighted;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: highlighted ? scheme.primaryContainer : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
          child: child,
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    return ShapeAvatar(
      icon: Icons.terminal_rounded,
      shape: ExpressiveShapeKind.clover4,
      tone: ready ? ExpressiveTone.tertiary : ExpressiveTone.neutral,
    );
  }
}
