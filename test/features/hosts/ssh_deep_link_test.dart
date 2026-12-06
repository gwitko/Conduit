import 'package:conduit/core/l10n/locale_controller.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/app_lock/presentation/app_lock_controller.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/ssh_target.dart';
import 'package:conduit/features/hosts/presentation/host_form_page.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/hosts/presentation/ssh_link_controller.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_controller.dart';
import 'package:conduit/features/terminal/presentation/host_key_prompt_coordinator.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:conduit/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

SavedHost buildBox() {
  return const SavedHost(
    id: 'host-1',
    name: 'Build box',
    host: 'example.com',
    port: 2222,
    username: 'alice',
    authMethod: SshAuthMethod.password,
    password: 'secret',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(SshLinkController.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takePendingLinks') {
        return ['ssh://alice@example.com:2222/#Build%20box'];
      }
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> pumpApp(
    WidgetTester tester,
    FakeHostsRepository repository,
  ) async {
    final promptCoordinator = HostKeyPromptCoordinator();
    final verifier = NoopVerifier();
    final themeController = ThemeController(InMemoryThemePreferences());
    final hostsController = HostsController(repository);
    await tester.pumpWidget(
      ConduitApp(
        lockController: AppLockController(AlwaysAuthenticates()),
        themeController: themeController,
        localeController: LocaleController(InMemoryLocalePreferences()),
        hostsController: hostsController,
        terminalRepository: NoNetworkTerminalRepository(),
        workspaceController: TerminalWorkspaceController(
          NoNetworkTerminalRepository(),
        ),
        localShellController: LocalShellController(),
        hostKeyVerifier: verifier,
        promptCoordinator: promptCoordinator,
        sftpRepository: NoNetworkSftpRepository(),
        uploadManifestRepository: InMemoryUploadManifest(),
        backupService: AppBackupService(
          hostsController: hostsController,
          themeController: themeController,
          hostKeyVerifier: verifier,
        ),
        fileExport: RecordingFileExport(),
        sshLinkController: SshLinkController(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('prefills a new machine from an ssh link', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HostFormPage(
          initialTarget: SshTarget.tryParse(
            'ssh://alice@example.com:2222/#Build%20box',
          ),
        ),
      ),
    );

    expect(find.text('New machine'), findsOneWidget);
    expect(find.text('Build box'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('2222'), findsOneWidget);
    expect(find.text('alice'), findsOneWidget);
  });

  testWidgets('falls back to the host name when the link has no label', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HostFormPage(
          initialTarget: SshTarget.tryParse('ssh://example.com'),
        ),
      ),
    );

    expect(find.text('example.com'), findsNWidgets(2));
    expect(find.text('22'), findsOneWidget);
  });

  testWidgets('opens the prefilled form when Conduit receives a link', (
    tester,
  ) async {
    await pumpApp(tester, FakeHostsRepository());

    expect(find.text('New machine'), findsOneWidget);
    expect(find.text('Build box'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('2222'), findsOneWidget);
    expect(find.text('alice'), findsOneWidget);
  });

  testWidgets('offers to connect when the link names a saved machine', (
    tester,
  ) async {
    final repository = FakeHostsRepository()..persisted = [buildBox()];

    await pumpApp(tester, repository);

    expect(find.text('Machine already saved'), findsOneWidget);
    expect(
      find.textContaining(
        'Build box is already saved as alice@example.com:2222',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancelling the offer keeps the saved machine list', (
    tester,
  ) async {
    final repository = FakeHostsRepository()..persisted = [buildBox()];

    await pumpApp(tester, repository);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Machine already saved'), findsNothing);
    expect(find.text('Saved machines'), findsOneWidget);
  });

  testWidgets('a malformed link leaves the machine list alone', (tester) async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takePendingLinks') {
        return ['http://example.com', 'ssh://'];
      }
      return null;
    });

    await pumpApp(tester, FakeHostsRepository());

    expect(find.text('New machine'), findsNothing);
    expect(find.text('Saved machines'), findsOneWidget);
  });
}
