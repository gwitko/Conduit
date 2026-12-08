import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_card.dart';
import 'package:conduit/features/terminal/presentation/terminal_home_widget.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

void main() {
  testWidgets('pins a home screen shortcut for a machine (#163)', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('test/host-shortcuts');
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return switch (call.method) {
        'canPinShortcut' => true,
        'pinShortcut' => true,
        'takePendingOpens' => <String>[],
        _ => null,
      };
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    final homeWidget = TerminalHomeWidget(
      TerminalWorkspaceController(NoNetworkTerminalRepository()),
      ThemeController(InMemoryThemePreferences()),
      HostsController(FakeHostsRepository()),
      channel,
    );
    expect(homeWidget.canPinShortcut, isFalse);
    await homeWidget.start();
    expect(homeWidget.canPinShortcut, isTrue);

    final host = buildHost('box');
    expect(await homeWidget.pinShortcut(host), isTrue);
    final pin = calls.singleWhere((call) => call.method == 'pinShortcut');
    expect(pin.arguments, {'hostId': host.id, 'name': host.name});
    homeWidget.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the menu offers the shortcut only when supported', (
    tester,
  ) async {
    Future<void> pumpCard({required bool canAdd}) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HostCard(
            host: buildHost('box'),
            active: false,
            selectedTag: null,
            onConnect: () {},
            onAction: (_) {},
            onTagTap: (_) {},
            canAddToHomeScreen: canAdd,
          ),
        ),
      ),
    );

    await pumpCard(canAdd: true);
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Add to home screen'), findsOneWidget);

    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await pumpCard(canAdd: false);
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Add to home screen'), findsNothing);
  });
}
