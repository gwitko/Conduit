import 'dart:convert';

import 'package:conduit/core/theme/terminal_appearance.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/terminal/presentation/terminal_page.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  const channel = MethodChannel('conduit/app_info');

  Future<TrackableTerminalSession> openCompose(
    WidgetTester tester, {
    required bool recognizer,
    bool tapCompose = true,
    bool composeVoiceButton = true,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      return switch (call.method) {
        'voiceInputAvailable' => recognizer,
        'voiceInput' => 'git status',
        _ => null,
      };
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final session = TrackableTerminalSession();
    final workspace = TerminalWorkspaceController(
      ImmediateTerminalRepository(session),
    );
    final themeController = ThemeController(InMemoryThemePreferences());
    await themeController.setComposeVoiceButton(composeVoiceButton);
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
        items: [
          TerminalKeyboardItem.builtIn(TerminalKeyboardAction.compose),
          TerminalKeyboardItem.builtIn(TerminalKeyboardAction.voice),
        ],
      ),
    ]);
    await tester.pump();
    if (tapCompose) {
      await tester.tap(find.text('Compose'));
      await tester.pump();
      await tester.pump();
    }
    return session;
  }

  testWidgets('dictation lands in the compose field for review', (
    tester,
  ) async {
    final session = await openCompose(tester, recognizer: true);
    await tester.enterText(find.byType(TextField), 'echo');
    await tester.tap(find.byTooltip('Voice input'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'echo git status');
    // Nothing is sent until the user does.
    expect(session.sent.map(utf8.decode).join(), isNot(contains('git')));
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('no mic without a speech recognizer', (tester) async {
    await openCompose(tester, recognizer: false);
    expect(find.byTooltip('Voice input'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('no mic in compose when the setting is off', (tester) async {
    await openCompose(tester, recognizer: true, composeVoiceButton: false);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Voice input'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('the voice key opens compose with the dictation as a draft', (
    tester,
  ) async {
    final session = await openCompose(
      tester,
      recognizer: true,
      tapCompose: false,
    );
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.byIcon(Icons.mic_none_rounded));
    await tester.pump();
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'git status');
    expect(session.sent.map(utf8.decode).join(), isNot(contains('git')));
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('the voice key says so when no recognizer is installed', (
    tester,
  ) async {
    await openCompose(tester, recognizer: false, tapCompose: false);

    await tester.tap(find.byIcon(Icons.mic_none_rounded));
    await tester.pump();
    await tester.pump();

    expect(find.text('No voice input app is installed.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the terminal header opens the key row editor', (tester) async {
    await openCompose(tester, recognizer: false, tapCompose: false);

    await tester.tap(find.byTooltip('Edit keys'));
    await tester.pumpAndSettle();

    expect(find.text('Key rows'), findsOneWidget);
  });
}
