import 'dart:convert';

import 'package:conduit/core/app_failure.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:conduit/features/hosts/data/dartssh2_ssh_key_service.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/hosts/presentation/host_form_page.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/hosts/presentation/keychain_controller.dart';
import 'package:conduit/features/hosts/presentation/keys_page.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/domain/cert_authority.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

class _MemoryKeys implements SavedKeysRepository {
  List<SavedKey> persisted = [];
  bool failLoad = false;
  int saves = 0;

  @override
  Future<List<SavedKey>> loadKeys() async {
    if (failLoad) throw const FormatException('corrupt');
    return List.of(persisted);
  }

  @override
  Future<void> saveKeys(List<SavedKey> keys) async {
    saves++;
    persisted = List.of(keys);
  }
}

class _NoTrustedKeys implements HostKeyVerifier {
  @override
  Future<List<HostKeyRecord>> loadTrustedKeys() async => const [];

  @override
  Future<void> saveTrustedKeys(List<HostKeyRecord> records) async {}

  @override
  Future<void> removeTrustedKey(String host, int port) async {}

  @override
  Future<List<CertAuthority>> loadCertAuthorities() async => const [];

  @override
  Future<void> saveCertAuthorities(List<CertAuthority> authorities) async {}

  @override
  Future<bool> verify({
    required String host,
    required int port,
    required String type,
    required String fingerprint,
  }) async => true;
}

const _keyService = Dartssh2SshKeyService();
final _pemA = _keyService.generateEd25519(comment: 'a').privateKeyPem;
final _pemB = _keyService.generateEd25519(comment: 'b').privateKeyPem;

SavedHost _keyHost(
  String id, {
  String pem = '',
  List<String> keyIds = const [],
}) => SavedHost(
  id: id,
  name: 'Host $id',
  host: '10.0.0.1',
  port: 22,
  username: 'me',
  authMethod: SshAuthMethod.privateKey,
  privateKey: pem,
  keyIds: keyIds,
);

Future<(HostsController, KeychainController, _MemoryKeys, FakeHostsRepository)>
_setUp(List<SavedHost> hosts, {List<SavedKey> keys = const []}) async {
  final hostsRepo = FakeHostsRepository()..persisted = List.of(hosts);
  final hostsController = HostsController(hostsRepo);
  await hostsController.load();
  final keysRepo = _MemoryKeys()..persisted = List.of(keys);
  final keychain = KeychainController(keysRepo, hostsController);
  await keychain.load();
  return (hostsController, keychain, keysRepo, hostsRepo);
}

void main() {
  _formTests();
  _pageTests();

  group('KeychainController (#158)', () {
    test('imports identical machine keys as one shared key', () async {
      final (hosts, keychain, keysRepo, _) = await _setUp([
        _keyHost('a', pem: _pemA),
        _keyHost('b', pem: _pemA),
        _keyHost('c', pem: _pemB),
        buildHost('password-host'),
      ]);

      expect(await keychain.importFromMachines(), 2);

      expect(keysRepo.persisted, hasLength(2));
      final byHost = {for (final host in hosts.hosts) host.id: host};
      expect(byHost['a']!.privateKey, isEmpty);
      expect(byHost['a']!.keyIds, byHost['b']!.keyIds);
      expect(byHost['a']!.keyIds, hasLength(1));
      expect(byHost['c']!.keyIds.single, isNot(byHost['a']!.keyIds.single));
      expect(byHost['password-host']!.keyIds, isEmpty);
      expect(byHost['password-host']!.password, 'pw');
      expect(keychain.machinesUsing(byHost['a']!.keyIds.single), hasLength(2));

      // Running it again finds nothing new to import.
      expect(await keychain.importFromMachines(), 0);
      expect(keysRepo.persisted, hasLength(2));
    });

    test('imports hardware key stubs, deduplicated across machines', () async {
      const stub = HardwareKeyEntry(id: 'x', privateKey: 'STUB', label: 'Yubi');
      SavedHost hw(String id) => SavedHost(
        id: id,
        name: id,
        host: 'h',
        port: 22,
        username: 'me',
        authMethod: SshAuthMethod.hardwareKey,
        hardwareKeys: const [stub],
      );
      final (hosts, keychain, keysRepo, _) = await _setUp([hw('a'), hw('b')]);

      expect(await keychain.importFromMachines(), 1);
      final key = keysRepo.persisted.single;
      expect(key.kind, SavedKeyKind.hardwareKey);
      expect(key.name, 'Yubi');
      for (final host in hosts.hosts) {
        expect(host.hardwareKeys, isEmpty);
        expect(host.keyIds, [key.id]);
        expect(host.isValid, isTrue);
      }
    });

    test(
      'setMachines only attaches to machines of the matching kind',
      () async {
        final key = SavedKey(
          id: 'k',
          name: 'Laptop',
          kind: SavedKeyKind.privateKey,
          privateKey: _pemA,
        );
        final (hosts, keychain, _, _) = await _setUp(
          [_keyHost('a', pem: _pemB), _keyHost('b'), buildHost('pw')],
          keys: [key],
        );

        await keychain.setMachines('k', {'a', 'b', 'pw'});
        expect(keychain.machinesUsing('k').map((h) => h.id), ['a', 'b']);

        await keychain.setMachines('k', {'b'});
        expect(keychain.machinesUsing('k').map((h) => h.id), ['b']);
        expect(hosts.hosts.firstWhere((h) => h.id == 'a').privateKey, _pemB);
      },
    );

    test('rotating a key changes it for every machine using it', () async {
      final key = SavedKey(
        id: 'k',
        name: 'Laptop',
        kind: SavedKeyKind.privateKey,
        privateKey: _pemA,
      );
      final (_, keychain, keysRepo, _) = await _setUp(
        [
          _keyHost('a', keyIds: ['k']),
          _keyHost('b', keyIds: ['k']),
        ],
        keys: [key],
      );

      await keychain.save(key.copyWith(privateKey: _pemB, name: 'New'));

      expect(keysRepo.persisted.single.privateKey, _pemB);
      expect(keychain.byId('k')!.name, 'New');
      expect(keychain.machinesUsing('k'), hasLength(2));
    });

    test('delete removes the key from its machines first', () async {
      final key = SavedKey(
        id: 'k',
        name: 'Old',
        kind: SavedKeyKind.privateKey,
        privateKey: _pemA,
      );
      final (hosts, keychain, keysRepo, _) = await _setUp(
        [
          _keyHost('a', pem: _pemB, keyIds: ['k', 'other']),
        ],
        keys: [key],
      );

      await keychain.delete('k');

      expect(keysRepo.persisted, isEmpty);
      expect(hosts.hosts.single.keyIds, ['other']);
    });

    test('a keychain that failed to load refuses to write', () async {
      final hostsController = HostsController(FakeHostsRepository());
      await hostsController.load();
      final keysRepo = _MemoryKeys()..failLoad = true;
      final keychain = KeychainController(keysRepo, hostsController);
      await keychain.load();

      expect(keychain.isLoaded, isFalse);
      expect(keychain.errorMessage, isNotNull);
      await expectLater(
        keychain.save(
          SavedKey(
            id: 'k',
            name: 'x',
            kind: SavedKeyKind.privateKey,
            privateKey: _pemA,
          ),
        ),
        throwsStateError,
      );
      expect(keysRepo.saves, 0);
    });
  });

  group('SshClientFactory with saved keys', () {
    final keys = {
      'a': SavedKey(
        id: 'a',
        name: 'A',
        kind: SavedKeyKind.privateKey,
        privateKey: _pemA,
      ),
      'b': SavedKey(
        id: 'b',
        name: 'B',
        kind: SavedKeyKind.privateKey,
        privateKey: _pemB,
      ),
    };

    test('offers inline and referenced keys together', () {
      final factory = SshClientFactory(NoopVerifier(), resolveKey: keys.get);
      final identities = factory.identitiesForTesting(
        _keyHost('h', pem: _pemA, keyIds: ['b']),
      );
      expect(identities, hasLength(2));
    });

    test('uses only referenced keys when the machine stores none', () {
      final factory = SshClientFactory(NoopVerifier(), resolveKey: keys.get);
      expect(
        factory.identitiesForTesting(_keyHost('h', keyIds: ['a', 'b'])),
        hasLength(2),
      );
    });

    test('explains a deleted saved key', () {
      final factory = SshClientFactory(NoopVerifier(), resolveKey: keys.get);
      expect(
        () => factory.identitiesForTesting(_keyHost('h', keyIds: ['gone'])),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  test('keyIds survive a JSON round trip', () {
    final host = _keyHost('h', keyIds: ['a', 'b']);
    expect(SavedHost.fromJson(host.toJson()).keyIds, ['a', 'b']);
    expect(SavedHost.fromJson(const {'id': 'x'}).keyIds, isEmpty);
    expect(host.isValid, isTrue);
    expect(_keyHost('h').isValid, isFalse);
  });

  test('backups carry the keychain only when secrets are included', () async {
    final key = SavedKey(
      id: 'k',
      name: 'Laptop',
      kind: SavedKeyKind.privateKey,
      privateKey: _pemA,
    );
    final (hosts, keychain, _, _) = await _setUp(
      [
        _keyHost('a', keyIds: ['k']),
      ],
      keys: [key],
    );
    final theme = ThemeController(InMemoryThemePreferences());
    await theme.load();
    final service = AppBackupService(
      hostsController: hosts,
      keychainController: keychain,
      themeController: theme,
      hostKeyVerifier: _NoTrustedKeys(),
    );

    final plain =
        jsonDecode(
              utf8.decode(await service.exportBackup(includeSecrets: false)),
            )
            as Map<String, Object?>;
    expect((plain['payload']! as Map).containsKey('savedKeys'), isFalse);

    const password = 'Correct-Horse-9-battery';
    final secret = await service.exportBackup(
      includeSecrets: true,
      password: password,
    );

    // Restore into an empty install.
    final (freshHosts, freshKeychain, _, _) = await _setUp(const []);
    final restore = AppBackupService(
      hostsController: freshHosts,
      keychainController: freshKeychain,
      themeController: theme,
      hostKeyVerifier: _NoTrustedKeys(),
    );
    await restore.importBackup(secret, password: password);
    expect(freshKeychain.byId('k')?.privateKey, _pemA);
    expect(freshHosts.hosts.single.keyIds, ['k']);
  });
}

void _formTests() {
  testWidgets('a machine can use a saved key instead of its own (#158)', (
    tester,
  ) async {
    final key = SavedKey(
      id: 'k',
      name: 'Laptop key',
      kind: SavedKeyKind.privateKey,
      privateKey: _pemA,
    );
    const host = SavedHost(
      id: 'h',
      name: 'Box',
      host: 'example.com',
      port: 22,
      username: 'me',
      authMethod: SshAuthMethod.privateKey,
    );
    SavedHost? saved;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                saved = await Navigator.of(context).push<SavedHost>(
                  MaterialPageRoute(
                    builder: (_) => HostFormPage(host: host, savedKeys: [key]),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // With no key of its own and none picked, saving is refused.
    final save = find.text('Save changes');
    final scrollable = find.byType(Scrollable).first;
    Future<void> tapSave() async {
      await tester.scrollUntilVisible(save, 300, scrollable: scrollable);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
    }

    await tapSave();
    expect(saved, isNull);

    final chip = find.widgetWithText(FilterChip, 'Laptop key');
    await tester.scrollUntilVisible(chip, -300, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tapSave();

    expect(saved, isNotNull);
    expect(saved!.keyIds, ['k']);
    expect(saved!.privateKey, isEmpty);
  });
}

void _pageTests() {
  testWidgets('Keys page lists keys and imports machine keys', (tester) async {
    final (hosts, keychain, keysRepo, _) = await _setUp(
      [_keyHost('a', pem: _pemA), _keyHost('b', pem: _pemA)],
      keys: [
        SavedKey(
          id: 'k',
          name: 'Laptop key',
          kind: SavedKeyKind.privateKey,
          privateKey: _pemB,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: KeysPage(keychain: keychain, hosts: hosts),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laptop key'), findsOneWidget);
    expect(find.textContaining('Not used yet'), findsOneWidget);
    expect(find.text("Move my machines' keys here"), findsOneWidget);

    await tester.tap(find.text("Move my machines' keys here"));
    await tester.pumpAndSettle();

    expect(keysRepo.persisted, hasLength(2));
    expect(find.textContaining('Used by 2 machines'), findsOneWidget);
    expect(find.text("Move my machines' keys here"), findsNothing);
  });

  testWidgets(
    'asking before every use is off until switched on, and is saved',
    (tester) async {
      SavedKey? saved;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => saved = await Navigator.of(context).push(
                MaterialPageRoute<SavedKey>(
                  builder: (_) => SavedKeyEditorPage(
                    keyService: _keyService,
                    initial: SavedKey(
                      id: 'k',
                      name: 'Phone key',
                      kind: SavedKeyKind.privateKey,
                      privateKey: _pemA,
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final toggle = find.byType(SwitchListTile);
      await tester.scrollUntilVisible(
        toggle,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      // Checking the key runs in an isolate, outside the fake clock.
      await tester.runAsync(() async {
        await tester.tap(find.text('Save'));
        await Future<void>.delayed(const Duration(seconds: 1));
      });
      await tester.pumpAndSettle();

      expect(saved!.requireApproval, isTrue);
      expect(SavedKey.fromJson(saved!.toJson())!.requireApproval, isTrue);
      expect(
        SavedKey.fromJson(
          saved!.toJson()..remove('requireApproval'),
        )!.requireApproval,
        isFalse,
      );
    },
  );
}

extension on Map<String, SavedKey> {
  SavedKey? get(String id) => this[id];
}
