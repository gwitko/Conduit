import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/support_link.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/core/theme/app_theme.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:conduit/features/backup/presentation/backup_sheet.dart';
import 'package:conduit/features/snippets/presentation/snippet_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> showThemeSheet({
  required BuildContext context,
  required ThemeController controller,
  AppBackupService? backupService,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(Theme.of(context).brightness),
      child: _ThemeSheet(controller: controller, backupService: backupService),
    ),
  );
}

/// Gap between the sections of the appearance sheet.
const double _sectionGap = 28;

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet({required this.controller, required this.backupService});

  final ThemeController controller;
  final AppBackupService? backupService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          builder: (context, scrollController) {
            return SafeArea(
              bottom: shouldApplyBottomSafeArea(context),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.appearanceTitle,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      context.l10n.appearanceSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ExpressiveSectionHeader(
                    title: context.l10n.appearanceSectionMode,
                  ),
                  _ModeSelector(controller: controller),
                  const SizedBox(height: _sectionGap),
                  ExpressiveSectionHeader(
                    title: context.l10n.appearanceSectionTerminal,
                  ),
                  _TerminalAppearanceControls(controller: controller),
                  if (defaultTargetPlatform == TargetPlatform.android) ...[
                    const SizedBox(height: _sectionGap),
                    ExpressiveSectionHeader(
                      title: context.l10n.appearanceSectionHome,
                    ),
                    _HomeAppearanceControls(controller: controller),
                  ],
                  if (backupService != null) ...[
                    const SizedBox(height: _sectionGap),
                    ExpressiveSectionHeader(
                      title: context.l10n.appearanceSectionBackup,
                    ),
                    _BackupControls(backupService: backupService!),
                  ],
                  const SizedBox(height: _sectionGap),
                  ExpressiveSectionHeader(
                    title: context.l10n.appearanceSectionPalette,
                  ),
                  _PaletteGrid(controller: controller),
                  _SupportCard(palette: controller.palette),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// One settings page: a back arrow, the title, and [children] in a list
/// that rebuilds when [controller] changes.
class _ThemeSettingsPage extends StatelessWidget {
  const _ThemeSettingsPage({
    required this.title,
    required this.controller,
    required this.children,
  });

  final String title;
  final ThemeController controller;
  final List<Widget> Function(BuildContext context) children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        bottom: shouldApplyBottomSafeArea(context),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: children(context),
          ),
        ),
      ),
    );
  }
}

/// Theme mode, palette and the home screen, opened from Settings.
class AppearancePage extends StatelessWidget {
  const AppearancePage({required this.controller, super.key});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return _ThemeSettingsPage(
      title: context.l10n.appearanceTitle,
      controller: controller,
      children: (context) => [
        ExpressiveSectionHeader(title: context.l10n.appearanceSectionMode),
        _ModeSelector(controller: controller),
        if (defaultTargetPlatform == TargetPlatform.android) ...[
          const SizedBox(height: _sectionGap),
          ExpressiveSectionHeader(title: context.l10n.appearanceSectionHome),
          _HomeAppearanceControls(controller: controller),
        ],
        const SizedBox(height: _sectionGap),
        ExpressiveSectionHeader(title: context.l10n.appearanceSectionPalette),
        _PaletteGrid(controller: controller),
        _SupportCard(palette: controller.palette),
      ],
    );
  }
}

/// Font, extra key rows, mouse and tab behaviour, opened from Settings.
class TerminalSettingsPage extends StatelessWidget {
  const TerminalSettingsPage({required this.controller, super.key});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return _ThemeSettingsPage(
      title: context.l10n.appearanceSectionTerminal,
      controller: controller,
      children: (context) => [
        _TerminalAppearanceControls(controller: controller),
      ],
    );
  }
}

class _PaletteGrid extends StatelessWidget {
  const _PaletteGrid({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.2,
      ),
      itemCount: AppPalette.values.length,
      itemBuilder: (context, index) {
        final palette = AppPalette.values[index];
        return _PaletteCard(
          palette: palette,
          selected: controller.palette == palette,
          onTap: () => controller.setPalette(palette),
        );
      },
    );
  }
}

/// A lone settings surface: a tonal card with the large outer radius.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// The leading icon of a settings row.
class _SettingIcon extends StatelessWidget {
  const _SettingIcon(
    this.icon, {
    this.shape = ExpressiveShapeKind.cookie6,
    this.tone = ExpressiveTone.secondary,
  });

  final IconData icon;
  final ExpressiveShapeKind shape;
  final ExpressiveTone tone;

  @override
  Widget build(BuildContext context) {
    return ShapeAvatar(icon: icon, shape: shape, tone: tone, size: 40);
  }
}

/// A short tonal value badge, e.g. the current font size.
class _ValueBadge extends StatelessWidget {
  const _ValueBadge(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.primaryContainer,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(
            color: colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

class _HomeAppearanceControls extends StatelessWidget {
  const _HomeAppearanceControls({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: SwitchListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        secondary: const _SettingIcon(
          Icons.terminal_rounded,
          shape: ExpressiveShapeKind.clover4,
          tone: ExpressiveTone.tertiary,
        ),
        title: Text(context.l10n.appearanceShowLocalShell),
        subtitle: Text(context.l10n.appearanceShowLocalShellHint),
        value: controller.showLocalShell,
        onChanged: controller.setShowLocalShell,
      ),
    );
  }
}

class _BackupControls extends StatelessWidget {
  const _BackupControls({required this.backupService});

  final AppBackupService backupService;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return _SettingsCard(
      child: ExpressiveTile(
        leading: const _SettingIcon(
          Icons.backup_rounded,
          shape: ExpressiveShapeKind.cookie9,
          tone: ExpressiveTone.primary,
        ),
        title: Text(context.l10n.backupTitle),
        subtitle: Text(context.l10n.appearanceBackupRestoreHint),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: colorScheme.onSurfaceVariant,
        ),
        onTap: () =>
            showBackupSheet(context: context, backupService: backupService),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemeMode>(
        segments: [
          ButtonSegment(
            value: ThemeMode.system,
            icon: const Icon(Icons.brightness_auto_rounded),
            label: Text(context.l10n.appearanceThemeSystem),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: const Icon(Icons.dark_mode_rounded),
            label: Text(context.l10n.appearanceThemeDark),
          ),
          ButtonSegment(
            value: ThemeMode.light,
            icon: const Icon(Icons.light_mode_rounded),
            label: Text(context.l10n.appearanceThemeLight),
          ),
        ],
        selected: {controller.themeMode},
        onSelectionChanged: (selection) =>
            controller.setThemeMode(selection.single),
      ),
    );
  }
}

class _TerminalAppearanceControls extends StatelessWidget {
  const _TerminalAppearanceControls({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<TerminalFontOption>(
          segments: [
            for (final font in TerminalFontOption.values)
              ButtonSegment(
                value: font,
                icon: Icon(
                  font == TerminalFontOption.atkynsonNerdFont
                      ? Icons.extension_rounded
                      : Icons.terminal_rounded,
                ),
                label: Text(font.labelOf(context.l10n)),
              ),
          ],
          selected: {controller.terminalFont},
          onSelectionChanged: (selection) =>
              controller.setTerminalFont(selection.single),
        ),
        const SizedBox(height: 16),
        ExpressiveGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const _SettingIcon(Icons.format_size_rounded),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          context.l10n.appearanceFontSize,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      _ValueBadge(
                        controller.terminalFontSize.toStringAsFixed(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Slider(
                    min: terminalFontSizeMin,
                    max: terminalFontSizeMax,
                    divisions: terminalFontSizeDivisions,
                    value: clampTerminalFontSize(controller.terminalFontSize),
                    label: controller.terminalFontSize.toStringAsFixed(1),
                    onChanged: controller.setTerminalFontSize,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ExpressiveRadii.large,
                      ),
                    ),
                    child: Text(
                      r'  ~/conduit  ❯ git status',
                      style: TextStyle(
                        fontFamily: controller.terminalFont.fontFamily,
                        fontSize: controller.terminalFontSize,
                        color: colorScheme.onSurface,
                        letterSpacing: 0,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  const _SettingIcon(
                    Icons.keyboard_command_key_rounded,
                    shape: ExpressiveShapeKind.cookie4,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      context.l10n.appearanceKeyRows,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  _ValueBadge('${controller.terminalKeyboardRows.length}'),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: () =>
                        _showKeyboardRowsEditor(context, controller),
                    icon: const Icon(Icons.tune_rounded),
                    label: Text(context.l10n.actionEdit),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const _SettingIcon(
                        Icons.keyboard_return_rounded,
                        shape: ExpressiveShapeKind.circle,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.appearanceEnterSends,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              controller.terminalEnterSequence.descriptionOf(
                                context.l10n,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<TerminalEnterSequence>(
                    segments: [
                      for (final sequence in TerminalEnterSequence.values)
                        ButtonSegment<TerminalEnterSequence>(
                          value: sequence,
                          label: Text(sequence.label),
                        ),
                    ],
                    selected: {controller.terminalEnterSequence},
                    onSelectionChanged: (selection) {
                      controller.setTerminalEnterSequence(selection.single);
                    },
                  ),
                ],
              ),
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              secondary: const _SettingIcon(
                Icons.mouse_rounded,
                shape: ExpressiveShapeKind.softBurst,
              ),
              title: Text(context.l10n.appearanceSendMouseTaps),
              subtitle: Text(context.l10n.appearanceSendMouseTapsHint),
              value: controller.terminalMouseInput,
              onChanged: controller.setTerminalMouseInput,
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              secondary: const _SettingIcon(
                Icons.logout_rounded,
                shape: ExpressiveShapeKind.cookie4,
              ),
              title: Text(context.l10n.appearanceCloseTabOnExit),
              subtitle: Text(context.l10n.appearanceCloseTabOnExitHint),
              value: controller.closeTabOnExit,
              onChanged: controller.setCloseTabOnExit,
            ),
          ],
        ),
        const SizedBox(height: 24),
        SnippetListEditor(
          title: context.l10n.appearanceGlobalSnippets,
          caption: context.l10n.appearanceGlobalSnippetsHint,
          snippets: controller.terminalSnippets,
          onChanged: controller.setTerminalSnippets,
        ),
      ],
    );
  }
}

Future<void> _showKeyboardRowsEditor(
  BuildContext context,
  ThemeController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _KeyboardRowsEditor(controller: controller),
  );
}

class _KeyboardRowsEditor extends StatefulWidget {
  const _KeyboardRowsEditor({required this.controller});

  final ThemeController controller;

  @override
  State<_KeyboardRowsEditor> createState() => _KeyboardRowsEditorState();
}

class _KeyboardRowsEditorState extends State<_KeyboardRowsEditor> {
  late List<TerminalKeyboardRow> _rows;
  final List<int> _rowIds = [];
  var _nextRowId = 0;

  @override
  void initState() {
    super.initState();
    _rows = List.of(widget.controller.terminalKeyboardRows);
    for (var index = 0; index < _rows.length; index += 1) {
      _rowIds.add(_nextRowId++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.appearanceKeyRowsCount(_rows.length),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: Text(context.l10n.actionReset),
                  ),
                  IconButton(
                    tooltip: context.l10n.actionClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: _rows.length,
                proxyDecorator: _reorderProxyDecorator,
                onReorderItem: _reorder,
                itemBuilder: _buildRow,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _addRow,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.l10n.appearanceAddRow),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(context.l10n.actionDone),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, int index) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final row = _rows[index];
    return Padding(
      key: ValueKey(_rowIds[index]),
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: colorScheme.surfaceContainer,
        borderRadius: expressiveGroupRadius(index, _rows.length),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 6),
          child: Column(
            children: [
              Row(
                children: [
                  const ShapeAvatar(
                    icon: Icons.keyboard_rounded,
                    size: 40,
                    shape: ExpressiveShapeKind.cookie4,
                    tone: ExpressiveTone.secondary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.appearanceRowLabel(index + 1),
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          context.l10n.appearanceKeyCount(row.items.length),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.appearanceEditKeys,
                    onPressed: () => _editRowKeys(index),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                  IconButton(
                    tooltip: context.l10n.appearanceRemoveRow,
                    onPressed: _rows.length == 1
                        ? null
                        : () => _removeRow(index),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(
                        Icons.drag_handle_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(
                    Icons.height_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  Expanded(
                    child: Slider(
                      value: row.height,
                      min: terminalKeyboardRowHeightMin,
                      max: terminalKeyboardRowHeightMax,
                      divisions: 8,
                      label: '${row.height.round()}',
                      onChanged: (value) => setState(
                        () => _rows[index] = row.copyWith(height: value),
                      ),
                      onChangeEnd: (_) => _persist(),
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${row.height.round()}',
                      style: theme.textTheme.labelLarge,
                      textAlign: TextAlign.end,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editRowKeys(int index) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _KeyboardActionsEditor(
        title: context.l10n.appearanceRowKeysTitle(index + 1),
        initialItems: _rows[index].items,
        onChanged: (items) {
          setState(() => _rows[index] = _rows[index].copyWith(items: items));
          _persist();
        },
      ),
    );
    if (!mounted) {
      return;
    }
    if (_rows.length > 1 && _rows[index].items.isEmpty) {
      setState(() {
        _rows.removeAt(index);
        _rowIds.removeAt(index);
      });
      _persist();
    }
  }

  Future<void> _addRow() {
    setState(() {
      _rows.add(const TerminalKeyboardRow(items: []));
      _rowIds.add(_nextRowId++);
    });
    return _editRowKeys(_rows.length - 1);
  }

  void _removeRow(int index) {
    setState(() {
      _rows.removeAt(index);
      _rowIds.removeAt(index);
    });
    _persist();
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      _rows.insert(newIndex, _rows.removeAt(oldIndex));
      _rowIds.insert(newIndex, _rowIds.removeAt(oldIndex));
    });
    _persist();
  }

  void _reset() {
    setState(() {
      _rows = List.of(defaultTerminalKeyboardRows);
      _rowIds
        ..clear()
        ..addAll([for (final _ in _rows) _nextRowId++]);
    });
    _persist();
  }

  void _persist() {
    widget.controller.setTerminalKeyboardRows(List.of(_rows));
  }
}

class _KeyboardActionsEditor extends StatefulWidget {
  const _KeyboardActionsEditor({
    required this.title,
    required this.initialItems,
    required this.onChanged,
  });

  final String title;
  final List<TerminalKeyboardItem> initialItems;
  final ValueChanged<List<TerminalKeyboardItem>> onChanged;

  @override
  State<_KeyboardActionsEditor> createState() => _KeyboardActionsEditorState();
}

class _KeyboardActionsEditorState extends State<_KeyboardActionsEditor> {
  late List<TerminalKeyboardItem> _selected;
  final _listController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selected = List<TerminalKeyboardItem>.of(widget.initialItems);
  }

  @override
  void dispose() {
    _listController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedActions = _selected
        .map((item) => item.action)
        .whereType<TerminalKeyboardAction>()
        .toSet();
    final available = TerminalKeyboardAction.values
        .where((action) => !selectedActions.contains(action))
        .toList(growable: false);

    return SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.title} (${_selected.length})',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(onPressed: _addTmux, child: const Text('Tmux')),
                  IconButton(
                    tooltip: context.l10n.actionClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                scrollController: _listController,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: _selected.length,
                proxyDecorator: _reorderProxyDecorator,
                onReorderItem: _reorder,
                itemBuilder: _buildItem,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final action in available)
                    ActionChip(
                      avatar: Icon(_keyboardActionIcon(action), size: 16),
                      label: Text(action.label),
                      onPressed: () => _addBuiltIn(action),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 16),
                    label: Text(context.l10n.appearanceCustom),
                    onPressed: _addCustom,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.check_rounded),
                label: Text(context.l10n.actionDone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, int index) {
    final item = _selected[index];
    final colorScheme = Theme.of(context).colorScheme;
    final builtIn = item.kind == TerminalKeyboardItemKind.builtIn;
    return Padding(
      key: ValueKey(item.stableId),
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: colorScheme.surfaceContainer,
        borderRadius: expressiveGroupRadius(index, _selected.length),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
          leading: ShapeAvatar(
            icon: _keyboardItemIcon(item),
            size: 40,
            shape: builtIn
                ? ExpressiveShapeKind.cookie4
                : ExpressiveShapeKind.clover4,
            tone: builtIn ? ExpressiveTone.neutral : ExpressiveTone.tertiary,
          ),
          title: Text(item.displayLabel),
          subtitle: _keyboardItemSubtitle(item),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: context.l10n.actionRemove,
                onPressed: _selected.length == 1 ? null : () => _remove(index),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _setSelected(List<TerminalKeyboardItem> next) {
    setState(() {
      _selected = next;
    });
    widget.onChanged(next);
  }

  void _addTmux() {
    final selectedActions = _selected
        .map((item) => item.action)
        .whereType<TerminalKeyboardAction>()
        .toSet();
    _setSelected([
      ..._selected,
      ...tmuxTerminalKeyboardItems.where(
        (item) => !selectedActions.contains(item.action),
      ),
    ]);
  }

  void _addBuiltIn(TerminalKeyboardAction action) {
    _setSelected([..._selected, TerminalKeyboardItem.builtIn(action)]);
  }

  Future<void> _addCustom() async {
    final item = await _showCustomKeyboardItemDialog(context);
    if (item == null || !mounted) {
      return;
    }
    _setSelected([item, ..._selected]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_listController.hasClients) {
        _listController.jumpTo(0);
      }
    });
  }

  void _remove(int index) {
    _setSelected([..._selected.take(index), ..._selected.skip(index + 1)]);
  }

  void _reorder(int oldIndex, int newIndex) {
    final next = List<TerminalKeyboardItem>.of(_selected);
    final item = next.removeAt(oldIndex);
    next.insert(newIndex, item);
    _setSelected(next);
  }
}

Widget _reorderProxyDecorator(
  Widget child,
  int index,
  Animation<double> animation,
) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final elevation = Curves.easeOut.transform(animation.value);
      return Transform.scale(
        scale: 1 + (0.015 * elevation),
        child: Material(
          color: Colors.transparent,
          elevation: 6 * elevation,
          shadowColor: Theme.of(context).colorScheme.shadow,
          borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
          child: child,
        ),
      );
    },
    child: child,
  );
}

Future<TerminalKeyboardItem?> _showCustomKeyboardItemDialog(
  BuildContext context,
) {
  return showDialog<TerminalKeyboardItem>(
    context: context,
    builder: (context) => const _CustomKeyboardItemDialog(),
  );
}

class _CustomKeyboardItemDialog extends StatefulWidget {
  const _CustomKeyboardItemDialog();

  @override
  State<_CustomKeyboardItemDialog> createState() =>
      _CustomKeyboardItemDialogState();
}

class _CustomKeyboardItemDialogState extends State<_CustomKeyboardItemDialog> {
  final _labelController = TextEditingController();
  final _textController = TextEditingController();
  var _kind = TerminalKeyboardItemKind.customText;
  var _controlKey = terminalKeyboardControlKeys.first;
  var _submit = false;

  @override
  void dispose() {
    _labelController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textMode = _kind == TerminalKeyboardItemKind.customText;
    final controlMode = _kind == TerminalKeyboardItemKind.customControl;
    return AlertDialog(
      title: Text(context.l10n.appearanceCustomKey),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<TerminalKeyboardItemKind>(
                segments: [
                  ButtonSegment(
                    value: TerminalKeyboardItemKind.customText,
                    label: Text(context.l10n.labelText),
                  ),
                  const ButtonSegment(
                    value: TerminalKeyboardItemKind.customControl,
                    label: Text('Ctrl'),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (value) {
                  setState(() => _kind = value.single);
                },
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _labelController,
              decoration: InputDecoration(labelText: context.l10n.labelLabel),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            if (textMode) ...[
              TextField(
                controller: _textController,
                decoration: InputDecoration(labelText: context.l10n.labelText),
                minLines: 1,
                maxLines: 3,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _submit,
                onChanged: (value) {
                  setState(() => _submit = value ?? false);
                },
                title: Text(context.l10n.appearanceSendEnterAfterText),
              ),
            ] else if (controlMode)
              DropdownButtonFormField<String>(
                initialValue: _controlKey,
                decoration: InputDecoration(
                  labelText: context.l10n.appearanceControlKey,
                ),
                items: [
                  for (final key in terminalKeyboardControlKeys)
                    DropdownMenuItem(value: key, child: Text('Ctrl+$key')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _controlKey = value);
                  }
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _submitItem,
          child: Text(context.l10n.actionAdd),
        ),
      ],
    );
  }

  void _submitItem() {
    final label = _labelController.text.trim();
    final text = _textController.text;
    final textMode = _kind == TerminalKeyboardItemKind.customText;
    final controlMode = _kind == TerminalKeyboardItemKind.customControl;
    if (label.isEmpty || (textMode && text.isEmpty)) {
      return;
    }
    Navigator.of(context).pop(
      TerminalKeyboardItem(
        id: _newCustomKeyboardItemId(),
        kind: _kind,
        label: label,
        text: textMode ? text : null,
        controlKey: controlMode ? _controlKey : null,
        submit: textMode && _submit,
      ),
    );
  }
}

String _newCustomKeyboardItemId() {
  return 'custom:${DateTime.now().microsecondsSinceEpoch}';
}

Widget? _keyboardItemSubtitle(TerminalKeyboardItem item) {
  final text = switch (item.kind) {
    TerminalKeyboardItemKind.builtIn => null,
    TerminalKeyboardItemKind.customText =>
      item.submit ? '${item.text ?? ''} + Enter' : item.text,
    TerminalKeyboardItemKind.customControl => 'Ctrl+${item.controlKey}',
  };
  return text == null ? null : Text(text, maxLines: 1);
}

IconData _keyboardItemIcon(TerminalKeyboardItem item) {
  return switch (item.kind) {
    TerminalKeyboardItemKind.builtIn => _keyboardActionIcon(item.action!),
    TerminalKeyboardItemKind.customText => Icons.text_fields_rounded,
    TerminalKeyboardItemKind.customControl =>
      Icons.keyboard_command_key_rounded,
  };
}

IconData _keyboardActionIcon(TerminalKeyboardAction action) {
  return switch (action) {
    TerminalKeyboardAction.escape => Icons.keyboard_rounded,
    TerminalKeyboardAction.control => Icons.keyboard_control_key_rounded,
    TerminalKeyboardAction.alt => Icons.keyboard_option_key_rounded,
    TerminalKeyboardAction.tab => Icons.keyboard_tab_rounded,
    TerminalKeyboardAction.enter => Icons.keyboard_return_rounded,
    TerminalKeyboardAction.fullscreen => Icons.fullscreen_rounded,
    TerminalKeyboardAction.arrowUp => Icons.keyboard_arrow_up_rounded,
    TerminalKeyboardAction.arrowDown => Icons.keyboard_arrow_down_rounded,
    TerminalKeyboardAction.arrowLeft => Icons.keyboard_arrow_left_rounded,
    TerminalKeyboardAction.arrowRight => Icons.keyboard_arrow_right_rounded,
    TerminalKeyboardAction.home => Icons.first_page_rounded,
    TerminalKeyboardAction.end => Icons.last_page_rounded,
    TerminalKeyboardAction.pageUp => Icons.vertical_align_top_rounded,
    TerminalKeyboardAction.pageDown => Icons.vertical_align_bottom_rounded,
    TerminalKeyboardAction.controlC ||
    TerminalKeyboardAction.controlD ||
    TerminalKeyboardAction.controlZ ||
    TerminalKeyboardAction.controlL => Icons.keyboard_command_key_rounded,
    TerminalKeyboardAction.colon ||
    TerminalKeyboardAction.slash ||
    TerminalKeyboardAction.pipe ||
    TerminalKeyboardAction.dash => Icons.text_fields_rounded,
    TerminalKeyboardAction.paste => Icons.content_paste_rounded,
    TerminalKeyboardAction.functionKeys => Icons.keyboard_rounded,
    TerminalKeyboardAction.tmuxPrefix => Icons.keyboard_command_key_rounded,
    TerminalKeyboardAction.tmuxScrollback => Icons.swap_vert_rounded,
    TerminalKeyboardAction.tmuxMenu => Icons.view_quilt_rounded,
    TerminalKeyboardAction.snippets => Icons.snippet_folder_rounded,
    TerminalKeyboardAction.compose => Icons.edit_note_rounded,
    TerminalKeyboardAction.keyboard => Icons.keyboard_hide_rounded,
    TerminalKeyboardAction.upload => Icons.upload_file_rounded,
  };
}

/// Ko-fi call to action at the end of the theme grid, drawn in the selected
/// palette's accents. Only shown in builds allowed to link to outside tips.
class _SupportCard extends StatefulWidget {
  const _SupportCard({required this.palette});

  final AppPalette palette;

  @override
  State<_SupportCard> createState() => _SupportCardState();
}

class _SupportCardState extends State<_SupportCard> {
  late final Future<bool> _available = SupportLink.available();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _available,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        final palette = widget.palette;
        final start = palette.accent;
        final end = palette.accentSecondary;
        final onAccent =
            ThemeData.estimateBrightnessForColor(
                  Color.lerp(start, end, 0.5)!,
                ) ==
                Brightness.dark
            ? Colors.white
            : const Color(0xFF111111);
        final l10n = context.l10n;
        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: start.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [start, end],
                  ),
                ),
                child: InkWell(
                  onTap: SupportLink.open,
                  child: Stack(
                    children: [
                      Positioned(
                        top: -40,
                        right: -30,
                        child: _Glow(size: 140, color: onAccent),
                      ),
                      Positioned(
                        bottom: -50,
                        left: -40,
                        child: _Glow(size: 120, color: onAccent),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.local_cafe_rounded,
                              color: onAccent,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                l10n.supportButton,
                                style: TextStyle(
                                  color: onAccent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Text(
                              'Ko-fi',
                              style: TextStyle(
                                color: onAccent.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_outward_rounded,
                              size: 18,
                              color: onAccent.withValues(alpha: 0.8),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _PaletteCard extends StatelessWidget {
  const _PaletteCard({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // The selected card gets an M3 selection ring with a gap; unselected
    // cards have no outline. The body previews the palette's own colours.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
        border: Border.all(
          color: selected ? colorScheme.primary : Colors.transparent,
          width: 3,
        ),
      ),
      child: Material(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(
          selected ? ExpressiveRadii.large : ExpressiveRadii.largeIncreased,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox.square(
                            dimension: 22,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: palette.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (selected)
                            const ShapeAvatar(
                              icon: Icons.check_rounded,
                              size: 26,
                              tone: ExpressiveTone.solid,
                            ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          _Swatch(color: palette.accent),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.accentSecondary),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.success),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.warning),
                          const SizedBox(width: 4),
                          _Swatch(color: palette.danger),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Ink(
                color: palette.panelElevated,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      palette.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: palette.foreground,
                      ),
                    ),
                    Text(
                      palette.captionOf(context.l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedForeground,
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
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
