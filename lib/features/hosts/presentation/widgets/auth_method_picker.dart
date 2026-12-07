import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_form_chrome.dart';
import 'package:flutter/material.dart';

class AuthMethodPicker extends StatelessWidget {
  const AuthMethodPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final SshAuthMethod value;
  final ValueChanged<SshAuthMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        _AuthMethodTile(
          value: SshAuthMethod.password,
          groupValue: value,
          icon: Icons.password_rounded,
          title: context.l10n.labelPassword,
          subtitle: context.l10n.authPasswordHint,
          onChanged: onChanged,
        ),
        _AuthMethodTile(
          value: SshAuthMethod.privateKey,
          groupValue: value,
          icon: Icons.vpn_key_rounded,
          title: context.l10n.hostFormPrivateKey,
          subtitle: context.l10n.authPrivateKeyHint,
          onChanged: onChanged,
        ),
        _AuthMethodTile(
          value: SshAuthMethod.hardwareKey,
          groupValue: value,
          icon: Icons.usb_rounded,
          title: context.l10n.authHardwareKey,
          subtitle: context.l10n.authHardwareKeyHint,
          onChanged: onChanged,
        ),
        _AuthMethodTile(
          value: SshAuthMethod.external,
          groupValue: value,
          icon: Icons.link_rounded,
          title: context.l10n.authExternal,
          subtitle: context.l10n.authExternalBody,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _AuthMethodTile extends StatelessWidget {
  const _AuthMethodTile({
    required this.value,
    required this.groupValue,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  final SshAuthMethod value;
  final SshAuthMethod groupValue;
  final IconData icon;
  final String title;
  final String subtitle;
  final ValueChanged<SshAuthMethod> onChanged;

  bool get _selected => value == groupValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = _selected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    return Semantics(
      selected: _selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: _selected ? colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(ExpressiveRadii.large),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(value),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
            child: Row(
              children: [
                ShapeAvatar(
                  icon: icon,
                  size: 40,
                  shape: ExpressiveShapeKind.cookie6,
                  tone: _selected
                      ? ExpressiveTone.solid
                      : ExpressiveTone.neutral,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _selected
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: _selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey(true),
                          color: colorScheme.primary,
                        )
                      : const SizedBox.square(
                          key: ValueKey(false),
                          dimension: 24,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthExplainer extends StatelessWidget {
  const AuthExplainer({required this.method, super.key});

  final SshAuthMethod method;

  @override
  Widget build(BuildContext context) {
    final hardwareKey = method == SshAuthMethod.hardwareKey;
    final external = method == SshAuthMethod.external;
    return HostFormNotice(
      icon: external
          ? Icons.link_rounded
          : hardwareKey
          ? Icons.usb_rounded
          : Icons.vpn_key_outlined,
      message: hardwareKey
          ? context.l10n.authHardwareKeyDetail
          : external
          ? context.l10n.authExternalHint
          : context.l10n.hostFormPrivateKeyHint,
    );
  }
}
