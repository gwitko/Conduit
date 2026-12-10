import 'dart:async';

import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/sftp/domain/sftp_entry.dart';
import 'package:conduit/features/sftp/domain/sftp_repository.dart';
import 'package:conduit/features/sftp/domain/sftp_session.dart';
import 'package:conduit/features/sftp/presentation/sftp_browser_controller.dart';
import 'package:conduit/features/sftp/presentation/sftp_browser_page.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

class _Attempt {
  _Attempt(this.progress, this.cancelled);
  final SftpProgressCallback? progress;
  final Future<void>? cancelled;
  final result = Completer<SftpSession>();
}

class _Repository implements SftpRepository {
  final attempts = <_Attempt>[];

  @override
  Future<SftpSession> connect(
    SavedHost host, {
    SftpProgressCallback? onProgress,
    Future<void>? cancelled,
  }) {
    final attempt = _Attempt(onProgress, cancelled);
    attempts.add(attempt);
    return attempt.result.future;
  }
}

class _Session extends FakeSftpSession {
  _Session({this.homeResult, this.listResult})
    : super(home: '/home/user', tree: {'/home/user': [], '/': []});
  final Completer<String>? homeResult;
  final resolvedPaths = <String>[];
  final listedPaths = <String>[];
  Completer<List<SftpEntry>>? listResult;

  @override
  Future<String> resolve(String path) {
    resolvedPaths.add(path);
    return homeResult?.future ?? super.resolve(path);
  }

  @override
  Future<List<SftpEntry>> list(String path) {
    listedPaths.add(path);
    return listResult?.future ?? super.list(path);
  }
}

// Broadcast stream cancellation may complete in the real event loop.
Future<void> _flush(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

void main() {
  final host = buildHost('files').copyWith(connectionTimeoutSeconds: 3);

  SftpBrowserController controllerFor(_Repository repository) =>
      SftpBrowserController(
        host: host,
        repository: repository,
        fileExport: RecordingFileExport(),
        connectionTimeout: const Duration(seconds: 30),
      );

  testWidgets('reports each startup stage before becoming ready', (
    tester,
  ) async {
    final repository = _Repository();
    final controller = controllerFor(repository);
    addTearDown(controller.dispose);
    final connecting = controller.connect();
    await _flush(tester);
    expect(controller.connectionStage, SftpConnectionStage.connecting);
    for (final stage in [
      SftpConnectionStage.authenticating,
      SftpConnectionStage.openingSftp,
    ]) {
      repository.attempts.single.progress!(stage);
      expect(controller.connectionStage, stage);
    }
    final home = Completer<String>();
    final listing = Completer<List<SftpEntry>>();
    repository.attempts.single.result.complete(
      _Session(homeResult: home, listResult: listing),
    );
    await _flush(tester);
    expect(controller.connectionStage, SftpConnectionStage.resolvingDirectory);
    home.complete('/home/user');
    await _flush(tester);
    expect(controller.connectionStage, SftpConnectionStage.listingDirectory);
    expect(controller.status, SftpBrowserStatus.connecting);
    listing.complete([]);
    await _flush(tester);
    await connecting;
    expect(controller.status, SftpBrowserStatus.ready);
  });

  testWidgets(
    'startup timeout cancels and closes late sessions; retry ignores old progress',
    (tester) async {
      final repository = _Repository();
      final controller = controllerFor(repository);
      addTearDown(controller.dispose);
      final first = controller.connect();
      await _flush(tester);
      final oldAttempt = repository.attempts.single;
      oldAttempt.progress!(SftpConnectionStage.authenticating);
      var cancelled = false;
      unawaited(oldAttempt.cancelled!.then((_) => cancelled = true));
      await tester.pump(const Duration(seconds: 31));
      await _flush(tester);
      await first;
      expect(cancelled, isTrue);
      expect(controller.status, SftpBrowserStatus.failed);
      expect(controller.connectionStage, SftpConnectionStage.authenticating);
      expect(controller.timedOutAfter, const Duration(seconds: 30));

      final retry = controller.connect();
      await _flush(tester);
      oldAttempt.progress!(SftpConnectionStage.openingSftp);
      expect(controller.connectionStage, SftpConnectionStage.connecting);
      final late = _Session();
      oldAttempt.result.complete(late);
      repository.attempts.last.result.complete(_Session());
      await _flush(tester);
      await retry;
      expect(late.closeCount, 1);
      expect(controller.status, SftpBrowserStatus.ready);
      expect(controller.timedOutAfter, isNull);
    },
  );

  for (final resolving in [true, false]) {
    testWidgets(
      '${resolving ? 'home resolution' : 'initial listing'} timeout closes session and ignores late results',
      (tester) async {
        final repository = _Repository();
        final controller = controllerFor(repository);
        addTearDown(controller.dispose);
        final connecting = controller.connect();
        await _flush(tester);
        final home = resolving ? Completer<String>() : null;
        final listing = resolving ? null : Completer<List<SftpEntry>>();
        final session = _Session(homeResult: home, listResult: listing);
        repository.attempts.single.result.complete(session);
        await _flush(tester);
        final stage = resolving
            ? SftpConnectionStage.resolvingDirectory
            : SftpConnectionStage.listingDirectory;
        expect(controller.connectionStage, stage);
        await tester.pump(const Duration(seconds: 4));
        await _flush(tester);
        await connecting;
        expect(controller.status, SftpBrowserStatus.failed);
        expect(controller.connectionStage, stage);
        expect(controller.timedOutAfter, const Duration(seconds: 3));
        expect(session.closeCount, 1);
        home?.complete('/late');
        listing?.complete([entry(SftpEntryKind.file)]);
        await _flush(tester);
        expect(controller.status, SftpBrowserStatus.failed);
        expect(controller.entries, isEmpty);
      },
    );
  }

  testWidgets(
    'disposal aborts a pending connection and closes its late result',
    (tester) async {
      final repository = _Repository();
      final controller = controllerFor(repository);
      final connecting = controller.connect();
      await _flush(tester);
      controller.dispose();
      await _flush(tester);
      await connecting;
      final session = _Session();
      repository.attempts.single.result.complete(session);
      repository.attempts.single.progress!(SftpConnectionStage.authenticating);
      await _flush(tester);
      expect(session.closeCount, 1);
    },
  );

  testWidgets(
    'retry during home resolution cannot overwrite the new directory',
    (tester) async {
      final repository = _Repository();
      final controller = controllerFor(repository);
      addTearDown(controller.dispose);
      final first = controller.connect();
      await _flush(tester);
      final home = Completer<String>();
      final oldSession = _Session(homeResult: home);
      repository.attempts.first.result.complete(oldSession);
      await _flush(tester);
      final second = controller.connect();
      await _flush(tester);
      repository.attempts.last.result.complete(_Session());
      await _flush(tester);
      await second;
      home.complete('/old');
      await _flush(tester);
      await first;
      expect(controller.status, SftpBrowserStatus.ready);
      expect(controller.path, '/home/user');
      expect(oldSession.closeCount, 1);
    },
  );

  testWidgets('realpath errors still fall back to the root directory', (
    tester,
  ) async {
    final repository = _Repository();
    final controller = controllerFor(repository);
    addTearDown(controller.dispose);
    final connecting = controller.connect();
    await _flush(tester);
    final home = Completer<String>();
    repository.attempts.single.result.complete(_Session(homeResult: home));
    await _flush(tester);
    home.completeError(StateError('realpath unsupported'));
    await _flush(tester);
    await connecting;
    expect(controller.status, SftpBrowserStatus.ready);
    expect(controller.path, '/');
  });

  testWidgets(
    'a refresh timeout releases busy state and ignores a late listing',
    (tester) async {
      final repository = _Repository();
      final controller = controllerFor(repository);
      addTearDown(controller.dispose);
      final connecting = controller.connect();
      await _flush(tester);
      final session = _Session();
      repository.attempts.single.result.complete(session);
      await _flush(tester);
      await connecting;
      final listing = Completer<List<SftpEntry>>();
      session.listResult = listing;
      final refresh = expectLater(
        controller.refresh(),
        throwsA(isA<TimeoutException>()),
      );
      await tester.pump(const Duration(seconds: 4));
      await _flush(tester);
      await refresh;
      expect(controller.busy, isFalse);
      expect(controller.status, SftpBrowserStatus.ready);
      listing.complete([entry(SftpEntryKind.file)]);
      await _flush(tester);
      expect(controller.entries, isEmpty);
    },
  );

  testWidgets('Cancel leaves the browser and closes a late session', (
    tester,
  ) async {
    final repository = _Repository();
    final theme = ThemeController(InMemoryThemePreferences());
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => SftpBrowserPage(
                    host: host,
                    repository: repository,
                    fileExport: RecordingFileExport(),
                    themeController: theme,
                  ),
                ),
              ),
              child: const Text('Open browser'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open browser'));
    await _flush(tester);
    var cancelled = false;
    unawaited(
      repository.attempts.single.cancelled!.then((_) => cancelled = true),
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await _flush(tester);
    expect(find.text('Open browser'), findsOneWidget);
    expect(cancelled, isTrue);
    final late = _Session();
    repository.attempts.single.result.complete(late);
    await _flush(tester);
    expect(late.closeCount, 1);
  });

  testWidgets('refresh shows a timeout instead of an unhandled error', (
    tester,
  ) async {
    final repository = _Repository();
    final theme = ThemeController(InMemoryThemePreferences());
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SftpBrowserPage(
          host: host,
          repository: repository,
          fileExport: RecordingFileExport(),
          themeController: theme,
        ),
      ),
    );
    await _flush(tester);
    final session = _Session();
    repository.attempts.single.result.complete(session);
    await _flush(tester);
    session.listResult = Completer<List<SftpEntry>>();
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pump(const Duration(seconds: 4));
    await _flush(tester);
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(
      find.text(l10n.sftpTimeoutAtStage(3, l10n.sftpReadingDirectory)),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await _flush(tester);
  });

  for (final locale in [const Locale('en'), const Locale('zh')]) {
    testWidgets(
      'browser shows localized startup stages and timeout in ${locale.languageCode}',
      (tester) async {
        final l10n = lookupAppLocalizations(locale);
        final repository = _Repository();
        final theme = ThemeController(InMemoryThemePreferences());
        addTearDown(theme.dispose);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SftpBrowserPage(
              host: host,
              repository: repository,
              fileExport: RecordingFileExport(),
              themeController: theme,
            ),
          ),
        );
        await _flush(tester);
        expect(find.text(l10n.sftpConnecting), findsOneWidget);
        expect(find.text(l10n.actionCancel), findsOneWidget);
        final attempt = repository.attempts.single;
        attempt.progress!(SftpConnectionStage.authenticating);
        await tester.pump();
        expect(find.text(l10n.sftpAuthenticating), findsOneWidget);
        attempt.progress!(SftpConnectionStage.openingSftp);
        await tester.pump();
        expect(find.text(l10n.sftpStartingSubsystem), findsOneWidget);
        final session = _Session(homeResult: Completer<String>());
        attempt.result.complete(session);
        await _flush(tester);
        expect(find.text(l10n.sftpResolvingDirectory), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await _flush(tester);
        expect(
          find.text(l10n.sftpTimeoutAtStage(3, l10n.sftpResolvingDirectory)),
          findsOneWidget,
        );
        expect(find.text(l10n.actionRetry), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(session.closeCount, 1);
        await tester.tap(find.text(l10n.sftpDiagnostics));
        await tester.pumpAndSettle();
        expect(find.byType(SelectableText), findsOneWidget);
        final diagnosticText = tester
            .widget<SelectableText>(find.byType(SelectableText))
            .data!;
        expect(diagnosticText, contains(l10n.sftpStartingSubsystem));
        expect(diagnosticText, contains(l10n.sftpResolvingDirectory));
        await tester.tap(find.text(l10n.actionCancel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.actionRetry));
        await _flush(tester);
        expect(repository.attempts, hasLength(2));
        expect(find.text(l10n.sftpConnecting), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await _flush(tester);
      },
    );
  }
}
