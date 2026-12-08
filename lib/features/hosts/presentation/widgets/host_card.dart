import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:flutter/material.dart';

enum HostAction {
  newTab,
  files,
  edit,
  duplicate,
  copyAddress,
  addToHomeScreen,
  delete,
}

class HostCard extends StatelessWidget {
  const HostCard({
    required this.host,
    required this.active,
    required this.selectedTag,
    required this.onConnect,
    required this.onAction,
    required this.onTagTap,
    this.dragHandle,
    this.radius,
    this.canAddToHomeScreen = false,
    super.key,
  });

  /// Offers pinning a home screen shortcut to this machine (#163).
  final bool canAddToHomeScreen;
  final SavedHost host;
  final bool active;
  final String? selectedTag;
  final VoidCallback onConnect;
  final ValueChanged<HostAction> onAction;
  final ValueChanged<String> onTagTap;
  final Widget? dragHandle;

  /// Corners for this card's place in the list; a lone card by default.
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authIcon = switch (host.authMethod) {
      SshAuthMethod.password => Icons.password_rounded,
      SshAuthMethod.privateKey => Icons.vpn_key_outlined,
      SshAuthMethod.hardwareKey => Icons.usb_rounded,
      SshAuthMethod.external => Icons.link_rounded,
    };

    return Material(
      color: active
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainer,
      borderRadius: radius ?? BorderRadius.circular(ExpressiveRadii.groupOuter),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onConnect,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShapeAvatar(
                icon: Icons.dns_rounded,
                shape: active
                    ? ExpressiveShapeKind.softBurst
                    : ExpressiveShapeKind.cookie9,
                tone: active ? ExpressiveTone.solid : ExpressiveTone.neutral,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      host.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: active
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      host.endpoint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: 'monospace',
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        TonalPill(
                          icon: authIcon,
                          label: _authLabel(context.l10n, host),
                          tone: active
                              ? ExpressiveTone.primary
                              : ExpressiveTone.neutral,
                        ),
                        if (host.sftpOnly)
                          TonalPill(
                            icon: Icons.folder_open_outlined,
                            label: context.l10n.hostFormSftpOnly,
                            tone: ExpressiveTone.tertiary,
                          ),
                        if (host.portForwards.isNotEmpty && !host.sftpOnly)
                          TonalPill(
                            icon: Icons.swap_horiz_rounded,
                            label: host.portForwards
                                .map((forward) => forward.label)
                                .join(' · '),
                            tone: ExpressiveTone.secondary,
                          ),
                        for (final tag in host.tags)
                          TonalPill(
                            icon: Icons.tag_rounded,
                            label: tag,
                            tone: ExpressiveTone.secondary,
                            selected: selectedTag == tag,
                            onTap: () => onTagTap(tag),
                          ),
                        if (host.lastConnectedAt != null)
                          TonalPill(
                            icon: Icons.history_rounded,
                            label: _lastConnectedLabel(
                              context.l10n,
                              host.lastConnectedAt!,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (dragHandle != null)
                SizedBox(
                  height: 48,
                  child: Center(
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: colorScheme.onSurfaceVariant,
                        size: 22,
                      ),
                      child: dragHandle!,
                    ),
                  ),
                ),
              SizedBox(
                width: 44,
                height: 48,
                child: PopupMenuButton<HostAction>(
                  tooltip: context.l10n.hostCardOptions,
                  padding: EdgeInsets.zero,
                  iconSize: 22,
                  onSelected: onAction,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  itemBuilder: (context) => [
                    // A second session to a machine that is already open.
                    if (active && !host.sftpOnly)
                      PopupMenuItem(
                        value: HostAction.newTab,
                        child: ListTile(
                          leading: const Icon(Icons.add_box_outlined),
                          title: Text(context.l10n.hostCardNewTab),
                          contentPadding: EdgeInsets.zero,
                          minLeadingWidth: 24,
                        ),
                      ),
                    PopupMenuItem(
                      value: HostAction.files,
                      child: ListTile(
                        leading: const Icon(Icons.folder_open_outlined),
                        title: Text(context.l10n.labelFiles),
                        contentPadding: EdgeInsets.zero,
                        minLeadingWidth: 24,
                      ),
                    ),
                    PopupMenuItem(
                      value: HostAction.edit,
                      child: ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: Text(context.l10n.actionEdit),
                        contentPadding: EdgeInsets.zero,
                        minLeadingWidth: 24,
                      ),
                    ),
                    PopupMenuItem(
                      value: HostAction.duplicate,
                      child: ListTile(
                        leading: const Icon(Icons.copy_rounded),
                        title: Text(context.l10n.hostCardDuplicate),
                        contentPadding: EdgeInsets.zero,
                        minLeadingWidth: 24,
                      ),
                    ),
                    PopupMenuItem(
                      value: HostAction.copyAddress,
                      child: ListTile(
                        leading: const Icon(Icons.content_copy_rounded),
                        title: Text(context.l10n.hostCardCopyAddress),
                        contentPadding: EdgeInsets.zero,
                        minLeadingWidth: 24,
                      ),
                    ),
                    if (canAddToHomeScreen)
                      PopupMenuItem(
                        value: HostAction.addToHomeScreen,
                        child: ListTile(
                          leading: const Icon(Icons.add_to_home_screen_rounded),
                          title: Text(context.l10n.hostCardAddToHomeScreen),
                          contentPadding: EdgeInsets.zero,
                          minLeadingWidth: 24,
                        ),
                      ),
                    PopupMenuItem(
                      value: HostAction.delete,
                      child: ListTile(
                        leading: const Icon(Icons.delete_outline_rounded),
                        title: Text(context.l10n.actionDelete),
                        contentPadding: EdgeInsets.zero,
                        minLeadingWidth: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _authLabel(AppLocalizations l10n, SavedHost host) =>
      switch (host.authMethod) {
        SshAuthMethod.password => l10n.labelPassword,
        SshAuthMethod.privateKey => l10n.hostFormPrivateKey,
        SshAuthMethod.hardwareKey =>
          host.effectiveHardwareKeys.length + host.keyIds.length > 1
              ? l10n.hardwareKeysCount(
                  host.effectiveHardwareKeys.length + host.keyIds.length,
                )
              : l10n.authHardwareKey,
        SshAuthMethod.external => l10n.authExternal,
      };

  String _lastConnectedLabel(AppLocalizations l10n, DateTime last) {
    final diff = DateTime.now().difference(last);
    if (diff.inMinutes < 1) return l10n.hostCardJustNow;
    if (diff.inHours < 1) return l10n.hostCardMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l10n.hostCardHoursAgo(diff.inHours);
    if (diff.inDays < 30) return l10n.hostCardDaysAgo(diff.inDays);
    return l10n.hostCardMonthsAgo((diff.inDays / 30).floor());
  }
}
