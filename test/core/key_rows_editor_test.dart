import 'package:conduit/core/presentation/key_rows_editor.dart';
import 'package:conduit/core/presentation/theme_sheet.dart';
import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_doubles.dart';

const _esc = TerminalKeyboardItem.builtIn(TerminalKeyboardAction.escape);
const _tab = TerminalKeyboardItem.builtIn(TerminalKeyboardAction.tab);
const _colon = TerminalKeyboardItem.builtIn(TerminalKeyboardAction.colon);

void main() {
  Future<ThemeController> openEditor(
    WidgetTester tester, {
    List<TerminalKeyboardRow>? rows,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final controller = ThemeController(InMemoryThemePreferences());
    await controller.load();
    if (rows != null) {
      await controller.setTerminalKeyboardRows(rows);
    }
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: KeyRowsEditorPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  Finder key(String label) => find.byWidgetPredicate(
    (widget) => widget is KeyCap && widget.item.displayLabel == label,
  );

  testWidgets('terminal settings open the key row page', (tester) async {
    final controller = ThemeController(InMemoryThemePreferences());
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TerminalSettingsPage(controller: controller),
      ),
    );
    await tester.ensureVisible(find.widgetWithText(TextButton, 'Edit'));
    await tester.tap(find.widgetWithText(TextButton, 'Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(KeyRowsEditorPage), findsOneWidget);
    expect(find.text('Key rows'), findsOneWidget);
  });

  testWidgets('a custom text key is added from the picker and saved', (
    tester,
  ) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc, _tab]),
      ],
    );

    await tester.tap(find.byTooltip('Add key'));
    await tester.pumpAndSettle();
    expect(find.text('Add keys to row 1'), findsOneWidget);
    await tester.tap(find.text('Custom key'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'gs');
    await tester.enterText(find.byType(TextField).at(1), 'git status');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Done'));
    await tester.pumpAndSettle();

    final items = controller.terminalKeyboardRows.single.items;
    expect(items, hasLength(3));
    expect(items.last.kind, TerminalKeyboardItemKind.customText);
    expect(items.last.label, 'gs');
    expect(items.last.text, 'git status');
  });

  testWidgets('the picker adds several keys and greys out used ones', (
    tester,
  ) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc]),
      ],
    );
    await tester.tap(find.byTooltip('Add key'));
    await tester.pumpAndSettle();

    // Esc is on a row already, so tapping it does nothing.
    await tester.tap(key('Esc').last);
    await tester.tap(key('Tab').last);
    await tester.pump();
    await tester.tap(key('⇧Tab').last);
    await tester.pump();

    expect(
      controller.terminalKeyboardRows.single.items.map((item) => item.action),
      [
        TerminalKeyboardAction.escape,
        TerminalKeyboardAction.tab,
        TerminalKeyboardAction.backTab,
      ],
    );
  });

  testWidgets('tapping a key moves it right or removes it', (tester) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc, _tab, _colon]),
      ],
    );

    await tester.tap(key('Esc').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move right'));
    await tester.pumpAndSettle();
    expect(controller.terminalKeyboardRows.single.items, [_tab, _esc, _colon]);

    await tester.tap(key(':').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(controller.terminalKeyboardRows.single.items, [_tab, _esc]);
  });

  testWidgets('a key moves to another row from its options', (tester) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc, _tab]),
        TerminalKeyboardRow(items: [_colon]),
      ],
    );

    await tester.tap(key('Tab').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to row 2'));
    await tester.pumpAndSettle();

    final rows = controller.terminalKeyboardRows;
    expect(rows[0].items, [_esc]);
    expect(rows[1].items, [_colon, _tab]);
  });

  testWidgets('dragging a key onto another puts it in front', (tester) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc]),
        TerminalKeyboardRow(items: [_tab, _colon]),
      ],
    );

    final from = tester.getCenter(key('Esc').first);
    final to = tester.getCenter(key(':').first);
    final gesture = await tester.startGesture(from);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    // The first row is left empty, so saving drops it.
    expect(controller.terminalKeyboardRows.single.items, [_tab, _esc, _colon]);
  });

  testWidgets('the height stepper changes the row height', (tester) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc]),
      ],
    );

    await tester.tap(find.byTooltip('Taller row'));
    await tester.pumpAndSettle();
    expect(
      controller.terminalKeyboardRows.single.height,
      terminalKeyboardRowHeightDefault + 5,
    );
  });

  testWidgets('reset can be undone', (tester) async {
    final controller = await openEditor(
      tester,
      rows: const [
        TerminalKeyboardRow(items: [_esc]),
      ],
    );

    await tester.tap(find.byTooltip('Reset'));
    await tester.pumpAndSettle();
    expect(controller.terminalKeyboardRows, defaultTerminalKeyboardRows);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(controller.terminalKeyboardRows.single.items, [_esc]);
  });
}
