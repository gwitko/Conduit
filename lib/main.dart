import 'dart:async';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/l10n/locale_controller.dart';
import 'package:conduit/core/l10n/locale_preferences_repository.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/app_theme.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/core/theme/theme_preferences_repository.dart';
import 'package:conduit/features/app_lock/data/local_app_authenticator.dart';
import 'package:conduit/features/app_lock/presentation/app_lock_controller.dart';
import 'package:conduit/features/app_lock/presentation/lock_page.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:conduit/features/hosts/data/secure_saved_hosts_repository.dart';
import 'package:conduit/features/hosts/data/secure_saved_keys_repository.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/hosts/presentation/hosts_page.dart';
import 'package:conduit/features/hosts/presentation/keychain_controller.dart';
import 'package:conduit/features/hosts/presentation/ssh_link_controller.dart';
import 'package:conduit/features/local_shell/data/local_terminal_repository.dart';
import 'package:conduit/features/local_shell/local_shell_licenses.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_controller.dart';
import 'package:conduit/features/sftp/data/dart_ssh_sftp_repository.dart';
import 'package:conduit/features/sftp/data/file_picker_file_export.dart';
import 'package:conduit/features/sftp/data/secure_upload_manifest_repository.dart';
import 'package:conduit/features/sftp/domain/file_export.dart';
import 'package:conduit/features/sftp/domain/sftp_repository.dart';
import 'package:conduit/features/sftp/domain/upload_manifest.dart';
import 'package:conduit/features/terminal/data/authorized_keys_installer.dart';
import 'package:conduit/features/terminal/data/connectivity_plus_network.dart';
import 'package:conduit/features/terminal/data/dart_ssh_terminal_repository.dart';
import 'package:conduit/features/terminal/data/mosh_terminal_repository.dart';
import 'package:conduit/features/terminal/data/routing_terminal_repository.dart';
import 'package:conduit/features/terminal/data/secure_host_key_verifier.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_repository.dart';
import 'package:conduit/features/terminal/presentation/host_key_prompt_coordinator.dart';
import 'package:conduit/features/terminal/presentation/terminal_background_keepalive.dart';
import 'package:conduit/features/terminal/presentation/terminal_focus_reporter.dart';
import 'package:conduit/features/terminal/presentation/terminal_home_widget.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerLocalShellLicenses();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  const secureStorage = FlutterSecureStorage();
  final themeController = ThemeController(
    const ThemePreferencesRepository(secureStorage),
  );
  final lockController = AppLockController(LocalAppAuthenticator());
  final localeController = LocaleController(
    const LocalePreferencesRepository(secureStorage),
  );
  final hostsController = HostsController(
    const SecureSavedHostsRepository(secureStorage),
  );
  final keychainController = KeychainController(
    const SecureSavedKeysRepository(secureStorage),
    hostsController,
  );
  SavedHost? resolveBastionHost(String id) {
    for (final host in hostsController.hosts) {
      if (host.id == id) {
        return host;
      }
    }
    return null;
  }

  final promptCoordinator = HostKeyPromptCoordinator();
  final hostKeyVerifier = SecureHostKeyVerifier(
    secureStorage,
    promptCoordinator,
  );
  final localShellController = LocalShellController();
  final terminalRepository = RoutingTerminalRepository(
    ssh: DartSshTerminalRepository(
      hostKeyVerifier,
      resolveBastionHost: resolveBastionHost,
      resolveKey: keychainController.byId,
    ),
    mosh: MoshTerminalRepository(
      hostKeyVerifier,
      resolveBastionHost: resolveBastionHost,
      resolveKey: keychainController.byId,
    ),
    local: LocalTerminalRepository(
      resolveLaunch: localShellController.requireLaunch,
    ),
  );
  final workspaceController = TerminalWorkspaceController(
    terminalRepository,
    ConnectivityPlusNetwork(),
  );
  final sftpRepository = DartSshSftpRepository(
    hostKeyVerifier,
    resolveBastionHost: resolveBastionHost,
    resolveKey: keychainController.byId,
  );
  const uploadManifestRepository = SecureUploadManifestRepository(
    secureStorage,
  );
  final backupService = AppBackupService(
    hostsController: hostsController,
    keychainController: keychainController,
    themeController: themeController,
    hostKeyVerifier: hostKeyVerifier,
  );
  const fileExport = FilePickerFileExport();
  final sshLinkController = SshLinkController();
  final terminalHomeWidget = TerminalHomeWidget(
    workspaceController,
    themeController,
    hostsController,
  );

  unawaited(themeController.load());
  unawaited(keychainController.load());
  unawaited(localeController.load());

  runApp(
    ConduitApp(
      themeController: themeController,
      localeController: localeController,
      lockController: lockController,
      hostsController: hostsController,
      keychainController: keychainController,
      authorizedKeysInstaller: AuthorizedKeysInstaller(
        SshClientFactory(
          hostKeyVerifier,
          resolveBastionHost: resolveBastionHost,
          resolveKey: keychainController.byId,
        ),
      ),
      terminalRepository: terminalRepository,
      workspaceController: workspaceController,
      localShellController: localShellController,
      hostKeyVerifier: hostKeyVerifier,
      promptCoordinator: promptCoordinator,
      sftpRepository: sftpRepository,
      uploadManifestRepository: uploadManifestRepository,
      backupService: backupService,
      fileExport: fileExport,
      sshLinkController: sshLinkController,
      terminalHomeWidget: terminalHomeWidget,
    ),
  );
}

class ConduitApp extends StatefulWidget {
  const ConduitApp({
    required this.themeController,
    required this.localeController,
    required this.lockController,
    required this.hostsController,
    this.keychainController,
    this.authorizedKeysInstaller,
    required this.terminalRepository,
    required this.workspaceController,
    required this.localShellController,
    required this.hostKeyVerifier,
    required this.promptCoordinator,
    required this.sftpRepository,
    required this.uploadManifestRepository,
    required this.backupService,
    required this.fileExport,
    required this.sshLinkController,
    this.terminalHomeWidget,
    super.key,
  });

  final ThemeController themeController;
  final LocaleController localeController;
  final AppLockController lockController;
  final HostsController hostsController;
  final KeychainController? keychainController;
  final AuthorizedKeysInstaller? authorizedKeysInstaller;
  final SshTerminalRepository terminalRepository;
  final TerminalWorkspaceController workspaceController;
  final LocalShellController localShellController;
  final HostKeyVerifier hostKeyVerifier;
  final HostKeyPromptCoordinator promptCoordinator;
  final SftpRepository sftpRepository;
  final UploadManifestRepository uploadManifestRepository;
  final AppBackupService backupService;
  final FileExport fileExport;
  final SshLinkController sshLinkController;
  final TerminalHomeWidget? terminalHomeWidget;

  @override
  State<ConduitApp> createState() => _ConduitAppState();
}

class _ConduitAppState extends State<ConduitApp> with WidgetsBindingObserver {
  final _backgroundKeepalive = const TerminalBackgroundKeepalive();
  late final _focusReporter = TerminalFocusReporter(widget.workspaceController);
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;
  bool _keepaliveRunning = false;
  int _keepaliveSessionCount = 0;
  bool _notificationPermissionRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.workspaceController.addListener(_syncBackgroundKeepalive);
    widget.themeController.addListener(_syncTerminalPreferences);
    _syncTerminalPreferences();
    unawaited(widget.sshLinkController.start());
    unawaited(widget.terminalHomeWidget?.start());
    _focusReporter.start();
  }

  void _syncTerminalPreferences() {
    widget.workspaceController
      ..setEnterSequence(widget.themeController.terminalEnterSequence)
      ..setCloseOnExit(widget.themeController.closeTabOnExit);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _syncBackgroundKeepalive();

    if (state == AppLifecycleState.resumed) {
      for (final session in widget.workspaceController.sessions) {
        session.forceResize();
      }
    }
  }

  void _syncBackgroundKeepalive() {
    final sessionCount = widget.workspaceController.liveSessionCount;
    _maybeRequestNotificationPermission(sessionCount);
    final shouldRun =
        sessionCount > 0 &&
        (_lifecycleState == AppLifecycleState.hidden ||
            _lifecycleState == AppLifecycleState.paused);

    if (shouldRun == _keepaliveRunning &&
        (!shouldRun || sessionCount == _keepaliveSessionCount)) {
      return;
    }

    _keepaliveRunning = shouldRun;
    _keepaliveSessionCount = shouldRun ? sessionCount : 0;
    unawaited(
      (shouldRun
              ? _backgroundKeepalive.start(sessionCount: sessionCount)
              : _backgroundKeepalive.stop())
          .catchError((_) {
            _keepaliveRunning = !shouldRun;
            _keepaliveSessionCount = 0;
          }),
    );
  }

  void _maybeRequestNotificationPermission(int sessionCount) {
    if (_notificationPermissionRequested ||
        sessionCount == 0 ||
        _lifecycleState != AppLifecycleState.resumed ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _notificationPermissionRequested = true;
    unawaited(
      _backgroundKeepalive.requestNotificationPermission().catchError((_) {}),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.workspaceController.removeListener(_syncBackgroundKeepalive);
    widget.themeController.removeListener(_syncTerminalPreferences);
    _focusReporter.dispose();
    unawaited(_backgroundKeepalive.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.themeController,
        widget.localeController,
      ]),
      builder: (context, _) {
        return MaterialApp(
          title: 'Conduit',
          debugShowCheckedModeBanner: false,
          locale: widget.localeController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.build(
            brightness: Brightness.light,
            palette: widget.themeController.palette,
          ),
          darkTheme: AppTheme.build(
            brightness: Brightness.dark,
            palette: widget.themeController.palette,
          ),
          themeMode: widget.themeController.themeMode,
          builder: (context, child) {
            // Publish the active localizations so layers without a
            // BuildContext can produce localized text.
            AppLocalizationsHolder.install(AppLocalizations.of(context));
            final overlayStyle = AppTheme.systemUiOverlayStyle(
              Theme.of(context).brightness,
            );
            SystemChrome.setSystemUIOverlayStyle(overlayStyle);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  AndroidThreeButtonNavigationBackground(
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
                ],
              ),
            );
          },
          home: ListenableBuilder(
            listenable: widget.lockController,
            builder: (context, _) {
              if (!widget.lockController.isUnlocked) {
                return LockPage(
                  controller: widget.lockController,
                  themeController: widget.themeController,
                );
              }

              return HostsPage(
                hostsController: widget.hostsController,
                keychainController: widget.keychainController,
                authorizedKeysInstaller: widget.authorizedKeysInstaller,
                lockController: widget.lockController,
                terminalRepository: widget.terminalRepository,
                workspaceController: widget.workspaceController,
                localShellController: widget.localShellController,
                themeController: widget.themeController,
                localeController: widget.localeController,
                hostKeyVerifier: widget.hostKeyVerifier,
                promptCoordinator: widget.promptCoordinator,
                sftpRepository: widget.sftpRepository,
                uploadManifestRepository: widget.uploadManifestRepository,
                backupService: widget.backupService,
                fileExport: widget.fileExport,
                sshLinkController: widget.sshLinkController,
                terminalHomeWidget: widget.terminalHomeWidget,
              );
            },
          ),
        );
      },
    );
  }
}
