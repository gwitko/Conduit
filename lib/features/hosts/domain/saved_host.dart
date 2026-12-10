import 'package:conduit/features/hosts/domain/port_forward.dart';
import 'package:conduit/features/hosts/domain/tmux_key.dart';
import 'package:conduit/features/snippets/domain/terminal_snippet.dart';

enum SshAuthMethod { password, privateKey, hardwareKey, external }

/// [custom] uses [SavedHost.tmuxCustomPrefix], written as in tmux.conf.
enum TmuxPrefixKey { controlB, controlA, custom }

/// The terminal multiplexer started on connect (#139, #140).
enum SessionManager {
  tmux('tmux'),
  zellij('zellij'),
  herdr('Herdr');

  const SessionManager(this.label);

  final String label;
}

const defaultTmuxPrefixKey = TmuxPrefixKey.controlB;
const defaultTmuxSessionName = 'conduit';

bool _parseStartTmuxOnConnect(Map<String, Object?> json) {
  return json['startTmuxOnConnect'] as bool? ?? false;
}

class HardwareKeyEntry {
  const HardwareKeyEntry({
    required this.id,
    required this.privateKey,
    this.label = '',
    this.passphrase = '',
  });

  final String id;
  final String privateKey;
  final String label;
  final String passphrase;

  bool get isValid => id.isNotEmpty && privateKey.trim().isNotEmpty;

  HardwareKeyEntry copyWith({String? label}) {
    return HardwareKeyEntry(
      id: id,
      privateKey: privateKey,
      label: label ?? this.label,
      passphrase: passphrase,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'label': label,
      'privateKey': privateKey,
      'passphrase': passphrase,
    };
  }

  static HardwareKeyEntry? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final id = json['id'];
    final privateKey = json['privateKey'];
    final label = json['label'];
    final passphrase = json['passphrase'];
    if (id is! String || privateKey is! String) {
      return null;
    }
    final entry = HardwareKeyEntry(
      id: id,
      privateKey: privateKey,
      label: label is String ? label : '',
      passphrase: passphrase is String ? passphrase : '',
    );
    return entry.isValid ? entry : null;
  }
}

List<HardwareKeyEntry> _parseHardwareKeys(Map<String, Object?> json) {
  final entries = (json['hardwareKeys'] as List? ?? const [])
      .map(HardwareKeyEntry.fromJson)
      .whereType<HardwareKeyEntry>()
      .toList(growable: false);
  if (entries.isNotEmpty) {
    return entries;
  }
  final authMethod = json['authMethod'];
  final legacyKey = json['privateKey'] as String? ?? '';
  if (authMethod == SshAuthMethod.hardwareKey.name &&
      legacyKey.trim().isNotEmpty) {
    return [
      HardwareKeyEntry(
        id: 'legacy',
        privateKey: legacyKey,
        passphrase: json['passphrase'] as String? ?? '',
      ),
    ];
  }
  return const [];
}

class MoshPortRange {
  const MoshPortRange(this.first, this.last);

  final int first;
  final int last;

  static final RegExp _pattern = RegExp(r'^(\d{1,5})(?::(\d{1,5}))?$');

  static MoshPortRange? tryParse(String value) {
    final match = _pattern.firstMatch(value.trim());
    if (match == null) {
      return null;
    }
    final first = int.parse(match.group(1)!);
    final last = match.group(2) == null ? first : int.parse(match.group(2)!);
    if (first < 1 || last > 65535 || last < first) {
      return null;
    }
    return MoshPortRange(first, last);
  }
}

String _parseMoshPorts(Map<String, Object?> json) {
  final raw = (json['moshPorts'] as String?)?.trim() ?? '';
  return MoshPortRange.tryParse(raw) == null ? '' : raw;
}

extension TmuxPrefixKeyDetails on TmuxPrefixKey {
  String get label => switch (this) {
    TmuxPrefixKey.controlB => 'Ctrl-B',
    TmuxPrefixKey.controlA => 'Ctrl-A',
    TmuxPrefixKey.custom => 'Custom',
  };
}

/// What pressing the tmux prefix sends. A custom prefix that does not parse
/// falls back to tmux's default, Ctrl-B.
List<int> tmuxPrefixBytes(TmuxPrefixKey key, String customPrefix) {
  return switch (key) {
    TmuxPrefixKey.controlB => const [0x02],
    TmuxPrefixKey.controlA => const [0x01],
    TmuxPrefixKey.custom => tmuxKeyBytes(customPrefix) ?? const [0x02],
  };
}

/// An optional SSH jump host (bastion) for a saved machine.
///
/// This is the mobile equivalent of `ssh -J user@bastion:port`: Conduit opens
/// an SSH connection to the bastion and forwards a `direct-tcpip` channel to
/// the target host through it.
class SshBastion {
  const SshBastion({
    this.host = '',
    this.port = 22,
    this.username = '',
    this.authMethod = SshAuthMethod.password,
    this.password = '',
    this.privateKey = '',
    this.passphrase = '',
    this.externalAuthOfferKey = true,
  });

  final String host;
  final int port;
  final String username;
  final SshAuthMethod authMethod;
  final String password;
  final String privateKey;
  final String passphrase;
  final bool externalAuthOfferKey;

  bool get isConfigured => host.trim().isNotEmpty;

  bool get isValid {
    if (!isConfigured || port < 1 || port > 65535) {
      return false;
    }
    return switch (authMethod) {
      // Some test and embedded servers have no password (#155).
      SshAuthMethod.password => true,
      SshAuthMethod.privateKey => privateKey.trim().isNotEmpty,
      SshAuthMethod.hardwareKey => privateKey.trim().isNotEmpty,
      SshAuthMethod.external => true,
    };
  }

  String get endpoint {
    final trimmedUsername = username.trim();
    final trimmedHost = host.trim();
    if (trimmedUsername.isEmpty) {
      return '$trimmedHost:$port';
    }
    return '$trimmedUsername@$trimmedHost:$port';
  }

  /// Builds the throwaway host profile used to authenticate to the bastion.
  SavedHost toSavedHost({int connectionTimeoutSeconds = 12}) {
    return SavedHost(
      id: 'bastion',
      name: 'Bastion',
      host: host.trim(),
      port: port,
      username: username.trim(),
      authMethod: authMethod,
      password: password,
      privateKey: privateKey,
      passphrase: passphrase,
      externalAuthOfferKey: externalAuthOfferKey,
      connectionTimeoutSeconds: connectionTimeoutSeconds,
    );
  }

  SshBastion copyWith({
    String? host,
    int? port,
    String? username,
    SshAuthMethod? authMethod,
    String? password,
    String? privateKey,
    String? passphrase,
    bool? externalAuthOfferKey,
  }) {
    return SshBastion(
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      authMethod: authMethod ?? this.authMethod,
      password: password ?? this.password,
      privateKey: privateKey ?? this.privateKey,
      passphrase: passphrase ?? this.passphrase,
      externalAuthOfferKey: externalAuthOfferKey ?? this.externalAuthOfferKey,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'host': host,
      'port': port,
      'username': username,
      'authMethod': authMethod.name,
      'password': password,
      'privateKey': privateKey,
      'passphrase': passphrase,
      'externalAuthOfferKey': externalAuthOfferKey,
    };
  }

  static SshBastion? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final host = json['host'];
    if (host is! String || host.trim().isEmpty) {
      return null;
    }
    return SshBastion(
      host: host,
      port: json['port'] as int? ?? 22,
      username: json['username'] as String? ?? '',
      authMethod: SshAuthMethod.values.firstWhere(
        (method) => method.name == json['authMethod'],
        orElse: () => SshAuthMethod.password,
      ),
      password: json['password'] as String? ?? '',
      privateKey: json['privateKey'] as String? ?? '',
      passphrase: json['passphrase'] as String? ?? '',
      externalAuthOfferKey: json['externalAuthOfferKey'] as bool? ?? true,
    );
  }
}

class SavedHost {
  const SavedHost({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    required this.authMethod,
    this.password = '',
    this.privateKey = '',
    this.passphrase = '',
    this.hardwareKeys = const [],
    this.externalAuthOfferKey = true,
    this.forwardAgent = false,
    this.tags = const [],
    this.connectionTimeoutSeconds = 12,
    this.useMosh = false,
    this.moshLocale = 'C.UTF-8',
    this.moshPorts = '',
    this.moshCommand = '',
    this.portForwards = const [],
    this.wakeOnLan = '',
    this.keyIds = const [],
    this.predictiveEchoEnabled = false,
    this.startTmuxOnConnect = false,
    this.sessionManager = SessionManager.tmux,
    this.tmuxPrefixKey = defaultTmuxPrefixKey,
    this.tmuxCustomPrefix = '',
    this.tmuxSessionName = defaultTmuxSessionName,
    this.tmuxStartDirectory = '',
    this.snippets = const [],
    this.connectSnippetId = '',
    this.uploadDirectory = '',
    this.uploadCleanupDays,
    this.lastConnectedAt,
    this.sftpOnly = false,
    this.sftpStartDirectory = '',
    this.isLocal = false,
    this.bastion,
    this.bastionHostId = '',
  });

  factory SavedHost.localShell({required String id, required String name}) {
    return SavedHost(
      id: id,
      name: name,
      host: 'localhost',
      port: 0,
      username: 'root',
      authMethod: SshAuthMethod.external,
      isLocal: true,
    );
  }

  final String id;
  final String name;
  final String host;
  final int port;
  final String username;
  final SshAuthMethod authMethod;
  final String password;
  final String privateKey;
  final String passphrase;
  final List<HardwareKeyEntry> hardwareKeys;
  final bool externalAuthOfferKey;
  final bool forwardAgent;
  final List<String> tags;
  final int connectionTimeoutSeconds;
  final bool useMosh;
  final String moshLocale;
  final String moshPorts;

  /// Full command that starts mosh-server, replacing the built-in one (and
  /// with it [moshLocale] and [moshPorts]). Empty uses the built-in command.
  final String moshCommand;

  /// Port forwards opened with each SSH terminal session (not Mosh).
  final List<PortForward> portForwards;

  /// Wake-on-LAN target (`MAC [broadcast[:port]]`) woken before direct
  /// connections. Empty disables it.
  final String wakeOnLan;

  /// Keychain keys this machine authenticates with, in addition to any key
  /// stored on the machine itself (#158).
  final List<String> keyIds;
  final bool predictiveEchoEnabled;

  /// Whether to start or attach to a [sessionManager] session on connect.
  /// (Named for tmux, the only choice when it was added.)
  final bool startTmuxOnConnect;
  final SessionManager sessionManager;
  final TmuxPrefixKey tmuxPrefixKey;
  final String tmuxCustomPrefix;

  List<int> get tmuxPrefix => tmuxPrefixBytes(tmuxPrefixKey, tmuxCustomPrefix);
  final String tmuxSessionName;
  final String tmuxStartDirectory;
  final List<TerminalSnippet> snippets;
  final String connectSnippetId;

  /// Remote directory for phone-file uploads. Empty means the default
  /// `~/.conduit/uploads/<date>`; may be absolute or `~/`-relative.
  final String uploadDirectory;

  /// Age in days after which Conduit-uploaded files are deleted on the next
  /// upload. Null disables automatic cleanup (the default).
  final int? uploadCleanupDays;

  final DateTime? lastConnectedAt;
  final bool sftpOnly;
  final String sftpStartDirectory;
  final bool isLocal;
  final SshBastion? bastion;
  final String bastionHostId;

  bool get hasBastion =>
      bastionHostId.trim().isNotEmpty || (bastion?.isConfigured ?? false);

  bool get isValid =>
      id.isNotEmpty &&
      name.trim().isNotEmpty &&
      host.trim().isNotEmpty &&
      port > 0 &&
      port <= 65535 &&
      connectionTimeoutSeconds >= 3 &&
      connectionTimeoutSeconds <= 120 &&
      (switch (authMethod) {
        // Some test and embedded servers have no password (#155).
        SshAuthMethod.password => true,
        SshAuthMethod.privateKey =>
          privateKey.trim().isNotEmpty || keyIds.isNotEmpty,
        SshAuthMethod.hardwareKey =>
          hardwareKeys.isNotEmpty
              ? hardwareKeys.every((key) => key.isValid)
              : privateKey.trim().isNotEmpty || keyIds.isNotEmpty,
        SshAuthMethod.external => true,
      }) &&
      (bastionHostId.trim().isNotEmpty ||
          bastion == null ||
          !bastion!.isConfigured ||
          bastion!.isValid);

  /// Hardware-key stubs to authenticate with, tolerating hosts created
  /// before multi-key support that only carry the legacy single-stub fields.
  List<HardwareKeyEntry> get effectiveHardwareKeys {
    if (hardwareKeys.isNotEmpty) {
      return hardwareKeys;
    }
    if (privateKey.trim().isEmpty) {
      return const [];
    }
    return [
      HardwareKeyEntry(
        id: 'legacy',
        privateKey: privateKey,
        passphrase: passphrase,
      ),
    ];
  }

  String get endpoint {
    final trimmedUsername = username.trim();
    final trimmedHost = host.trim();
    if (trimmedUsername.isEmpty) {
      return '$trimmedHost:$port';
    }
    return '$trimmedUsername@$trimmedHost:$port';
  }

  /// Returns a copy with all credential material removed.
  ///
  /// Used by secret-less backups and by "duplicate without secrets" so inline
  /// bastion credentials and hidden snippet text cannot leak into the copy.
  SavedHost copyWithoutSecrets() {
    return copyWith(
      password: '',
      privateKey: '',
      passphrase: '',
      hardwareKeys: [
        for (final key in hardwareKeys)
          HardwareKeyEntry(id: key.id, label: key.label, privateKey: ''),
      ],
      snippets: [
        for (final snippet in snippets)
          snippet.hidden ? snippet.copyWith(text: '') : snippet,
      ],
      bastion: bastion?.copyWith(password: '', privateKey: '', passphrase: ''),
    );
  }

  SavedHost copyWith({
    String? id,
    String? name,
    String? host,
    int? port,
    String? username,
    SshAuthMethod? authMethod,
    String? password,
    String? privateKey,
    String? passphrase,
    List<HardwareKeyEntry>? hardwareKeys,
    bool? externalAuthOfferKey,
    bool? forwardAgent,
    List<String>? tags,
    int? connectionTimeoutSeconds,
    bool? useMosh,
    String? moshLocale,
    String? moshPorts,
    String? moshCommand,
    List<PortForward>? portForwards,
    String? wakeOnLan,
    List<String>? keyIds,
    bool? predictiveEchoEnabled,
    bool? startTmuxOnConnect,
    SessionManager? sessionManager,
    TmuxPrefixKey? tmuxPrefixKey,
    String? tmuxCustomPrefix,
    String? tmuxSessionName,
    String? tmuxStartDirectory,
    List<TerminalSnippet>? snippets,
    String? connectSnippetId,
    String? uploadDirectory,
    int? uploadCleanupDays,
    bool clearUploadCleanupDays = false,
    DateTime? lastConnectedAt,
    bool clearLastConnectedAt = false,
    bool? sftpOnly,
    String? sftpStartDirectory,
    bool? isLocal,
    SshBastion? bastion,
    bool clearBastion = false,
    String? bastionHostId,
  }) {
    return SavedHost(
      id: id ?? this.id,
      name: name ?? this.name,
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      authMethod: authMethod ?? this.authMethod,
      password: password ?? this.password,
      privateKey: privateKey ?? this.privateKey,
      passphrase: passphrase ?? this.passphrase,
      hardwareKeys: hardwareKeys ?? this.hardwareKeys,
      externalAuthOfferKey: externalAuthOfferKey ?? this.externalAuthOfferKey,
      forwardAgent: forwardAgent ?? this.forwardAgent,
      tags: tags ?? this.tags,
      connectionTimeoutSeconds:
          connectionTimeoutSeconds ?? this.connectionTimeoutSeconds,
      useMosh: useMosh ?? this.useMosh,
      moshLocale: moshLocale ?? this.moshLocale,
      moshPorts: moshPorts ?? this.moshPorts,
      moshCommand: moshCommand ?? this.moshCommand,
      portForwards: portForwards ?? this.portForwards,
      wakeOnLan: wakeOnLan ?? this.wakeOnLan,
      keyIds: keyIds ?? this.keyIds,
      predictiveEchoEnabled:
          predictiveEchoEnabled ?? this.predictiveEchoEnabled,
      startTmuxOnConnect: startTmuxOnConnect ?? this.startTmuxOnConnect,
      sessionManager: sessionManager ?? this.sessionManager,
      tmuxPrefixKey: tmuxPrefixKey ?? this.tmuxPrefixKey,
      tmuxCustomPrefix: tmuxCustomPrefix ?? this.tmuxCustomPrefix,
      tmuxSessionName: tmuxSessionName ?? this.tmuxSessionName,
      tmuxStartDirectory: tmuxStartDirectory ?? this.tmuxStartDirectory,
      snippets: snippets ?? this.snippets,
      connectSnippetId: connectSnippetId ?? this.connectSnippetId,
      uploadDirectory: uploadDirectory ?? this.uploadDirectory,
      uploadCleanupDays: clearUploadCleanupDays
          ? null
          : uploadCleanupDays ?? this.uploadCleanupDays,
      lastConnectedAt: clearLastConnectedAt
          ? null
          : lastConnectedAt ?? this.lastConnectedAt,
      sftpOnly: sftpOnly ?? this.sftpOnly,
      sftpStartDirectory: sftpStartDirectory ?? this.sftpStartDirectory,
      isLocal: isLocal ?? this.isLocal,
      bastion: clearBastion ? null : bastion ?? this.bastion,
      bastionHostId: bastionHostId ?? this.bastionHostId,
    );
  }

  Map<String, Object?> toJson() {
    final effectiveKeys = authMethod == SshAuthMethod.hardwareKey
        ? effectiveHardwareKeys
        : const <HardwareKeyEntry>[];
    return {
      'id': id,
      'name': name,
      'host': host,
      'port': port,
      'username': username,
      'authMethod': authMethod.name,
      'password': password,
      'privateKey': effectiveKeys.isNotEmpty
          ? effectiveKeys.first.privateKey
          : privateKey,
      'passphrase': effectiveKeys.isNotEmpty
          ? effectiveKeys.first.passphrase
          : passphrase,
      'hardwareKeys': [for (final key in effectiveKeys) key.toJson()],
      'externalAuthOfferKey': externalAuthOfferKey,
      'forwardAgent': forwardAgent,
      'tags': tags,
      'connectionTimeoutSeconds': connectionTimeoutSeconds,
      'useMosh': useMosh,
      'moshLocale': moshLocale,
      'moshPorts': moshPorts,
      'moshCommand': moshCommand,
      'portForwards': [for (final forward in portForwards) forward.toJson()],
      'wakeOnLan': wakeOnLan,
      'keyIds': keyIds,
      'predictiveEchoEnabled': predictiveEchoEnabled,
      'startTmuxOnConnect': startTmuxOnConnect,
      'sessionManager': sessionManager.name,
      'tmuxPrefixKey': tmuxPrefixKey.name,
      'tmuxCustomPrefix': tmuxCustomPrefix,
      'tmuxSessionName': tmuxSessionName,
      'tmuxStartDirectory': tmuxStartDirectory,
      'snippets': [for (final snippet in snippets) snippet.toJson()],
      'connectSnippetId': connectSnippetId,
      'uploadDirectory': uploadDirectory,
      'uploadCleanupDays': uploadCleanupDays,
      'lastConnectedAt': lastConnectedAt?.toIso8601String(),
      'sftpOnly': sftpOnly,
      'sftpStartDirectory': sftpStartDirectory,
      'isLocal': isLocal,
      if (bastion != null) 'bastion': bastion!.toJson(),
      'bastionHostId': bastionHostId,
    };
  }

  factory SavedHost.fromJson(Map<String, Object?> json) {
    final authMethod = SshAuthMethod.values.firstWhere(
      (method) => method.name == json['authMethod'],
      orElse: () => SshAuthMethod.password,
    );
    final lastConnectedAtRaw = json['lastConnectedAt'] as String?;

    final tags = (json['tags'] as List? ?? const [])
        .whereType<String>()
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList(growable: false);

    return SavedHost(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      host: json['host'] as String? ?? '',
      port: json['port'] as int? ?? 22,
      username: json['username'] as String? ?? '',
      authMethod: authMethod,
      password: json['password'] as String? ?? '',
      privateKey: json['privateKey'] as String? ?? '',
      passphrase: json['passphrase'] as String? ?? '',
      hardwareKeys: _parseHardwareKeys(json),
      externalAuthOfferKey: json['externalAuthOfferKey'] as bool? ?? true,
      forwardAgent: json['forwardAgent'] as bool? ?? false,
      tags: tags,
      connectionTimeoutSeconds: json['connectionTimeoutSeconds'] as int? ?? 12,
      useMosh: json['useMosh'] as bool? ?? false,
      moshLocale: (json['moshLocale'] as String?)?.trim().isNotEmpty == true
          ? (json['moshLocale'] as String).trim()
          : 'C.UTF-8',
      moshPorts: _parseMoshPorts(json),
      moshCommand: (json['moshCommand'] as String?)?.trim() ?? '',
      wakeOnLan: (json['wakeOnLan'] as String?)?.trim() ?? '',
      keyIds: [
        for (final id in json['keyIds'] as List? ?? const [])
          if (id is String && id.isNotEmpty) id,
      ],
      portForwards: [
        for (final entry in json['portForwards'] as List? ?? const [])
          ?PortForward.fromJson(entry),
      ],
      predictiveEchoEnabled: json['predictiveEchoEnabled'] as bool? ?? false,
      startTmuxOnConnect: _parseStartTmuxOnConnect(json),
      sessionManager: SessionManager.values.firstWhere(
        (manager) => manager.name == json['sessionManager'],
        orElse: () => SessionManager.tmux,
      ),
      tmuxPrefixKey: TmuxPrefixKey.values.firstWhere(
        (key) => key.name == json['tmuxPrefixKey'],
        orElse: () => defaultTmuxPrefixKey,
      ),
      tmuxCustomPrefix: json['tmuxCustomPrefix'] as String? ?? '',
      tmuxSessionName:
          (json['tmuxSessionName'] as String?)?.trim().isNotEmpty == true
          ? (json['tmuxSessionName'] as String).trim()
          : defaultTmuxSessionName,
      tmuxStartDirectory: (json['tmuxStartDirectory'] as String?)?.trim() ?? '',
      snippets: (json['snippets'] as List? ?? const [])
          .map(TerminalSnippet.fromJson)
          .whereType<TerminalSnippet>()
          .toList(growable: false),
      connectSnippetId: json['connectSnippetId'] as String? ?? '',
      uploadDirectory: (json['uploadDirectory'] as String?)?.trim() ?? '',
      uploadCleanupDays: switch (json['uploadCleanupDays']) {
        final int days when days > 0 => days,
        _ => null,
      },
      lastConnectedAt: lastConnectedAtRaw == null
          ? null
          : DateTime.tryParse(lastConnectedAtRaw),
      sftpOnly: json['sftpOnly'] as bool? ?? false,
      sftpStartDirectory: json['sftpStartDirectory'] as String? ?? '',
      isLocal: json['isLocal'] as bool? ?? false,
      bastion: SshBastion.fromJson(json['bastion']),
      bastionHostId: json['bastionHostId'] as String? ?? '',
    );
  }
}
