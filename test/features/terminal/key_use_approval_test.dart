import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:conduit/core/app_failure.dart';
import 'package:conduit/features/hosts/data/dartssh2_ssh_key_service.dart';
import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/hosts/domain/saved_key.dart';
import 'package:conduit/features/terminal/data/approved_key_pair.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/domain/key_use_approval.dart';
import 'package:conduit/features/terminal/presentation/key_use_dialog.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

final _pem = const Dartssh2SshKeyService()
    .generateEd25519(comment: 'phone')
    .privateKeyPem;

const _host = SavedHost(
  id: 'h',
  name: 'Mac mini',
  host: '10.0.0.1',
  port: 22,
  username: 'me',
  authMethod: SshAuthMethod.privateKey,
  forwardAgent: true,
  keyIds: ['k'],
);

/// Records what was asked and answers with [answer].
class _Approver {
  bool answer = true;
  final asked = <KeyUseRequest>[];

  Future<bool> call(KeyUseRequest request) async {
    asked.add(request);
    return answer;
  }
}

SshClientFactory _factory(
  _Approver approver, {
  bool requireApproval = true,
  SshKeyPairParser? parser,
}) => SshClientFactory(
  NoopVerifier(),
  approveKeyUse: approver.call,
  keyPairParser: parser,
  resolveKey: (_) => SavedKey(
    id: 'k',
    name: 'Phone key',
    kind: SavedKeyKind.privateKey,
    privateKey: _pem,
    requireApproval: requireApproval,
  ),
);

Uint8List _string(List<int> bytes) => Uint8List.fromList([
  ...(ByteData(4)..setUint32(0, bytes.length)).buffer.asUint8List(),
  ...bytes,
]);

Uint8List _loginData(String user) => Uint8List.fromList([
  ..._string(List.filled(32, 7)),
  50,
  ..._string(utf8.encode(user)),
  ..._string(ascii.encode('ssh-connection')),
  ..._string(ascii.encode('publickey')),
  1,
]);

Uint8List _signRequest(SSHKeyPair key, Uint8List data) => Uint8List.fromList([
  SSHAgentProtocol.signRequest,
  ..._string(key.toPublicKey().encode()),
  ..._string(data),
  0, 0, 0, SSHAgentProtocol.rsaSha2_512, //
]);

void main() {
  group('logging in with a key that needs approval', () {
    test('signs once approved, and asks again for the next one', () async {
      final approver = _Approver();
      final key = _factory(approver).identitiesForTesting(_host)!.single;
      final data = Uint8List.fromList([1, 2, 3]);

      final signature = await key.signAsync(data);
      await key.signAsync(data);

      expect(
        signature.encode(),
        SSHKeyPair.fromPem(_pem).single.sign(data).encode(),
      );
      expect(approver.asked, hasLength(2));
      expect(approver.asked.first.keyName, 'Phone key');
      expect(approver.asked.first.machine, 'Mac mini');
      expect(approver.asked.first.forwarded, isFalse);
    });

    test('fails when denied, and cannot be signed around', () async {
      final approver = _Approver()..answer = false;
      final key = _factory(approver).identitiesForTesting(_host)!.single;

      await expectLater(
        key.signAsync(Uint8List(1)),
        throwsA(isA<AppFailure>()),
      );
      expect(() => key.sign(Uint8List(1)), throwsUnsupportedError);
    });

    test('keys without the setting behave as before', () async {
      final approver = _Approver();
      final factory = _factory(approver, requireApproval: false);

      final key = factory.identitiesForTesting(_host)!.single;
      await key.signAsync(Uint8List(1));

      expect(key, isNot(isA<ApprovedKeyPair>()));
      expect(factory.agentHandlerForTesting(_host), isA<SSHKeyPairAgent>());
      expect(approver.asked, isEmpty);
    });
  });

  group('agent forwarding with a key that needs approval', () {
    // Two Mersenne primes: a valid RSA key without generating one.
    final p = (BigInt.one << 521) - BigInt.one;
    final q = (BigInt.one << 607) - BigInt.one;
    final e = BigInt.from(65537);
    final rsa = OpenSSHRsaKeyPair(
      p * q,
      e,
      e.modInverse((p - BigInt.one) * (q - BigInt.one)),
      q.modInverse(p),
      p,
      q,
      'rsa',
    );

    for (final (name, parser) in <(String, SshKeyPairParser?)>[
      ('ed25519', null),
      // SSHKeyPairAgent signs with RSA keys itself, past signAsync.
      ('RSA', (_, _) => [rsa]),
    ]) {
      test(
        '$name: asks before each signature and refuses when denied',
        () async {
          final approver = _Approver();
          final factory = _factory(approver, parser: parser);
          final key = factory.identitiesForTesting(_host)!.single;
          final agent = factory.agentHandlerForTesting(_host)!;
          final request = _signRequest(key, _loginData('sysop'));

          final signed = await agent.handleRequest(request);
          expect(signed.first, SSHAgentProtocol.signResponse);
          expect(approver.asked.single.forwarded, isTrue);
          expect(approver.asked.single.machine, 'Mac mini');
          expect(approver.asked.single.loginUser, 'sysop');

          approver.answer = false;
          expect(await agent.handleRequest(request), [
            SSHAgentProtocol.failure,
          ]);
          expect(approver.asked, hasLength(2));
        },
      );
    }

    test('lists its keys without asking', () async {
      final approver = _Approver();
      final agent = _factory(approver).agentHandlerForTesting(_host)!;

      final answer = await agent.handleRequest(
        Uint8List.fromList([SSHAgentProtocol.requestIdentities]),
      );

      expect(answer.first, SSHAgentProtocol.identitiesAnswer);
      expect(approver.asked, isEmpty);
    });

    test('refuses a cut-off request without asking', () async {
      final approver = _Approver();
      final factory = _factory(approver);
      final key = factory.identitiesForTesting(_host)!.single;
      final request = _signRequest(key, _loginData('sysop'));

      expect(
        await factory
            .agentHandlerForTesting(_host)!
            .handleRequest(Uint8List.sublistView(request, 0, 40)),
        [SSHAgentProtocol.failure],
      );
      expect(approver.asked, isEmpty);
    });
  });

  test('only SSH logins report a user, as one plain line', () {
    expect(loginUserOf(_loginData('root')), 'root');
    expect(loginUserOf(_loginData('a\nb\u202Ec')), 'a b c');
    expect(loginUserOf(_loginData('x' * 200)), hasLength(65));
    expect(loginUserOf(ascii.encode('SSHSIG and then a commit')), isNull);
    expect(loginUserOf(Uint8List(0)), isNull);
  });

  group('KeyUseApproval', () {
    const request = KeyUseRequest(keyName: 'k', machine: 'm');

    test('refuses when no UI is listening or it fails', () async {
      final approval = KeyUseApproval();
      expect(await approval.request(request), isFalse);

      approval.register((_) async => throw StateError('gone'));
      expect(await approval.request(request), isFalse);
    });

    test('asks one question at a time', () async {
      final approval = KeyUseApproval();
      final answers = <Completer<bool>>[];
      approval.register((_) {
        answers.add(Completer());
        return answers.last.future;
      });

      final first = approval.request(request);
      final second = approval.request(request);
      await pumpEventQueue();
      expect(answers, hasLength(1));

      answers.first.complete(true);
      expect(await first, isTrue);
      await pumpEventQueue();
      expect(answers, hasLength(2));
      answers.last.complete(false);
      expect(await second, isFalse);
    });
  });

  group('forwarded request dialog', () {
    Future<Future<bool>> open(
      WidgetTester tester,
      KeyUseRequest request,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      final answer = showKeyUseDialog(context, request);
      await tester.pumpAndSettle();
      return answer;
    }

    const login = KeyUseRequest(
      keyName: 'Phone key',
      machine: 'Mac mini',
      forwarded: true,
      loginUser: 'sysop',
    );

    testWidgets('names the key, the machine and the account', (tester) async {
      final answer = await open(tester, login);
      expect(find.textContaining('Phone key'), findsOneWidget);
      expect(find.textContaining('Mac mini'), findsOneWidget);
      expect(find.textContaining('"sysop"'), findsOneWidget);
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
    });

    testWidgets('says when it is not a login, and can be denied', (
      tester,
    ) async {
      final answer = await open(
        tester,
        const KeyUseRequest(keyName: 'k', machine: 'm', forwarded: true),
      );
      expect(find.textContaining("isn't an SSH login"), findsOneWidget);
      await tester.tap(find.text('Deny'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
    });

    testWidgets('gives up after a minute', (tester) async {
      final answer = await open(tester, login);
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(find.text('Approve'), findsNothing);
      expect(await answer, isFalse);
    });
  });
}
