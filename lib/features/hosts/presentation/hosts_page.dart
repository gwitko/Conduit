import 'dart:async';

import 'package:conduit/core/l10n/l10n.dart';
import 'package:conduit/core/l10n/locale_controller.dart';
import 'package:conduit/core/presentation/conduit_brand.dart';
import 'package:conduit/core/presentation/expressive.dart';
import 'package:conduit/core/presentation/system_navigation_insets.dart';
import 'package:conduit/core/theme/theme_controller.dart';
import 'package:conduit/features/app_lock/presentation/app_lock_controller.dart';
import 'package:conduit/features/backup/data/app_backup_service.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_hosts_repository.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/hosts/domain/ssh_target.dart';
import 'package:conduit/features/hosts/presentation/host_form_page.dart';
import 'package:conduit/features/hosts/presentation/hosts_controller.dart';
import 'package:conduit/features/hosts/presentation/keychain_controller.dart';
import 'package:conduit/features/hosts/presentation/keys_page.dart';
import 'package:conduit/features/hosts/presentation/ssh_link_controller.dart';
import 'package:conduit/features/hosts/presentation/widgets/connection_fab.dart';
import 'package:conduit/features/hosts/presentation/widgets/host_card.dart';
import 'package:conduit/features/hosts/presentation/widgets/hosts_hero.dart';
import 'package:conduit/features/hosts/presentation/widgets/message_state.dart';
import 'package:conduit/features/hosts/presentation/widgets/tag_filter_bar.dart';
import 'package:conduit/features/local_shell/domain/local_shell_instance.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_controller.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_instance_page.dart';
import 'package:conduit/features/local_shell/presentation/local_shell_setup_page.dart';
import 'package:conduit/features/local_shell/presentation/widgets/local_shell_section.dart';
import 'package:conduit/features/settings/presentation/settings_page.dart';
import 'package:conduit/features/sftp/domain/file_export.dart';
import 'package:conduit/features/sftp/domain/sftp_repository.dart';
import 'package:conduit/features/sftp/domain/upload_manifest.dart';
import 'package:conduit/features/sftp/presentation/sftp_browser_page.dart';
import 'package:conduit/features/terminal/data/authorized_keys_installer.dart';
import 'package:conduit/features/terminal/domain/host_key_prompt.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_repository.dart';
import 'package:conduit/features/terminal/presentation/host_key_prompt_coordinator.dart';
import 'package:conduit/features/terminal/presentation/host_key_prompt_dialog.dart';
import 'package:conduit/features/terminal/presentation/terminal_home_widget.dart';
import 'package:conduit/features/terminal/presentation/terminal_page.dart';
import 'package:conduit/features/terminal/presentation/terminal_workspace_controller.dart';
import 'package:conduit/features/terminal/presentation/trusted_keys_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

class HostsPage extends StatefulWidget {
  const HostsPage({
    required this.hostsController,
    required this.lockController,
    required this.terminalRepository,
    required this.workspaceController,
    required this.localShellController,
    required this.themeController,
    required this.localeController,
    required this.hostKeyVerifier,
    required this.promptCoordinator,
    required this.sftpRepository,
    required this.uploadManifestRepository,
    required this.backupService,
    required this.fileExport,
    required this.sshLinkController,
    this.terminalHomeWidget,
    this.keychainController,
    this.authorizedKeysInstaller,
    super.key,
  });

  final HostsController hostsController;
  final AppLockController lockController;
  final SshTerminalRepository terminalRepository;
  final TerminalWorkspaceController workspaceController;
  final LocalShellController localShellController;
  final ThemeController themeController;
  final LocaleController localeController;
  final HostKeyVerifier hostKeyVerifier;
  final HostKeyPromptCoordinator promptCoordinator;
  final SftpRepository sftpRepository;
  final UploadManifestRepository uploadManifestRepository;
  final AppBackupService backupService;
  final FileExport fileExport;
  final SshLinkController sshLinkController;
  final TerminalHomeWidget? terminalHomeWidget;

  /// The shared keychain (#158); without it the Keys page is hidden.
  final KeychainController? keychainController;
  final AuthorizedKeysInstaller? authorizedKeysInstaller;

  @override
  State<HostsPage> createState() => _HostsPageState();
}

class _HostsPageState extends State<HostsPage> {
  final _searchController = TextEditingController();
  final _hostsLoaded = Completer<void>();
  bool _terminalPageOpen = false;
  bool _showingHostKeyPrompt = false;
  bool _handlingSshLink = false;
  bool _handlingWidgetOpen = false;
  String _query = '';
  String? _selectedTag;
  bool _fabExtended = true;

  /// Shrinks the New machine button while scrolling down the list and
  /// extends it again when scrolling back up.
  bool _handleScroll(UserScrollNotification notification) {
    if (notification.depth != 0) return false;
    final extend = switch (notification.direction) {
      ScrollDirection.reverse => false,
      ScrollDirection.forward => true,
      ScrollDirection.idle => _fabExtended,
    };
    if (extend != _fabExtended) setState(() => _fabExtended = extend);
    return false;
  }

  @override
  void initState() {
    super.initState();
    widget.sshLinkController.addListener(_handleSshLinks);
    widget.terminalHomeWidget?.addListener(_handleHomeWidgetChanged);
    _canPinShortcut = widget.terminalHomeWidget?.canPinShortcut ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadHosts());
      unawaited(widget.localShellController.refresh());
      _handlePromptChanged();
    });
    widget.promptCoordinator.addListener(_handlePromptChanged);
  }

  @override
  void dispose() {
    widget.sshLinkController.removeListener(_handleSshLinks);
    widget.terminalHomeWidget?.removeListener(_handleHomeWidgetChanged);
    widget.promptCoordinator.removeListener(_handlePromptChanged);
    widget.promptCoordinator.rejectAll();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHosts() async {
    await widget.hostsController.load();
    if (!_hostsLoaded.isCompleted) {
      _hostsLoaded.complete();
    }
    if (!mounted) return;
    // A link may have arrived while Conduit was starting or locked.
    await _handleSshLinks();
    await _handleWidgetOpens();
  }

  bool _canPinShortcut = false;

  void _handleHomeWidgetChanged() {
    final canPin = widget.terminalHomeWidget?.canPinShortcut ?? false;
    if (canPin != _canPinShortcut && mounted) {
      setState(() => _canPinShortcut = canPin);
    }
    unawaited(_handleWidgetOpens());
  }

  /// Opens the session behind a tap on the terminal widget or a "waiting"
  /// notification, reconnecting to the saved host if the session is gone.
  Future<void> _handleWidgetOpens() async {
    final homeWidget = widget.terminalHomeWidget;
    if (homeWidget == null || _handlingWidgetOpen || !mounted) return;
    _handlingWidgetOpen = true;
    try {
      await _hostsLoaded.future;
      while (mounted) {
        final hostId = homeWidget.takePendingOpen();
        if (hostId == null) break;
        _openFromWidget(hostId);
      }
    } finally {
      _handlingWidgetOpen = false;
    }
  }

  void _openFromWidget(String hostId) {
    final workspace = widget.workspaceController;
    for (final session in workspace.sessions) {
      if (session.host.id == hostId) {
        workspace.activate(session);
        unawaited(_openTerminalWorkspace());
        return;
      }
    }
    for (final host in widget.hostsController.hosts) {
      if (host.id == hostId) {
        unawaited(_connect(host));
        return;
      }
    }
  }

  Future<void> _handleSshLinks() async {
    if (_handlingSshLink || !mounted) return;
    _handlingSshLink = true;
    try {
      // Match against saved machines only once they are known.
      await _hostsLoaded.future;
      while (mounted) {
        final target = widget.sshLinkController.takePending();
        if (target == null) break;
        await _handleSshTarget(target);
      }
    } finally {
      _handlingSshLink = false;
    }
  }

  Future<void> _handleSshTarget(SshTarget target) async {
    final existing = findSavedHostForTarget(
      widget.hostsController.hosts,
      target,
    );
    if (existing == null) {
      await _pushHostForm(initialTarget: target);
      return;
    }
    if (!mounted) return;
    final connect = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostsAlreadySavedTitle),
        content: Text(
          context.l10n.hostsAlreadySavedBody(existing.name, existing.endpoint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionConnect),
          ),
        ],
      ),
    );
    if (connect == true && mounted) {
      await _openHost(existing);
    }
  }

  void _handlePromptChanged() {
    if (_showingHostKeyPrompt || !mounted) return;
    if (widget.promptCoordinator.current == null) return;
    _showingHostKeyPrompt = true;
    Future<void>.microtask(() async {
      try {
        while (true) {
          final next = widget.promptCoordinator.current;
          if (next == null) break;
          final decision = await _requestHostKeyDecision(next);
          widget.promptCoordinator.resolve(next, decision);
        }
      } finally {
        _showingHostKeyPrompt = false;
      }
    });
  }

  Future<HostKeyDecision> _requestHostKeyDecision(
    HostKeyPromptRequest request,
  ) async {
    if (!mounted) return HostKeyDecision.reject;
    return await showHostKeyPromptDialog(context: context, request: request) ??
        HostKeyDecision.reject;
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.themeController.palette;
    return Scaffold(
      floatingActionButton: ListenableBuilder(
        listenable: widget.hostsController,
        builder: (context, _) {
          final hideFab =
              !widget.hostsController.isLoading &&
              widget.hostsController.errorMessage == null &&
              widget.hostsController.hosts.isEmpty;
          return hideFab
              ? const SizedBox.shrink()
              : ConnectionFab(onTap: _openForm, extended: _fabExtended);
        },
      ),
      body: ConduitBackdrop(
        palette: palette,
        child: SafeArea(
          bottom: shouldApplyBottomSafeArea(context),
          child: RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            onRefresh: widget.hostsController.load,
            child: NotificationListener<UserScrollNotification>(
              onNotification: _handleScroll,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        widget.hostsController,
                        widget.workspaceController,
                      ]),
                      builder: (context, _) {
                        return HostsHero(
                          activeSessionCount:
                              widget.workspaceController.sessions.length,
                          onSettings: _openSettings,
                          onLock: _lock,
                          onOpenSessions: widget.workspaceController.hasSessions
                              ? _openTerminalWorkspace
                              : null,
                          searchController: _searchController,
                          onSearchChanged: (value) =>
                              setState(() => _query = value),
                          searchHasContent:
                              _query.isNotEmpty || _selectedTag != null,
                          onSearchClear: _clearFilters,
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        widget.workspaceController,
                        widget.themeController,
                      ]),
                      builder: (context, _) {
                        if (!widget.themeController.showLocalShell) {
                          return const SizedBox.shrink();
                        }
                        final activeInstanceIds = widget
                            .workspaceController
                            .sessions
                            .map(
                              (session) => localShellInstanceIdFromHostId(
                                session.host.id,
                              ),
                            )
                            .whereType<String>()
                            .toSet();
                        return LocalShellSection(
                          controller: widget.localShellController,
                          activeInstanceIds: activeInstanceIds,
                          onAdd: _openLocalShellSetup,
                          onOpenInstance: _openLocalSession,
                          onManageInstance: _openLocalShellInstance,
                        );
                      },
                    ),
                  ),
                  ListenableBuilder(
                    listenable: Listenable.merge([
                      widget.hostsController,
                      widget.workspaceController,
                    ]),
                    builder: (context, _) => _buildBody(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final controller = widget.hostsController;
    if (controller.isLoading) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (controller.errorMessage != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: MessageState(
          icon: Icons.error_outline,
          title: context.l10n.hostsErrorTitle,
          message: controller.errorMessage!,
          actionLabel: context.l10n.actionRetry,
          onAction: controller.load,
        ),
      );
    }

    if (controller.hosts.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        sliver: SliverList(
          delegate: SliverChildListDelegate.fixed([
            _MachineSectionHeader(count: controller.hosts.length),
            const SizedBox(height: 24),
            MessageState(
              icon: Icons.dns_outlined,
              title: context.l10n.hostsEmptyTitle,
              message: context.l10n.hostsEmptyBody,
              actionLabel: context.l10n.hostFormAdd,
              onAction: _openForm,
            ),
          ]),
        ),
      );
    }

    final filteredHosts = _filteredHosts(controller.sortedHosts);
    final tags = _tagsFor(controller.hosts);
    final isFiltered = _query.trim().isNotEmpty || _selectedTag != null;
    final canReorder =
        controller.sortMode == HostListSortMode.manual && !isFiltered;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MachineSectionHeader(
                  count: controller.hosts.length,
                  trailing: _HostSortMenu(
                    value: controller.sortMode,
                    onChanged: widget.hostsController.setSortMode,
                  ),
                ),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  TagFilterBar(
                    tags: tags,
                    selectedTag: _selectedTag,
                    onSelected: (tag) {
                      setState(() {
                        _selectedTag = _selectedTag == tag ? null : tag;
                      });
                    },
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
          if (filteredHosts.isEmpty)
            SliverToBoxAdapter(
              child: MessageState(
                icon: Icons.search_off,
                title: context.l10n.commonNoMatches,
                message: context.l10n.commonNoMatchesHint,
                actionLabel: context.l10n.actionClear,
                onAction: _clearFilters,
              ),
            )
          else if (canReorder)
            SliverReorderableList(
              itemCount: filteredHosts.length,
              onReorderItem: widget.hostsController.reorderManual,
              proxyDecorator: _reorderProxyDecorator,
              itemBuilder: (context, index) {
                final host = filteredHosts[index];
                return Padding(
                  key: ValueKey(host.id),
                  padding: const EdgeInsets.only(bottom: 3),
                  child: _buildHostCard(
                    host,
                    radius: expressiveGroupRadius(index, filteredHosts.length),
                    dragHandle: ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(Icons.drag_handle_rounded),
                      ),
                    ),
                  ),
                );
              },
            )
          else
            SliverList.list(
              children: [
                for (var i = 0; i < filteredHosts.length; i++) ...[
                  _buildHostCard(
                    filteredHosts[i],
                    radius: expressiveGroupRadius(i, filteredHosts.length),
                  ),
                  const SizedBox(height: 3),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildHostCard(
    SavedHost host, {
    Widget? dragHandle,
    BorderRadius? radius,
  }) {
    return HostCard(
      radius: radius,
      host: host,
      active:
          !host.sftpOnly &&
          widget.workspaceController.sessions.any(
            (session) => session.host.id == host.id,
          ),
      selectedTag: _selectedTag,
      onConnect: () => _openHost(host),
      onAction: (action) => _handleHostAction(action, host),
      onTagTap: (tag) {
        setState(() {
          _selectedTag = _selectedTag == tag ? null : tag;
        });
      },
      dragHandle: dragHandle,
      canAddToHomeScreen: _canPinShortcut,
    );
  }

  Widget _reorderProxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final lift = Curves.easeOut.transform(animation.value);
        return Transform.scale(
          scale: 1 + (0.015 * lift),
          child: Material(
            color: Colors.transparent,
            elevation: 8 * lift,
            shadowColor: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(ExpressiveRadii.groupOuter),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  List<SavedHost> _filteredHosts(List<SavedHost> hosts) {
    final normalizedQuery = _query.trim().toLowerCase();
    return hosts.where((host) {
      final matchesTag =
          _selectedTag == null || host.tags.contains(_selectedTag);
      final matchesQuery =
          normalizedQuery.isEmpty ||
          host.name.toLowerCase().contains(normalizedQuery) ||
          host.host.toLowerCase().contains(normalizedQuery) ||
          host.username.toLowerCase().contains(normalizedQuery) ||
          host.tags.any((tag) => tag.toLowerCase().contains(normalizedQuery));
      return matchesTag && matchesQuery;
    }).toList();
  }

  List<String> _tagsFor(List<SavedHost> hosts) {
    final tags = <String>{};
    for (final host in hosts) {
      for (final tag in host.tags) {
        final trimmed = tag.trim();
        if (trimmed.isNotEmpty) tags.add(trimmed);
      }
    }
    final list = tags.toList();
    list.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedTag = null;
    });
  }

  Future<void> _openTerminalWorkspace() async {
    if (_terminalPageOpen) return;
    _terminalPageOpen = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TerminalPage(
          workspace: widget.workspaceController,
          themeController: widget.themeController,
          sftpRepository: widget.sftpRepository,
          uploadManifestRepository: widget.uploadManifestRepository,
        ),
      ),
    );
    _terminalPageOpen = false;
  }

  Future<void> _openLocalShellSetup() async {
    final request = await Navigator.of(context).push<LocalShellSetupRequest>(
      MaterialPageRoute(
        builder: (_) =>
            LocalShellSetupPage(controller: widget.localShellController),
      ),
    );
    if (request == null) return;
    unawaited(
      widget.localShellController.installNew(
        request.distroId,
        name: request.name,
      ),
    );
  }

  void _openLocalShellInstance(LocalShellInstance instance) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocalShellInstancePage(
          controller: widget.localShellController,
          instanceId: instance.id,
          onOpenSession: (instance) =>
              _openLocalSession(instance, forceNew: true),
          onCloseSessions: _closeLocalSession,
        ),
      ),
    );
  }

  Future<void> _openLocalSession(
    LocalShellInstance instance, {
    bool forceNew = false,
  }) async {
    if (widget.localShellController.sharedStorageFeatureEnabled &&
        !widget.localShellController.sharedStorageAccessGranted) {
      await widget.localShellController.requestSharedStorageAccess();
      if (!widget.localShellController.sharedStorageAccessGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.hostsGrantFileAccess)),
        );
        return;
      }
    }
    final existing = widget.workspaceController.sessions
        .where(
          (session) =>
              localShellInstanceIdFromHostId(session.host.id) == instance.id,
        )
        .toList();
    if (!forceNew && existing.isNotEmpty) {
      widget.workspaceController.activate(existing.first);
    } else {
      widget.workspaceController.open(
        widget.localShellController.localHost(
          instance,
          sessionNumber: existing.length + 1,
        ),
      );
    }
    unawaited(widget.localShellController.markOpened(instance.id));
    if (!mounted) return;
    await _openTerminalWorkspace();
  }

  Future<void> _closeLocalSession(String instanceId) async {
    final sessions = widget.workspaceController.sessions.where(
      (session) =>
          localShellInstanceIdFromHostId(session.host.id) == instanceId,
    );
    for (final session in List.of(sessions)) {
      await widget.workspaceController.close(session);
    }
  }

  Future<void> _openKeys() async {
    final keychain = widget.keychainController;
    if (keychain == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KeysPage(
          keychain: keychain,
          hosts: widget.hostsController,
          installer: widget.authorizedKeysInstaller,
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          themeController: widget.themeController,
          localeController: widget.localeController,
          backupService: widget.backupService,
          onTrustedKeys: _openTrustedKeys,
          onKeys: widget.keychainController == null ? null : _openKeys,
        ),
      ),
    );
  }

  Future<void> _openTrustedKeys() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrustedKeysPage(
          verifier: widget.hostKeyVerifier,
          themeController: widget.themeController,
        ),
      ),
    );
  }

  Future<void> _openFiles(SavedHost host) async {
    await widget.hostsController.markConnected(host);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SftpBrowserPage(
          host: host,
          repository: widget.sftpRepository,
          fileExport: widget.fileExport,
          themeController: widget.themeController,
        ),
      ),
    );
  }

  Future<void> _openHost(SavedHost host) async {
    if (host.sftpOnly) {
      await _openFiles(host);
      return;
    }
    await _connect(host);
  }

  Future<void> _connect(SavedHost host) async {
    await widget.hostsController.markConnected(host);
    widget.workspaceController.open(host);
    await _openTerminalWorkspace();
  }

  Future<void> _lock() async {
    await widget.workspaceController.closeAll();
    widget.lockController.lock();
  }

  Future<void> _openForm([SavedHost? host]) => _pushHostForm(host: host);

  /// Adds a key to the keychain from the machine form; false if it failed.
  Future<bool> _saveKey(SavedKey key) async {
    final keychain = widget.keychainController;
    if (keychain == null) return false;
    try {
      await keychain.save(key);
      return true;
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.l10n.keysSaveFailed}: $error')),
        );
      }
      return false;
    }
  }

  Future<void> _pushHostForm({
    SavedHost? host,
    SshTarget? initialTarget,
  }) async {
    final bastionCandidates = widget.hostsController.hosts
        .where((candidate) => !candidate.isLocal && candidate.id != host?.id)
        .toList(growable: false);
    final savedHost = await Navigator.of(context).push<SavedHost>(
      MaterialPageRoute(
        builder: (_) => HostFormPage(
          host: host,
          initialTarget: initialTarget,
          themeController: widget.themeController,
          bastionCandidates: bastionCandidates,
          savedKeys: widget.keychainController?.keys ?? const [],
          onSaveKey: widget.keychainController == null ? null : _saveKey,
        ),
      ),
    );
    if (savedHost != null) {
      await widget.hostsController.upsert(savedHost);
    }
  }

  Future<void> _handleHostAction(HostAction action, SavedHost host) async {
    switch (action) {
      case HostAction.newTab:
        await widget.hostsController.markConnected(host);
        widget.workspaceController.open(host, newTab: true);
        await _openTerminalWorkspace();
      case HostAction.files:
        await _openFiles(host);
      case HostAction.edit:
        await _openForm(host);
      case HostAction.duplicate:
        await _duplicate(host);
      case HostAction.copyAddress:
        await Clipboard.setData(ClipboardData(text: host.endpoint));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.hostsCopiedEndpoint(host.endpoint)),
          ),
        );
      case HostAction.addToHomeScreen:
        final pinned =
            await widget.terminalHomeWidget?.pinShortcut(host) ?? false;
        if (!pinned && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.hostsShortcutUnsupported)),
          );
        }
      case HostAction.delete:
        await _confirmDelete(host);
    }
  }

  Future<void> _duplicate(SavedHost host) async {
    final keepSecrets = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostsDuplicateTitle),
        content: Text(context.l10n.hostsDuplicateBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.hostsDuplicateWithoutSecrets),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.hostsDuplicateWithSecrets),
          ),
        ],
      ),
    );
    if (keepSecrets == null) return;
    final base = keepSecrets ? host : host.copyWithoutSecrets();
    await widget.hostsController.upsert(
      base.copyWith(
        id: const Uuid().v4(),
        name: '${host.name} Copy',
        clearLastConnectedAt: true,
      ),
    );
  }

  Future<void> _confirmDelete(SavedHost host) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hostsDeleteTitle),
        content: Text(context.l10n.hostsDeleteBody(host.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.actionDelete),
          ),
        ],
      ),
    );
    if (shouldDelete ?? false) {
      await widget.hostsController.remove(host);
    }
  }
}

class _MachineSectionHeader extends StatelessWidget {
  const _MachineSectionHeader({required this.count, this.trailing});

  final int count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Laid out like the Device header above it: title and hint on the
    // left, one tonal action on the right.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      context.l10n.hostsSavedMachines,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 10),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: colorScheme.secondaryContainer,
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        child: Text(
                          '$count',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                context.l10n.hostsSavedMachinesHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _HostSortMenu extends StatelessWidget {
  const _HostSortMenu({required this.value, required this.onChanged});

  final HostListSortMode value;
  final ValueChanged<HostListSortMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<HostListSortMode>(
      tooltip: context.l10n.hostsSortMachines,
      initialValue: value,
      onSelected: onChanged,
      // The same tonal circle as the Device header's add button.
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
      ),
      icon: const Icon(Icons.sort_rounded),
      itemBuilder: (context) => [
        for (final mode in HostListSortMode.values)
          PopupMenuItem(
            value: mode,
            child: Row(
              children: [
                Icon(mode.icon, size: 18),
                const SizedBox(width: 10),
                Text(mode.labelOf(context.l10n)),
              ],
            ),
          ),
      ],
    );
  }
}

extension on HostListSortMode {
  String labelOf(AppLocalizations l10n) => switch (this) {
    HostListSortMode.lastConnected => l10n.hostsSortLastConnected,
    HostListSortMode.name => l10n.labelName,
    HostListSortMode.added => l10n.hostsSortAdded,
    HostListSortMode.manual => l10n.hostsSortManual,
  };

  IconData get icon => switch (this) {
    HostListSortMode.lastConnected => Icons.schedule_rounded,
    HostListSortMode.name => Icons.sort_by_alpha_rounded,
    HostListSortMode.added => Icons.playlist_add_check_rounded,
    HostListSortMode.manual => Icons.drag_indicator_rounded,
  };
}
