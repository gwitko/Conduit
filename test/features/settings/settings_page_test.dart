import 'package:conduit/core/l10n/locale_controller.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/settings/presentation/settings_page.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

void main() {
  Future<({LocaleController locale, List<String> opened})> pumpSettings(
    WidgetTester tester, {
    bool keychain = true,
  }) async {
    final locale = LocaleController(InMemoryLocalePreferences());
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsPage(
          themeController: ThemeController(InMemoryThemePreferences()),
          localeController: locale,
          onTrustedKeys: () => opened.add('trusted'),
          onKeys: keychain ? () => opened.add('keys') : null,
        ),
      ),
    );
    return (locale: locale, opened: opened);
  }

  testWidgets('lists every settings topic', (tester) async {
    await pumpSettings(tester);
    for (final title in [
      'Language',
      'Appearance',
      'Terminal',
      'Your keys',
      'Known servers',
      'About Conduit',
    ]) {
      await tester.scrollUntilVisible(find.text(title), 100);
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('hides Keys without a keychain', (tester) async {
    await pumpSettings(tester, keychain: false);
    expect(find.text('Your keys'), findsNothing);
    expect(find.text('Known servers'), findsOneWidget);
  });

  testWidgets('security rows hand off to the home screen', (tester) async {
    final setup = await pumpSettings(tester);
    await tester.tap(find.text('Your keys'));
    await tester.tap(find.text('Known servers'));
    expect(setup.opened, ['keys', 'trusted']);
  });

  testWidgets('language is a page and the row shows the choice', (
    tester,
  ) async {
    final setup = await pumpSettings(tester);
    expect(find.text('System default'), findsOneWidget);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(setup.locale.locale?.languageCode, 'zh');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('简体中文'), findsOneWidget);
  });

  testWidgets('appearance and terminal open as pages', (tester) async {
    await pumpSettings(tester);
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('Palette'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminal'));
    await tester.pumpAndSettle();
    expect(find.byType(SegmentedButton<Object?>), findsNothing);
    expect(find.text('Palette'), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
  });
}
