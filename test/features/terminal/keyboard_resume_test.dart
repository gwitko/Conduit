import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_page.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../../support/test_doubles.dart';

class _NoopWakelock extends WakelockPlusPlatformInterface {
  @override
  Future<void> toggle({required bool enable}) async {}

  @override
  Future<bool> get enabled async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WakelockPlusPlatformInterface.instance = _NoopWakelock();

  Future<void> openTerminal(WidgetTester tester) async {
    final session = TrackableTerminalSession();
    final workspace = TerminalWorkspaceController(
      ImmediateTerminalRepository(session),
    );
    final themeController = ThemeController(InMemoryThemePreferences());
    final controller = workspace.open(buildHost('h1'));
    await tester.runAsync(controller.connect);
    addTearDown(workspace.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TerminalPage(
          workspace: workspace,
          themeController: themeController,
          sftpRepository: FakeSftpRepository(
            FakeSftpSession(home: '/home/u', tree: {'/home/u': []}),
          ),
          uploadManifestRepository: InMemoryUploadManifest(),
        ),
      ),
    );
    await tester.pump();
    await themeController.setTerminalKeyboardRows(const [
      TerminalKeyboardRow(
        items: [TerminalKeyboardItem.builtIn(TerminalKeyboardAction.compose)],
      ),
    ]);
    await tester.pump();
  }

  Future<void> openCompose(WidgetTester tester) async {
    await openTerminal(tester);
    await tester.tap(find.text('Compose'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
  }

  /// Switches to another app and back, as Android reports it.
  Future<void> leaveAndReturn(WidgetTester tester) async {
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  bool showRequested(WidgetTester tester) =>
      tester.testTextInput.log.any((call) => call.method == 'TextInput.show');

  testWidgets('the keyboard comes back with compose after an app switch', (
    tester,
  ) async {
    await openCompose(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    // Android hides the keyboard on the way out.
    tester.view.viewInsets = FakeViewPadding.zero;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.testTextInput.log.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();

    expect(showRequested(tester), isTrue);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isTrue);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('leaving again before the keyboard has risen keeps it wanted', (
    tester,
  ) async {
    await openCompose(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    for (final state in const [
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(showRequested(tester), isTrue);
    tester.testTextInput.log.clear();

    // Away again before the keyboard has reported any height.
    await leaveAndReturn(tester);
    await tester.pump();

    expect(showRequested(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a keyboard dismissed after it came back stays hidden', (
    tester,
  ) async {
    await openCompose(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await leaveAndReturn(tester);
    await tester.pump();
    expect(showRequested(tester), isTrue);

    // The keyboard rises, then the user puts it away.
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    tester.testTextInput.log.clear();

    await leaveAndReturn(tester);
    await tester.pump();

    expect(showRequested(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('the keyboard comes back with the terminal after an app switch', (
    tester,
  ) async {
    await openTerminal(tester);
    final terminalFocus = FocusManager.instance.primaryFocus;
    expect(terminalFocus, isNotNull);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    tester.testTextInput.log.clear();
    await leaveAndReturn(tester);
    await tester.pump();

    expect(showRequested(tester), isTrue);
    expect(FocusManager.instance.primaryFocus, same(terminalFocus));
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a keyboard hidden before the switch stays hidden', (
    tester,
  ) async {
    await openCompose(tester);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    tester.testTextInput.log.clear();

    await leaveAndReturn(tester);
    await tester.pump();

    expect(showRequested(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 300));
  });
}
