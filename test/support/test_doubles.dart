import 'dart:async';
import 'dart:convert';

import 'package:cbor/cbor.dart';
import 'package:conduit/core/l10n/locale_preferences_repository.dart';
import 'package:conduit/core/theme/app_palette.dart';
import 'package:conduit/core/theme/theme_preferences_repository.dart';
import 'package:conduit/features/app_lock/domain/app_authenticator.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_hosts_repository.dart';
import 'package:conduit/features/sftp/domain/file_export.dart';
import 'package:conduit/features/sftp/domain/sftp_entry.dart';
import 'package:conduit/features/sftp/domain/sftp_repository.dart';
import 'package:conduit/features/sftp/domain/sftp_session.dart';
import 'package:conduit/features/sftp/domain/upload_manifest.dart';
import 'package:conduit/features/terminal/domain/cert_authority.dart';
import 'package:conduit/features/terminal/domain/host_key_prompt.dart';
import 'package:conduit/features/terminal/domain/host_key_verifier.dart';
import 'package:conduit/features/terminal/domain/network_connectivity.dart';
import 'package:conduit/features/terminal/domain/predictive_terminal_session.dart';
import 'package:conduit/features/terminal/domain/roaming_terminal_session.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_repository.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_session.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:fido2/fido2_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

SftpEntry entry(SftpEntryKind kind) =>
    SftpEntry(name: 'x', path: '/x', kind: kind);

SavedHost buildHost(String id, {String username = 'user'}) {
  return SavedHost(
    id: id,
    name: 'Host $id',
    host: '192.168.1.1',
    port: 22,
    username: username,
    authMethod: SshAuthMethod.password,
    password: 'pw',
  );
}

HostKeyPromptRequest request(String host) {
  return HostKeyPromptRequest(
    host: host,
    port: 22,
    type: 'ssh-rsa',
    fingerprint: 'MD5:aa',
    kind: HostKeyPromptKind.firstTrust,
  );
}

class InMemoryThemePreferences implements ThemePreferencesRepository {
  InMemoryThemePreferences([
    ThemePreferences preferences = const ThemePreferences(
      themeMode: ThemeMode.system,
      palette: AppPalette.catppuccin,
    ),
  ]) : _preferences = preferences;

  ThemePreferences _preferences;

  @override
  Future<ThemePreferences> load() async => _preferences;

  @override
  Future<void> save(ThemePreferences preferences) async {
    _preferences = preferences;
  }
}

class InMemoryLocalePreferences implements LocalePreferencesRepository {
  InMemoryLocalePreferences([this._locale]);

  Locale? _locale;

  @override
  Future<Locale?> load() async => _locale;

  @override
  Future<void> save(Locale? locale) async {
    _locale = locale;
  }
}

class AlwaysAuthenticates implements AppAuthenticator {
  @override
  Future<AppAuthenticationResult> authenticate(
    AppAuthenticationPrompt prompt,
  ) async => AppAuthenticationResult.success;

  @override
  Future<bool> canAuthenticate() async => true;
}

class UnavailableAuthenticator implements AppAuthenticator {
  @override
  Future<AppAuthenticationResult> authenticate(
    AppAuthenticationPrompt prompt,
  ) async => AppAuthenticationResult.unavailable;

  @override
  Future<bool> canAuthenticate() async => false;
}

class ScriptedAuthenticator implements AppAuthenticator {
  ScriptedAuthenticator(this.result);

  final AppAuthenticationResult result;

  @override
  Future<AppAuthenticationResult> authenticate(
    AppAuthenticationPrompt prompt,
  ) async => result;

  @override
  Future<bool> canAuthenticate() async => true;
}

class ThrowingAuthenticator implements AppAuthenticator {
  const ThrowingAuthenticator({this.throwFromCanAuthenticate = false});

  final bool throwFromCanAuthenticate;

  @override
  Future<AppAuthenticationResult> authenticate(
    AppAuthenticationPrompt prompt,
  ) async {
    throw StateError('auth failed');
  }

  @override
  Future<bool> canAuthenticate() async {
    if (throwFromCanAuthenticate) {
      throw StateError('availability failed');
    }
    return true;
  }
}

class EmptyHostsRepository implements SavedHostsRepository {
  @override
  Future<List<SavedHost>> loadHosts() async => const [];

  @override
  Future<void> saveHosts(List<SavedHost> hosts) async {}

  @override
  Future<HostListSortMode> loadSortMode() async =>
      HostListSortMode.lastConnected;

  @override
  Future<void> saveSortMode(HostListSortMode mode) async {}

  @override
  Future<List<String>> loadManualOrder() async => const [];

  @override
  Future<void> saveManualOrder(List<String> hostIds) async {}
}

class FakeHostsRepository implements SavedHostsRepository {
  List<SavedHost> persisted = [];
  HostListSortMode persistedSortMode = HostListSortMode.lastConnected;
  List<String> persistedManualOrder = [];

  @override
  Future<List<SavedHost>> loadHosts() async => List.unmodifiable(persisted);

  @override
  Future<void> saveHosts(List<SavedHost> hosts) async {
    persisted = List.of(hosts);
  }

  @override
  Future<HostListSortMode> loadSortMode() async => persistedSortMode;

  @override
  Future<void> saveSortMode(HostListSortMode mode) async {
    persistedSortMode = mode;
  }

  @override
  Future<List<String>> loadManualOrder() async =>
      List.unmodifiable(persistedManualOrder);

  @override
  Future<void> saveManualOrder(List<String> hostIds) async {
    persistedManualOrder = List.of(hostIds);
  }
}

class NoNetworkTerminalRepository implements SshTerminalRepository {
  @override
  Future<SshTerminalSession> connect(
    SavedHost host, {
    required int columns,
    required int rows,
    void Function(String banner)? onBanner,
  }) {
    throw StateError('This test does not open network connections.');
  }
}

class CompletingTerminalRepository implements SshTerminalRepository {
  @override
  Future<SshTerminalSession> connect(
    SavedHost host, {
    required int columns,
    required int rows,
    void Function(String banner)? onBanner,
  }) async {
    return FakeTerminalSession();
  }
}

class PendingTerminalRepository implements SshTerminalRepository {
  final Completer<SshTerminalSession> _completer =
      Completer<SshTerminalSession>();

  @override
  Future<SshTerminalSession> connect(
    SavedHost host, {
    required int columns,
    required int rows,
    void Function(String banner)? onBanner,
  }) {
    return _completer.future;
  }

  void complete(SshTerminalSession session) {
    _completer.complete(session);
  }
}

class FakeTerminalSession implements SshTerminalSession {
  @override
  bool get exitedCleanly => false;

  @override
  Future<void> get done => Completer<void>().future;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Future<void> close() async {}

  @override
  void resize(int columns, int rows, int pixelWidth, int pixelHeight) {}

  @override
  Future<void> send(List<int> data) async {}
}

class TrackableTerminalSession implements SshTerminalSession {
  @override
  bool get exitedCleanly => false;

  TrackableTerminalSession({this.completeAfterSends});

  final int? completeAfterSends;
  final Completer<void> _done = Completer<void>();
  final List<List<int>> sent = <List<int>>[];
  int closeCount = 0;

  @override
  Future<void> get done => _done.future;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Future<void> close() async {
    closeCount += 1;
    if (!_done.isCompleted) {
      _done.complete();
    }
  }

  @override
  void resize(int columns, int rows, int pixelWidth, int pixelHeight) {}

  @override
  Future<void> send(List<int> data) async {
    sent.add(List<int>.of(data));
    if (completeAfterSends != null &&
        sent.length >= completeAfterSends! &&
        !_done.isCompleted) {
      _done.complete();
    }
  }
}

class ImmediateTerminalRepository implements SshTerminalRepository {
  ImmediateTerminalRepository(this._session, {this.banners = const []});

  final SshTerminalSession _session;

  /// Login banners the "server" sends before the session opens.
  final List<String> banners;

  @override
  Future<SshTerminalSession> connect(
    SavedHost host, {
    required int columns,
    required int rows,
    void Function(String banner)? onBanner,
  }) async {
    banners.forEach(onBanner ?? (_) {});
    return _session;
  }
}

class FakeRoamingTerminalSession
    implements SshTerminalSession, RoamingTerminalSession {
  @override
  bool get exitedCleanly => false;

  final Completer<void> _done = Completer<void>();
  int rehomeCount = 0;

  @override
  Future<void> get done => _done.future;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Future<void> close() async {
    if (!_done.isCompleted) {
      _done.complete();
    }
  }

  @override
  void resize(int columns, int rows, int pixelWidth, int pixelHeight) {}

  @override
  Future<void> send(List<int> data) async {}

  @override
  Future<void> rehome() async {
    rehomeCount += 1;
  }
}

class FakePredictiveTerminalSession
    implements SshTerminalSession, PredictiveTerminalSession {
  @override
  bool get exitedCleanly => false;

  FakePredictiveTerminalSession({
    this.smoothedRtt = const Duration(milliseconds: 180),
  });

  final Completer<void> _done = Completer<void>();
  final StreamController<int> _echoAcks = StreamController<int>.broadcast();
  final StreamController<List<int>> _stdout = StreamController<List<int>>();
  final List<List<int>> sent = <List<int>>[];
  int _inputState = 0;

  @override
  Future<void> get done => _done.future;

  @override
  Stream<int> get echoAcks => _echoAcks.stream;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  final Duration? smoothedRtt;

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  void emitStdout(String data) {
    _stdout.add(utf8.encode(data));
  }

  @override
  Future<void> close() async {
    if (!_done.isCompleted) {
      _done.complete();
    }
    await _echoAcks.close();
    await _stdout.close();
  }

  @override
  void resize(int columns, int rows, int pixelWidth, int pixelHeight) {}

  @override
  Future<void> send(List<int> data) async {
    sendWithInputState(data);
  }

  @override
  int sendWithInputState(List<int> data) {
    sent.add(List<int>.of(data));
    _inputState += 1;
    return _inputState;
  }
}

class FakeNetworkConnectivity implements NetworkConnectivity {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  void emit() => _controller.add(null);

  @override
  Stream<void> get onNetworkChanged => _controller.stream;
}

class StubPrompt implements HostKeyPrompt {
  StubPrompt({required this.decision});

  final HostKeyDecision decision;
  int calls = 0;

  @override
  Future<HostKeyDecision> request(HostKeyPromptRequest request) async {
    calls += 1;
    return decision;
  }
}

class CapturingPrompt implements HostKeyPrompt {
  CapturingPrompt({required this.decision});

  final HostKeyDecision decision;
  final List<HostKeyPromptRequest> requests = [];

  @override
  Future<HostKeyDecision> request(HostKeyPromptRequest request) async {
    requests.add(request);
    return decision;
  }
}

class NoopVerifier implements HostKeyVerifier {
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
  }) async => false;
}

class InMemoryUploadManifest implements UploadManifestRepository {
  final Map<String, List<UploadManifestEntry>> entries = {};

  @override
  Future<List<UploadManifestEntry>> entriesFor(String hostId) async =>
      List.of(entries[hostId] ?? const []);

  @override
  Future<void> setEntries(
    String hostId,
    List<UploadManifestEntry> newEntries,
  ) async {
    if (newEntries.isEmpty) {
      entries.remove(hostId);
    } else {
      entries[hostId] = List.of(newEntries);
    }
  }
}

class NoNetworkSftpRepository implements SftpRepository {
  @override
  Future<SftpSession> connect(
    SavedHost host, {
    SftpProgressCallback? onProgress,
    Future<void>? cancelled,
  }) {
    throw StateError('This test does not open SFTP connections.');
  }
}

class FakeSftpRepository implements SftpRepository {
  FakeSftpRepository(this.session);

  final FakeSftpSession session;

  @override
  Future<SftpSession> connect(
    SavedHost host, {
    SftpProgressCallback? onProgress,
    Future<void>? cancelled,
  }) async => session;
}

class ThrowingSftpRepository implements SftpRepository {
  @override
  Future<SftpSession> connect(
    SavedHost host, {
    SftpProgressCallback? onProgress,
    Future<void>? cancelled,
  }) async => throw StateError('boom');
}

class FakeSftpSession implements SftpSession {
  FakeSftpSession({
    required this.home,
    required this.tree,
    this.writeError,
    this.failWriteAtIndex,
  });

  final String home;
  final Map<String, List<SftpEntry>> tree;
  final List<String> madeDirectories = [];
  final Map<String, List<int>> writtenFiles = {};
  final Map<String, int> listCalls = {};
  final List<String> deletedPaths = [];
  int closeCount = 0;

  /// When set, every write throws this error after draining nothing.
  final Object? writeError;

  /// When set, only the write with this zero-based index throws.
  final int? failWriteAtIndex;
  int _writeCount = 0;

  @override
  Future<List<SftpEntry>> list(String path) async {
    listCalls[path] = (listCalls[path] ?? 0) + 1;
    final entries = tree[path];
    if (entries == null) {
      throw StateError('No such directory: $path');
    }
    return List.of(entries);
  }

  @override
  Future<String> resolve(String path) async => path == '.' ? home : path;

  @override
  Future<Uint8List> read(
    String path, {
    void Function(int bytesRead, int? total)? onProgress,
  }) async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    onProgress?.call(bytes.length, bytes.length);
    return bytes;
  }

  @override
  Future<void> write(
    String path,
    Stream<Uint8List> data,
    int length, {
    void Function(int bytesSent)? onProgress,
  }) async {
    final index = _writeCount;
    _writeCount += 1;
    final error = writeError;
    if (error != null || index == failWriteAtIndex) {
      throw error ?? StateError('write $index failed');
    }
    final bytes = <int>[];
    await for (final chunk in data) {
      bytes.addAll(chunk);
      onProgress?.call(bytes.length);
    }
    writtenFiles[path] = bytes;
  }

  @override
  Future<void> makeDirectory(String path) async {
    madeDirectories.add(path);
    tree.putIfAbsent(path, () => <SftpEntry>[]);
  }

  @override
  Future<void> rename(String from, String to) async {}

  @override
  Future<void> delete(SftpEntry entry) async {
    deletedPaths.add(entry.path);
  }

  @override
  Future<void> close() async {
    closeCount += 1;
  }
}

class RecordingFileExport implements FileExport {
  final List<(String, Uint8List)> saved = [];

  @override
  Future<String?> save(String fileName, Uint8List bytes) async {
    saved.add((fileName, bytes));
    return 'Downloads/$fileName';
  }
}

class FakeCtapDevice extends CtapDevice {
  FakeCtapDevice({
    required this.signature,
    required this.authData,
    this.respond,
    this.pinRetries = 8,
    this.pinTokenBytes = 32,
  });

  final List<int> signature;
  final List<int> authData;
  final CtapResponse<List<int>>? Function(List<int> command)? respond;
  final int pinRetries;

  /// Length of the returned pinUvAuthToken ciphertext. PIN protocol 2
  /// prepends a 16-byte IV, so it needs 48 to decrypt to a 32-byte token.
  final int pinTokenBytes;
  int rejectPinChecks = 0;
  int pinTokenGrants = 0;
  final List<List<int>> commands = [];

  static final List<int> _p256GeneratorX = _hexBytes(
    '6B17D1F2E12C4247F8BCE6E563A440F277037D812DEB33A0F4A13945D898C296',
  );
  static final List<int> _p256GeneratorY = _hexBytes(
    '4FE342E2FE1A7F9B8EE7EB4A7C0F9E162BCE33576B315ECECBB6406837BF51F5',
  );

  static List<int> _hexBytes(String hex) => [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];

  @override
  Future<CtapResponse<List<int>>> transceive(List<int> command) async {
    commands.add(List.of(command));
    final custom = respond?.call(command);
    if (custom != null) {
      return custom;
    }
    if (command.first == Ctap2Commands.getInfo.value) {
      return _getInfoResponse();
    }
    if (command.first == Ctap2Commands.clientPIN.value) {
      return _clientPinResponse(command);
    }
    return CtapResponse(
      CtapStatusCode.ctap1ErrSuccess.value,
      cbor.encode(
        CborValue({
          GetAssertionResponse.credentialIdx: {
            'type': 'public-key',
            'id': CborBytes(const [0x01]),
          },
          GetAssertionResponse.authDataIdx: CborBytes(authData),
          GetAssertionResponse.signatureIdx: CborBytes(signature),
        }),
      ),
    );
  }

  CtapResponse<List<int>> _getInfoResponse() {
    return CtapResponse(
      CtapStatusCode.ctap1ErrSuccess.value,
      cbor.encode(
        CborValue({
          AuthenticatorInfo.versionsIdx: ['FIDO_2_0'],
          AuthenticatorInfo.aaguidIdx: CborBytes(List<int>.filled(16, 0)),
          AuthenticatorInfo.optionsIdx: {'clientPin': true},
          AuthenticatorInfo.pinUvAuthProtocolsIdx: [1],
        }),
      ),
    );
  }

  CtapResponse<List<int>> _clientPinResponse(List<int> command) {
    final request = cbor.decode(command.sublist(1)).toObject() as Map;
    final subCommand = request[ClientPinRequest.subCommandIdx] as int;
    if (subCommand == ClientPinSubCommand.getPinRetries.value) {
      return CtapResponse(
        CtapStatusCode.ctap1ErrSuccess.value,
        cbor.encode(CborValue({ClientPinResponse.pinRetriesIdx: pinRetries})),
      );
    }
    if (subCommand == ClientPinSubCommand.getKeyAgreement.value) {
      return CtapResponse(
        CtapStatusCode.ctap1ErrSuccess.value,
        cbor.encode(
          CborValue({
            ClientPinResponse.keyAgreementIdx: {
              1: 2,
              3: -25,
              -1: 1,
              -2: CborBytes(_p256GeneratorX),
              -3: CborBytes(_p256GeneratorY),
            },
          }),
        ),
      );
    }
    if (subCommand == ClientPinSubCommand.getPinToken.value ||
        subCommand ==
            ClientPinSubCommand
                .getPinUvAuthTokenUsingPinWithPermissions
                .value) {
      if (rejectPinChecks > 0) {
        rejectPinChecks--;
        return CtapResponse(CtapStatusCode.ctap2ErrPinInvalid.value, const []);
      }
      pinTokenGrants++;
      return CtapResponse(
        CtapStatusCode.ctap1ErrSuccess.value,
        cbor.encode(
          CborValue({
            ClientPinResponse.pinUvAuthTokenIdx: CborBytes(
              List<int>.generate(pinTokenBytes, (index) => index + 1),
            ),
          }),
        ),
      );
    }
    return CtapResponse(CtapStatusCode.ctap1ErrInvalidCommand.value, const []);
  }
}

bool isGetAssertion(List<int> command) =>
    command.first == Ctap2Commands.getAssertion.value;

List<int>? assertionPinAuthOf(List<int> command) {
  final request = cbor.decode(command.sublist(1)).toObject() as Map;
  return (request[GetAssertionRequest.pinAuthIdx] as List?)?.cast<int>();
}

List<int> allowedCredentialIdOf(List<int> command) {
  final request = cbor.decode(command.sublist(1)).toObject() as Map;
  final allowList = request[GetAssertionRequest.allowListIdx] as List<Object?>;
  final credential = allowList.single as Map<Object?, Object?>;
  return (credential['id'] as List).cast<int>();
}

bool isSilentProbe(List<int> command) {
  final request = cbor.decode(command.sublist(1)).toObject() as Map;
  final options = request[GetAssertionRequest.optionsIdx] as Map?;
  return options?['up'] == false;
}

String fakeSecurityKeyPem() {
  return OpenSSHSecurityKeyEd25519KeyPair(
    publicKey: Uint8List.fromList(List<int>.filled(32, 3)),
    application: 'ssh:',
    flags: 0x01,
    keyHandle: Uint8List.fromList([0xAA]),
    reserved: '',
  ).toPem();
}

class InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}
