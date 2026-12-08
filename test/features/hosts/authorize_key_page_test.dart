import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/presentation/authorize_key_page.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/terminal/data/authorized_keys_installer.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

const _key =
    'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl phone';

class _FakeInstaller implements AuthorizedKeysInstaller {
  final calls = <String>[];

  @override
  Future<AuthorizeKeyResult> install(SavedHost host, String publicKey) async {
    calls.add('${host.id} $publicKey');
    return host.id == 'db'
        ? AuthorizeKeyResult.alreadyPresent
        : AuthorizeKeyResult.added;
  }
}

void main() {
  testWidgets('adds a pasted key to the chosen machines (#135)', (
    tester,
  ) async {
    final repository = FakeHostsRepository()
      ..persisted = [buildHost('web'), buildHost('db'), buildHost('skip')];
    final hosts = HostsController(repository);
    await hosts.load();
    final installer = _FakeInstaller();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AuthorizeKeyPage(hosts: hosts, installer: installer),
      ),
    );

    FilledButton addButton() =>
        tester.widget<FilledButton>(find.byType(FilledButton));

    await tester.enterText(find.byType(TextField), 'not a key');
    await tester.pump();
    expect(find.textContaining('Paste an OpenSSH public key'), findsOneWidget);

    await tester.enterText(find.byType(TextField), _key);
    await tester.pump();
    expect(addButton().onPressed, isNull); // no machine chosen yet

    final names = [for (final host in hosts.hosts) host.name];
    await tester.tap(
      find.text(names[hosts.hosts.indexWhere((h) => h.id == 'web')]),
    );
    await tester.tap(
      find.text(names[hosts.hosts.indexWhere((h) => h.id == 'db')]),
    );
    await tester.pump();
    expect(find.text('Add to 2 machines'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(installer.calls, unorderedEquals(['web $_key', 'db $_key']));
    expect(find.text('Added to authorized_keys'), findsOneWidget);
    expect(find.text('Already in authorized_keys'), findsOneWidget);
  });
}
