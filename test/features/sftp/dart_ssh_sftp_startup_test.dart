import 'dart:async';

import 'package:conduit/core/app_failure.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/sftp/data/dart_ssh_sftp_repository.dart';
import 'package:conduit/features/sftp/domain/sftp_repository.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

class _Factory extends SshClientFactory {
  _Factory(this.result) : super(NoopVerifier());
  final Future<SSHClient> result;

  @override
  Future<SSHClient> connect(
    SavedHost host, {
    void Function(String banner)? onBanner,
  }) => result;
}

class _Client implements SSHClient {
  final authentication = Completer<void>();
  final sftpResult = Completer<SftpClient>();
  int subsystemRequests = 0;
  bool closed = false;

  @override
  Future<void> get authenticated => authentication.future;

  @override
  Future<SftpClient> sftp() {
    subsystemRequests++;
    return sftpResult.future;
  }

  @override
  Future<void> get done => Future<void>.value();

  @override
  void close() => closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Subsystem implements SftpClient {
  _Subsystem({Future<SftpHandsake>? negotiation})
    : negotiation = negotiation ?? Future.value(SftpHandsake(3, {}));
  final Future<SftpHandsake> negotiation;

  @override
  Future<SftpHandsake> get handshake => negotiation;

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('diagnostic metadata ignores raw payloads and credentials', () {
    expect(
      DartSshSftpRepository.diagnosticStage(
        'SSHChannel._handleRequestSuccessMessage',
      ),
      SftpConnectionStage.subsystemAccepted,
    );
    expect(
      DartSshSftpRepository.diagnosticStage(
        'SSHChannel._handleRequestFailureMessage',
      ),
      SftpConnectionStage.subsystemRejected,
    );
    expect(
      DartSshSftpRepository.diagnosticStage(
        'SSHChannel._handleDataMessage: len=42',
      ),
      SftpConnectionStage.receivingSftpData,
    );
    expect(
      DartSshSftpRepository.diagnosticStage('SSHChannel._handleEOFMessage'),
      SftpConnectionStage.sftpChannelClosed,
    );
    for (final message in [
      'password=secret',
      'SSHChannel._handleDataMessage: len=42 payload=secret',
      'SSHClient._authWithPublicKey',
    ]) {
      expect(DartSshSftpRepository.diagnosticStage(message), isNull);
    }
  });

  test('waits for SSH authentication before reporting SFTP startup', () async {
    final client = _Client();
    final stages = <SftpConnectionStage>[];
    final repository = DartSshSftpRepository(
      NoopVerifier(),
      clientFactory: _Factory(Future.value(client)),
    );
    final connecting = repository.connect(
      buildHost('files'),
      onProgress: stages.add,
    );
    await _flush();
    expect(stages, [
      SftpConnectionStage.connecting,
      SftpConnectionStage.authenticating,
    ]);
    expect(client.subsystemRequests, 0);
    client.authentication.complete();
    await _flush();
    expect(stages.last, SftpConnectionStage.openingSftp);
    expect(client.subsystemRequests, 1);
    client.sftpResult.complete(_Subsystem());
    final session = await connecting;
    await session.close();
    expect(client.closed, isTrue);
  });

  test(
    'keeps startup pending until SFTP protocol handshake completes',
    () async {
      final client = _Client();
      final negotiation = Completer<SftpHandsake>();
      final stages = <SftpConnectionStage>[];
      final repository = DartSshSftpRepository(
        NoopVerifier(),
        clientFactory: _Factory(Future.value(client)),
      );
      var ready = false;
      final connecting = repository
          .connect(buildHost('files'), onProgress: stages.add)
          .then((session) {
            ready = true;
            return session;
          });
      client.authentication.complete();
      client.sftpResult.complete(_Subsystem(negotiation: negotiation.future));
      await _flush();
      expect(ready, isFalse);
      expect(stages.last, SftpConnectionStage.awaitingSftpVersion);
      negotiation.complete(SftpHandsake(3, {}));
      final session = await connecting;
      expect(ready, isTrue);
      await session.close();
    },
  );

  test('SFTP handshake timeout closes SSH and preserves timeout', () async {
    final client = _Client();
    final negotiation = Completer<SftpHandsake>();
    final repository = DartSshSftpRepository(
      NoopVerifier(),
      clientFactory: _Factory(Future.value(client)),
    );
    final connecting = repository.connect(
      buildHost('files').copyWith(connectionTimeoutSeconds: 1),
    );
    final failed = expectLater(connecting, throwsA(isA<TimeoutException>()));
    client.authentication.complete();
    client.sftpResult.complete(_Subsystem(negotiation: negotiation.future));
    await failed;
    expect(client.closed, isTrue);
  });

  test('cancellation during SFTP handshake closes SSH', () async {
    final client = _Client();
    final negotiation = Completer<SftpHandsake>();
    final cancelled = Completer<void>();
    final repository = DartSshSftpRepository(
      NoopVerifier(),
      clientFactory: _Factory(Future.value(client)),
    );
    final connecting = repository.connect(
      buildHost('files'),
      cancelled: cancelled.future,
    );
    final failed = expectLater(connecting, throwsA(isA<AppFailure>()));
    client.authentication.complete();
    client.sftpResult.complete(_Subsystem(negotiation: negotiation.future));
    await _flush();
    cancelled.complete();
    await failed;
    expect(client.closed, isTrue);
  });

  for (final duringAuthentication in [true, false]) {
    test(
      'cancellation closes SSH during ${duringAuthentication ? 'authentication' : 'SFTP startup'}',
      () async {
        final client = _Client();
        final cancel = Completer<void>();
        final repository = DartSshSftpRepository(
          NoopVerifier(),
          clientFactory: _Factory(Future.value(client)),
        );
        final connecting = repository.connect(
          buildHost('files'),
          cancelled: cancel.future,
        );
        final failed = expectLater(connecting, throwsA(isA<AppFailure>()));
        await _flush();
        if (!duringAuthentication) {
          client.authentication.complete();
          await _flush();
          expect(client.subsystemRequests, 1);
        }
        cancel.complete();
        await failed;
        expect(client.closed, isTrue);
      },
    );
  }

  test(
    'cancellation before socket setup finishes closes the late SSH client',
    () async {
      final result = Completer<SSHClient>();
      final cancel = Completer<void>();
      final repository = DartSshSftpRepository(
        NoopVerifier(),
        clientFactory: _Factory(result.future),
      );
      final connecting = repository.connect(
        buildHost('files'),
        cancelled: cancel.future,
      );
      final failed = expectLater(connecting, throwsA(isA<AppFailure>()));
      cancel.complete();
      await failed;
      final client = _Client();
      result.complete(client);
      await _flush();
      expect(client.closed, isTrue);
      expect(client.subsystemRequests, 0);
    },
  );

  test(
    'failed authentication closes the client and never opens SFTP',
    () async {
      final client = _Client();
      final repository = DartSshSftpRepository(
        NoopVerifier(),
        clientFactory: _Factory(Future.value(client)),
      );
      final connecting = repository.connect(buildHost('files'));
      final failed = expectLater(connecting, throwsA(isA<AppFailure>()));
      await _flush();
      client.authentication.completeError(StateError('Authentication failed'));
      await failed;
      expect(client.closed, isTrue);
      expect(client.subsystemRequests, 0);
    },
  );

  test(
    'SFTP startup timeout closes the client and preserves timeout diagnostics',
    () async {
      final client = _Client();
      client.authentication.complete();
      final repository = DartSshSftpRepository(
        NoopVerifier(),
        clientFactory: _Factory(Future.value(client)),
      );
      // Zero is used only to make this adapter timeout deterministic and immediate.
      final host = buildHost('files').copyWith(connectionTimeoutSeconds: 0);
      await expectLater(
        repository.connect(host),
        throwsA(isA<TimeoutException>()),
      );
      expect(client.closed, isTrue);
      expect(client.subsystemRequests, 1);
    },
  );
}
