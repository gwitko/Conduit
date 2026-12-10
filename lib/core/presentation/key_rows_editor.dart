import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';

/// Opens the key row editor as a page. Used by the terminal header and by
/// Settings, Terminal.
Future<void> showTerminalKeyRowsEditor(
  BuildContext context,
  ThemeController controller,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => KeyRowsEditorPage(controller: controller),
    ),
  );
}

/// Edits the rows of keys above the terminal by working on the keys
/// themselves: every row shows its keys as they look in the terminal, a tap
/// on a key opens what can be done with it, a long press picks it up to move
/// it (also to another row), and the last key of each row adds more.
///
/// Every change is saved straight away; rows left empty are dropped by the
/// controller when they are saved.
class KeyRowsEditorPage extends StatefulWidget {
  const KeyRowsEditorPage({required this.controller, super.key});

  final ThemeController controller;

  @override
  State<KeyRowsEditorPage> createState() => _KeyRowsEditorPageState();
}

/// Where a key sits while it is being dragged.
typedef _KeySlot = ({int row, int index});

class _KeyRowsEditorPageState extends State<KeyRowsEditorPage> {
  late List<TerminalKeyboardRow> _rows;
  final List<int> _rowIds = [];
  var _nextRowId = 0;

  @override
  void initState() {
    super.initState();
    _load(widget.controller.terminalKeyboardRows);
  }

  void _load(List<TerminalKeyboardRow> rows) {
    _rows = List.of(rows);
    _rowIds
      ..clear()
      ..addAll([for (final _ in _rows) _nextRowId++]);
  }

  int get _keyCount => _rows.fold(0, (count, row) => count + row.items.length);

  Set<TerminalKeyboardAction> get _usedActions => {
    for (final row in _rows)
      for (final item in row.items) ?item.action,
  };

  void _update(VoidCallback change) {
    setState(change);
    widget.controller.setTerminalKeyboardRows(List.of(_rows));
  }

  void _setItems(int row, List<TerminalKeyboardItem> items) {
    _rows[row] = _rows[row].copyWith(items: items);
  }

  void _moveKey(_KeySlot from, int toRow, int toIndex) {
    var target = toIndex;
    if (from.row == toRow && from.index < target) {
      target -= 1;
    }
    if (from.row == toRow && from.index == target) {
      return;
    }
    _update(() {
      final source = List.of(_rows[from.row].items);
      final item = source.removeAt(from.index);
      _setItems(from.row, source);
      final destination = List.of(_rows[toRow].items)
        ..insert(target.clamp(0, _rows[toRow].items.length), item);
      _setItems(toRow, destination);
    });
  }

  void _removeKey(_KeySlot slot) {
    _update(() {
      _setItems(slot.row, List.of(_rows[slot.row].items)..removeAt(slot.index));
    });
  }

  void _replaceKey(_KeySlot slot, TerminalKeyboardItem item) {
    _update(() {
      _setItems(slot.row, List.of(_rows[slot.row].items)..[slot.index] = item);
    });
  }

  void _appendKey(int row, TerminalKeyboardItem item) {
    _update(() => _setItems(row, [..._rows[row].items, item]));
  }

  void _setHeight(int row, double height) {
    _update(() {
      _rows[row] = _rows[row].copyWith(
        height: clampTerminalKeyboardRowHeight(height),
      );
    });
  }

  void _addRow() {
    setState(() {
      _rows.add(const TerminalKeyboardRow(items: []));
      _rowIds.add(_nextRowId++);
    });
    _openPicker(_rows.length - 1);
  }

  void _removeRow(int row) {
    _update(() {
      _rows.removeAt(row);
      _rowIds.removeAt(row);
    });
  }

  void _moveRow(int row, int by) {
    final to = row + by;
    if (to < 0 || to >= _rows.length) {
      return;
    }
    _update(() {
      _rows.insert(to, _rows.removeAt(row));
      _rowIds.insert(to, _rowIds.removeAt(row));
    });
  }

  void _reset() {
    final previous = List.of(_rows);
    _update(() => _load(defaultTerminalKeyboardRows));
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(context.l10n.keyRowsResetDone),
        action: SnackBarAction(
          label: context.l10n.actionUndo,
          onPressed: () {
            if (mounted) {
              _update(() => _load(previous));
            }
          },
        ),
      ),
    );
  }

  Future<void> _openPicker(int row) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _KeyPicker(
        rowNumber: row + 1,
        used: _usedActions,
        onAdd: (item) {
          if (mounted && row < _rows.length) {
            _appendKey(row, item);
          }
        },
      ),
    );
  }

  Future<void> _openKeyOptions(_KeySlot slot) async {
    final item = _rows[slot.row].items[slot.index];
    final choice = await showModalBottomSheet<_KeyChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => _KeyOptionsSheet(
        item: item,
        slot: slot,
        rowCount: _rows.length,
        rowLength: _rows[slot.row].items.length,
        canRemove: _keyCount > 1,
      ),
    );
    if (!mounted || choice == null) {
      return;
    }
    switch (choice) {
      case _MoveLeft():
        _moveKey(slot, slot.row, slot.index - 1);
      case _MoveRight():
        _moveKey(slot, slot.row, slot.index + 2);
      case _MoveToRow(:final row):
        _moveKey(slot, row, _rows[row].items.length);
      case _Remove():
        _removeKey(slot);
      case _Edit():
        final edited = await _showCustomKeyDialog(context, initial: item);
        if (edited != null && mounted) {
          _replaceKey(slot, edited);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appearanceKeyRows),
        actions: [
          IconButton(
            tooltip: l10n.actionReset,
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                  child: Text(
                    l10n.keyRowsHint,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final (index, row) in _rows.indexed) ...[
                  _RowCard(
                    key: ValueKey(_rowIds[index]),
                    rowIndex: index,
                    rowCount: _rows.length,
                    row: row,
                    onKeyTap: (key) =>
                        _openKeyOptions((row: index, index: key)),
                    onDrop: (from, to) => _moveKey(from, index, to),
                    onAddKey: () => _openPicker(index),
                    onHeight: (height) => _setHeight(index, height),
                    onMoveUp: index == 0 ? null : () => _moveRow(index, -1),
                    onMoveDown: index == _rows.length - 1
                        ? null
                        : () => _moveRow(index, 1),
                    onRemove: _rows.length == 1 || _keyCount == row.items.length
                        ? null
                        : () => _removeRow(index),
                  ),
                  const SizedBox(height: 12),
                ],
                Align(
                  child: FilledButton.tonalIcon(
                    onPressed: _addRow,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.appearanceAddRow),
                  ),
                ),
              ],
            ),
          ),
          _Preview(rows: _rows),
        ],
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.rowIndex,
    required this.rowCount,
    required this.row,
    required this.onKeyTap,
    required this.onDrop,
    required this.onAddKey,
    required this.onHeight,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
    super.key,
  });

  final int rowIndex;
  final int rowCount;
  final TerminalKeyboardRow row;
  final ValueChanged<int> onKeyTap;
  final void Function(_KeySlot from, int toIndex) onDrop;
  final VoidCallback onAddKey;
  final ValueChanged<double> onHeight;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: l10n.appearanceRowLabel(rowIndex + 1),
                          style: theme.textTheme.titleMedium,
                        ),
                        TextSpan(
                          text:
                              '  ${l10n.appearanceKeyCount(row.items.length)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _HeightStepper(height: row.height, onChanged: onHeight),
                PopupMenuButton<VoidCallback>(
                  tooltip: l10n.keyRowsRowOptions,
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (action) => action(),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: onMoveUp,
                      enabled: onMoveUp != null,
                      child: _MenuRow(
                        Icons.arrow_upward_rounded,
                        l10n.keyRowsMoveUp,
                      ),
                    ),
                    PopupMenuItem(
                      value: onMoveDown,
                      enabled: onMoveDown != null,
                      child: _MenuRow(
                        Icons.arrow_downward_rounded,
                        l10n.keyRowsMoveDown,
                      ),
                    ),
                    PopupMenuItem(
                      value: onRemove,
                      enabled: onRemove != null,
                      child: _MenuRow(
                        Icons.delete_outline_rounded,
                        l10n.appearanceRemoveRow,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Wrap(
                spacing: 2,
                runSpacing: 6,
                children: [
                  for (final (index, item) in row.items.indexed)
                    _DraggableKey(
                      key: ValueKey(item.stableId),
                      item: item,
                      slot: (row: rowIndex, index: index),
                      onTap: () => onKeyTap(index),
                      onDrop: (from) => onDrop(from, index),
                    ),
                  _AddKeyTarget(
                    onTap: onAddKey,
                    onDrop: (from) => onDrop(from, row.items.length),
                  ),
                ],
              ),
            ),
            if (row.items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 12),
                child: Text(
                  l10n.keyRowsEmpty,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [Icon(icon, size: 20), const SizedBox(width: 12), Text(label)],
    );
  }
}

/// Row height in steps of 5, shown as − 50 + in a pill.
class _HeightStepper extends StatelessWidget {
  const _HeightStepper({required this.height, required this.onChanged});

  static const _step = 5.0;

  final double height;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.keyRowsShorter,
            visualDensity: VisualDensity.compact,
            iconSize: 18,
            onPressed: height <= terminalKeyboardRowHeightMin
                ? null
                : () => onChanged(height - _step),
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '${height.round()}',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge,
            ),
          ),
          IconButton(
            tooltip: l10n.keyRowsTaller,
            visualDensity: VisualDensity.compact,
            iconSize: 18,
            onPressed: height >= terminalKeyboardRowHeightMax
                ? null
                : () => onChanged(height + _step),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

/// A key in a row: tap for options, long press to pick it up. Dropping
/// another key on it puts that key in front of it.
class _DraggableKey extends StatelessWidget {
  const _DraggableKey({
    required this.item,
    required this.slot,
    required this.onTap,
    required this.onDrop,
    super.key,
  });

  final TerminalKeyboardItem item;
  final _KeySlot slot;
  final VoidCallback onTap;
  final ValueChanged<_KeySlot> onDrop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DragTarget<_KeySlot>(
      onWillAcceptWithDetails: (details) => details.data != slot,
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: hovering ? 4 : 0,
              height: KeyCap.height,
              margin: EdgeInsets.only(right: hovering ? 2 : 0),
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            LongPressDraggable<_KeySlot>(
              data: slot,
              feedback: Material(
                color: Colors.transparent,
                elevation: 6,
                shadowColor: scheme.shadow,
                borderRadius: BorderRadius.circular(KeyCap.radius),
                child: Theme(
                  data: Theme.of(context),
                  child: KeyCap(item: item, lifted: true),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.3,
                child: KeyCap(item: item),
              ),
              child: KeyCap(item: item, onTap: onTap),
            ),
          ],
        );
      },
    );
  }
}

class _AddKeyTarget extends StatelessWidget {
  const _AddKeyTarget({required this.onTap, required this.onDrop});

  final VoidCallback onTap;
  final ValueChanged<_KeySlot> onDrop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DragTarget<_KeySlot>(
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Tooltip(
            message: context.l10n.keyRowsAddKey,
            child: Material(
              color: hovering ? scheme.primaryContainer : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(KeyCap.radius),
                side: BorderSide(color: scheme.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: SizedBox(
                  width: 52,
                  height: KeyCap.height,
                  child: Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: hovering
                        ? scheme.onPrimaryContainer
                        : scheme.primary,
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

/// A key drawn the way the terminal's key rows draw it.
class KeyCap extends StatelessWidget {
  const KeyCap({
    required this.item,
    this.onTap,
    this.lifted = false,
    this.disabled = false,
    super.key,
  });

  static const height = 36.0;
  static const radius = 12.0;

  final TerminalKeyboardItem item;
  final VoidCallback? onTap;
  final bool lifted;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final face = _faceOf(item);
    final menu = face.menu;
    var background = menu
        ? scheme.secondaryContainer
        : scheme.surfaceContainerHighest;
    var foreground = menu ? scheme.onSecondaryContainer : scheme.onSurface;
    if (lifted) {
      background = scheme.primaryContainer;
      foreground = scheme.onPrimaryContainer;
    }
    if (disabled) {
      background = scheme.onSurface.withValues(alpha: 0.06);
      foreground = scheme.onSurface.withValues(alpha: 0.38);
    }
    final icon = face.icon;
    return Semantics(
      button: onTap != null,
      label: item.displayLabel,
      excludeSemantics: true,
      child: Padding(
        padding: lifted
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: height,
              constraints: BoxConstraints(minWidth: icon == null ? 46 : 44),
              padding: EdgeInsets.only(
                left: icon == null ? 10 : 0,
                right: menu ? 4 : (icon == null ? 10 : 0),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null)
                    Icon(icon, size: 20, color: foreground)
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(
                        face.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  if (menu)
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 18,
                      color: foreground,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Face = ({IconData? icon, String label, bool menu});

_Face _faceOf(TerminalKeyboardItem item) {
  final action = item.action;
  if (item.kind != TerminalKeyboardItemKind.builtIn || action == null) {
    return (icon: null, label: item.displayLabel, menu: false);
  }
  final icon = switch (action) {
    TerminalKeyboardAction.fullscreen => Icons.fullscreen_rounded,
    TerminalKeyboardAction.keyboard => Icons.keyboard_rounded,
    TerminalKeyboardAction.arrowUp => Icons.keyboard_arrow_up_rounded,
    TerminalKeyboardAction.arrowDown => Icons.keyboard_arrow_down_rounded,
    TerminalKeyboardAction.arrowLeft => Icons.keyboard_arrow_left_rounded,
    TerminalKeyboardAction.arrowRight => Icons.keyboard_arrow_right_rounded,
    TerminalKeyboardAction.paste => Icons.content_paste_rounded,
    TerminalKeyboardAction.enter => Icons.keyboard_return_rounded,
    TerminalKeyboardAction.upload => Icons.upload_file_rounded,
    TerminalKeyboardAction.voice => Icons.mic_none_rounded,
    _ => null,
  };
  final menu = switch (action) {
    TerminalKeyboardAction.functionKeys ||
    TerminalKeyboardAction.tmuxMenu ||
    TerminalKeyboardAction.snippets => true,
    _ => false,
  };
  return (icon: icon, label: action.label, menu: menu);
}

/// What the key options sheet can return.
sealed class _KeyChoice {
  const _KeyChoice();
}

class _MoveLeft extends _KeyChoice {
  const _MoveLeft();
}

class _MoveRight extends _KeyChoice {
  const _MoveRight();
}

class _MoveToRow extends _KeyChoice {
  const _MoveToRow(this.row);

  final int row;
}

class _Remove extends _KeyChoice {
  const _Remove();
}

class _Edit extends _KeyChoice {
  const _Edit();
}

class _KeyOptionsSheet extends StatelessWidget {
  const _KeyOptionsSheet({
    required this.item,
    required this.slot,
    required this.rowCount,
    required this.rowLength,
    required this.canRemove,
  });

  final TerminalKeyboardItem item;
  final _KeySlot slot;
  final int rowCount;
  final int rowLength;
  final bool canRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detail = _detailOf(item);
    final custom = item.kind != TerminalKeyboardItemKind.builtIn;
    void choose(_KeyChoice choice) => Navigator.of(context).pop(choice);
    return SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Row(
                children: [
                  KeyCap(item: item),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayLabel,
                          style: theme.textTheme.titleMedium,
                        ),
                        if (detail != null)
                          Text(
                            detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (custom)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.actionEdit),
                onTap: () => choose(const _Edit()),
              ),
            ListTile(
              leading: const Icon(Icons.arrow_back_rounded),
              title: Text(l10n.keyMoveLeft),
              enabled: slot.index > 0,
              onTap: () => choose(const _MoveLeft()),
            ),
            ListTile(
              leading: const Icon(Icons.arrow_forward_rounded),
              title: Text(l10n.keyMoveRight),
              enabled: slot.index < rowLength - 1,
              onTap: () => choose(const _MoveRight()),
            ),
            for (var row = 0; row < rowCount; row += 1)
              if (row != slot.row)
                ListTile(
                  leading: Icon(
                    row < slot.row ? Icons.north_rounded : Icons.south_rounded,
                  ),
                  title: Text(l10n.keyMoveToRow(row + 1)),
                  onTap: () => choose(_MoveToRow(row)),
                ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: canRemove ? scheme.error : null,
              ),
              title: Text(
                l10n.actionRemove,
                style: canRemove ? TextStyle(color: scheme.error) : null,
              ),
              enabled: canRemove,
              onTap: () => choose(const _Remove()),
            ),
          ],
        ),
      ),
    );
  }
}

String? _detailOf(TerminalKeyboardItem item) {
  return switch (item.kind) {
    TerminalKeyboardItemKind.builtIn => null,
    TerminalKeyboardItemKind.customText =>
      item.submit ? '${item.text ?? ''} + Enter' : item.text,
    TerminalKeyboardItemKind.customControl => 'Ctrl+${item.controlKey}',
  };
}

typedef _KeyGroup = ({
  String Function(BuildContext) title,
  List<TerminalKeyboardAction> actions,
});

final List<_KeyGroup> _keyGroups = [
  (
    title: (context) => context.l10n.keyGroupEssentials,
    actions: const [
      TerminalKeyboardAction.escape,
      TerminalKeyboardAction.control,
      TerminalKeyboardAction.alt,
      TerminalKeyboardAction.tab,
      TerminalKeyboardAction.backTab,
      TerminalKeyboardAction.enter,
    ],
  ),
  (
    title: (context) => context.l10n.keyGroupNavigation,
    actions: const [
      TerminalKeyboardAction.arrowUp,
      TerminalKeyboardAction.arrowDown,
      TerminalKeyboardAction.arrowLeft,
      TerminalKeyboardAction.arrowRight,
      TerminalKeyboardAction.home,
      TerminalKeyboardAction.end,
      TerminalKeyboardAction.pageUp,
      TerminalKeyboardAction.pageDown,
    ],
  ),
  (
    title: (context) => context.l10n.keyGroupControl,
    actions: const [
      TerminalKeyboardAction.controlC,
      TerminalKeyboardAction.controlD,
      TerminalKeyboardAction.controlZ,
      TerminalKeyboardAction.controlL,
      TerminalKeyboardAction.functionKeys,
    ],
  ),
  (
    title: (context) => context.l10n.keyGroupSymbols,
    actions: const [
      TerminalKeyboardAction.colon,
      TerminalKeyboardAction.slash,
      TerminalKeyboardAction.pipe,
      TerminalKeyboardAction.dash,
    ],
  ),
  (
    title: (context) => context.l10n.keyGroupTools,
    actions: const [
      TerminalKeyboardAction.paste,
      TerminalKeyboardAction.snippets,
      TerminalKeyboardAction.compose,
      TerminalKeyboardAction.voice,
      TerminalKeyboardAction.upload,
      TerminalKeyboardAction.keyboard,
      TerminalKeyboardAction.fullscreen,
    ],
  ),
  (
    title: (context) => context.l10n.keyGroupTmux,
    actions: tmuxTerminalKeyboardActions,
  ),
];

/// Every key there is, grouped; keys already on a row are greyed out. Stays
/// open so several keys can be added in one go.
class _KeyPicker extends StatefulWidget {
  const _KeyPicker({
    required this.rowNumber,
    required this.used,
    required this.onAdd,
  });

  final int rowNumber;
  final Set<TerminalKeyboardAction> used;
  final ValueChanged<TerminalKeyboardItem> onAdd;

  @override
  State<_KeyPicker> createState() => _KeyPickerState();
}

class _KeyPickerState extends State<_KeyPicker> {
  late final Set<TerminalKeyboardAction> _used = {...widget.used};

  void _add(TerminalKeyboardItem item) {
    final action = item.action;
    if (action != null) {
      setState(() => _used.add(action));
    }
    widget.onAdd(item);
  }

  Future<void> _addCustom() async {
    final item = await _showCustomKeyDialog(context);
    if (item != null && mounted) {
      _add(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final missing = TerminalKeyboardAction.values.where(
      (action) => !_keyGroups.any((group) => group.actions.contains(action)),
    );
    assert(missing.isEmpty, 'Keys without a group: $missing');
    return SafeArea(
      bottom: shouldApplyBottomSafeArea(context),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.keyPickerTitle(widget.rowNumber),
                style: theme.textTheme.titleLarge,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                children: [
                  Material(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(
                      ExpressiveRadii.groupOuter,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      leading: const ShapeAvatar(
                        icon: Icons.add_rounded,
                        size: 40,
                        shape: ExpressiveShapeKind.clover4,
                        tone: ExpressiveTone.tertiary,
                      ),
                      title: Text(l10n.appearanceCustomKey),
                      subtitle: Text(l10n.keyCustomHint),
                      onTap: _addCustom,
                    ),
                  ),
                  for (final group in _keyGroups) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
                      child: Text(
                        group.title(context),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 2,
                      runSpacing: 6,
                      children: [
                        for (final action in group.actions)
                          _pickerKey(context, action),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n.actionDone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickerKey(BuildContext context, TerminalKeyboardAction action) {
    final item = TerminalKeyboardItem.builtIn(action);
    final used = _used.contains(action);
    final cap = KeyCap(
      item: item,
      disabled: used,
      onTap: used ? null : () => _add(item),
    );
    if (!used) {
      return cap;
    }
    return Tooltip(
      message: context.l10n.keyPickerInUse,
      child: Semantics(label: context.l10n.keyPickerInUse, child: cap),
    );
  }
}

/// The key rows as the terminal shows them, at their real heights.
class _Preview extends StatelessWidget {
  const _Preview({required this.rows});

  final List<TerminalKeyboardRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = rows.where((row) => row.items.isNotEmpty).toList();
    return Material(
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        bottom: shouldApplyBottomSafeArea(context),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Text(
                  context.l10n.keyRowsPreview,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              for (final (index, row) in shown.indexed)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  height:
                      row.height -
                      (index == 0 ? 0 : 5) -
                      (index == shown.length - 1 ? 0 : 5),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.fromLTRB(
                      8,
                      index == 0 ? 7 : 2,
                      8,
                      index == shown.length - 1 ? 7 : 2,
                    ),
                    children: [
                      for (final item in row.items)
                        Center(child: KeyCap(item: item)),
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

Future<TerminalKeyboardItem?> _showCustomKeyDialog(
  BuildContext context, {
  TerminalKeyboardItem? initial,
}) {
  return showDialog<TerminalKeyboardItem>(
    context: context,
    builder: (context) => _CustomKeyDialog(initial: initial),
  );
}

class _CustomKeyDialog extends StatefulWidget {
  const _CustomKeyDialog({this.initial});

  final TerminalKeyboardItem? initial;

  @override
  State<_CustomKeyDialog> createState() => _CustomKeyDialogState();
}

class _CustomKeyDialogState extends State<_CustomKeyDialog> {
  late final _labelController = TextEditingController(
    text: widget.initial?.label,
  );
  late final _textController = TextEditingController(
    text: widget.initial?.text,
  );
  late var _kind = widget.initial?.kind ?? TerminalKeyboardItemKind.customText;
  late var _controlKey =
      widget.initial?.controlKey ?? terminalKeyboardControlKeys.first;
  late var _submit = widget.initial?.submit ?? false;

  @override
  void dispose() {
    _labelController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textMode = _kind == TerminalKeyboardItemKind.customText;
    return AlertDialog(
      title: Text(l10n.appearanceCustomKey),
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
                    label: Text(l10n.labelText),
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
              decoration: InputDecoration(labelText: l10n.labelLabel),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            if (textMode) ...[
              TextField(
                controller: _textController,
                decoration: InputDecoration(labelText: l10n.labelText),
                minLines: 1,
                maxLines: 3,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _submit,
                onChanged: (value) {
                  setState(() => _submit = value ?? false);
                },
                title: Text(l10n.appearanceSendEnterAfterText),
              ),
            ] else
              DropdownButtonFormField<String>(
                initialValue: _controlKey,
                decoration: InputDecoration(
                  labelText: l10n.appearanceControlKey,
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
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _submitItem,
          child: Text(
            widget.initial == null ? l10n.actionAdd : l10n.actionSave,
          ),
        ),
      ],
    );
  }

  void _submitItem() {
    final label = _labelController.text.trim();
    final text = _textController.text;
    final textMode = _kind == TerminalKeyboardItemKind.customText;
    if (label.isEmpty || (textMode && text.isEmpty)) {
      return;
    }
    Navigator.of(context).pop(
      TerminalKeyboardItem(
        id:
            widget.initial?.id ??
            'custom:${DateTime.now().microsecondsSinceEpoch}',
        kind: _kind,
        label: label,
        text: textMode ? text : null,
        controlKey: textMode ? null : _controlKey,
        submit: textMode && _submit,
      ),
    );
  }
}
