import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/features/local_shell/domain/local_shell_distro.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_controller.dart';
import 'package:flutter/material.dart';

class LocalShellSetupRequest {
  const LocalShellSetupRequest({required this.distroId, required this.name});

  final String distroId;
  final String name;
}

class LocalShellSetupPage extends StatefulWidget {
  const LocalShellSetupPage({required this.controller, super.key});

  final LocalShellController controller;

  @override
  State<LocalShellSetupPage> createState() => _LocalShellSetupPageState();
}

class _LocalShellSetupPageState extends State<LocalShellSetupPage> {
  late String _distroId;
  late final TextEditingController _nameController;
  bool _nameEdited = false;

  @override
  void initState() {
    super.initState();
    _distroId = widget.controller.catalog.first.id;
    _nameController = TextEditingController(text: _suggestedName(_distroId));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _suggestedName(String distroId) {
    final distro = widget.controller.distroById(distroId);
    if (distro == null) return '';
    final taken = widget.controller.instances
        .map((instance) => instance.name)
        .toSet();
    if (!taken.contains(distro.name)) return distro.name;
    var suffix = 2;
    while (taken.contains('${distro.name} $suffix')) {
      suffix += 1;
    }
    return '${distro.name} $suffix';
  }

  void _selectDistro(String distroId) {
    setState(() {
      _distroId = distroId;
      if (!_nameEdited) {
        _nameController.text = _suggestedName(distroId);
      }
    });
  }

  void _submit() {
    final name = _nameController.text.trim();
    Navigator.of(context).pop(
      LocalShellSetupRequest(
        distroId: _distroId,
        name: name.isEmpty ? _suggestedName(_distroId) : name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.controller.distroById(_distroId);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.localShellNew)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  context.l10n.localShellSetupTitle,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  context.l10n.localShellSetupBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              for (final (index, distro)
                  in widget.controller.catalog.indexed) ...[
                if (index > 0) const SizedBox(height: 2),
                _DistroOption(
                  distro: distro,
                  selected: distro.id == _distroId,
                  radius: expressiveGroupRadius(
                    index,
                    widget.controller.catalog.length,
                  ),
                  onTap: () => _selectDistro(distro.id),
                ),
              ],
              const SizedBox(height: 28),
              TextField(
                controller: _nameController,
                onChanged: (_) => _nameEdited = true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.l10n.labelName,
                  helperText: context.l10n.localShellNameHint,
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.download_rounded),
                label: Text(
                  selected == null
                      ? context.l10n.actionInstall
                      : context.l10n.localShellInstallWithSize(
                          formatLocalShellBytes(
                            selected.manifest.downloadSizeBytes,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.localShellInstallHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DistroOption extends StatelessWidget {
  const _DistroOption({
    required this.distro,
    required this.selected,
    required this.radius,
    required this.onTap,
  });

  final LocalShellDistro distro;
  final bool selected;
  final BorderRadius radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainer,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
          child: Row(
            children: [
              ShapeAvatar(
                icon: Icons.terminal_rounded,
                size: 44,
                shape: ExpressiveShapeKind.clover4,
                tone: selected ? ExpressiveTone.solid : ExpressiveTone.neutral,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      distro.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.localShellDownloadWithSize(
                        formatLocalShellBytes(
                          distro.manifest.downloadSizeBytes,
                        ),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: selected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: colorScheme.onPrimaryContainer,
                )
              else
                Icon(
                  Icons.radio_button_off_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String formatLocalShellBytes(int? bytes) {
  if (bytes == null || bytes <= 0) return 'unknown';
  const units = ['B', 'KB', 'MB', 'GB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final fixed = unit == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
  return '$fixed ${units[unit]}';
}
