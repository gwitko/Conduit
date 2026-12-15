import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/data/ssh_client_factory.dart';
import 'package:conduit/features/terminal/domain/ssh_password_interaction.dart';
// SSHUserInfoRequest is not exported by package:dartssh2.
// ignore: implementation_imports
import 'package:dartssh2/src/ssh_userauth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

// Servers with a password plus a second factor over keyboard-interactive
// (e.g. PAM with pam_google_authenticator) ask for the password and then a
// one-time code. The saved password must answer only the password prompt;
// the code has to come from the user.
void main() {
  SavedHost passwordHost({
    String password = 'pw',
    String username = 'root',
    String host = 'example.com',
  }) => SavedHost(
    id: 'id',
    name: 'Host',
    host: host,
    port: 22,
    username: username,
    authMethod: SshAuthMethod.password,
    password: password,
  );

  SSHUserInfoRequest round(List<SSHUserInfoPrompt> prompts) =>
      SSHUserInfoRequest('', '', prompts);

  SSHUserInfoPrompt hidden(String text) => SSHUserInfoPrompt(text, false);

  ({SshClientFactory factory, List<SshPasswordPromptRequest> requests})
  recordingFactory([String answer = '123456']) {
    final requests = <SshPasswordPromptRequest>[];
    final factory = SshClientFactory(
      NoopVerifier(),
      passwordPrompt: (request) async {
        requests.add(request);
        return answer;
      },
    );
    return (factory: factory, requests: requests);
  }

  group('SshClientFactory password with a second factor', () {
    test('asks for the code after the password in a later round', () async {
      final (:factory, :requests) = recordingFactory();
      final handler = factory.userInfoRequestForTesting(passwordHost())!;

      expect(await handler(round([hidden('Password: ')])), ['pw']);
      expect(requests, isEmpty);
      expect(await handler(round([hidden('Verification code: ')])), [
        '123456',
      ]);
      expect(requests.single.prompt, 'Verification code: ');
      expect(requests.single.echo, isFalse);
      expect(requests.single.afterKey, isFalse);
    });

    test('asks for the code in the same round as the password', () async {
      final (:factory, :requests) = recordingFactory();
      final handler = factory.userInfoRequestForTesting(passwordHost())!;

      expect(
        await handler(
          round([hidden('Password:'), hidden('Verification code:')]),
        ),
        ['pw', '123456'],
      );
      expect(requests.map((request) => request.prompt), [
        'Verification code:',
      ]);
    });

    test('keeps the password for its prompt when the code comes first', () async {
      final (:factory, :requests) = recordingFactory();
      final handler = factory.userInfoRequestForTesting(passwordHost())!;

      expect(await handler(round([hidden('Verification code:')])), ['123456']);
      expect(await handler(round([hidden('Password:')])), ['pw']);
      expect(requests, hasLength(1));
    });

    for (final prompt in [
      'Enter PASSCODE:',
      "One-time password (OATH) for `root':",
      'Duo two-factor login for root',
      'Token:',
      'OTP: ',
    ]) {
      test('treats "$prompt" as a one-time code', () async {
        final (:factory, :requests) = recordingFactory();
        final handler = factory.userInfoRequestForTesting(passwordHost())!;

        expect(await handler(round([hidden(prompt)])), ['123456']);
        expect(requests, hasLength(1));
      });
    }

    for (final (:username, :host, :prompt) in [
      (username: 'pin', host: 'example.com', prompt: 'Password for pin@box:'),
      (username: 'token', host: 'example.com', prompt: '(token) Password:'),
      (username: 'root', host: 'code.example', prompt: 'code.example password:'),
    ]) {
      test('a "$prompt" prompt for $username@$host is the password', () async {
        final (:factory, :requests) = recordingFactory();
        final handler = factory.userInfoRequestForTesting(
          passwordHost(username: username, host: host),
        )!;

        expect(await handler(round([hidden(prompt)])), ['pw']);
        expect(requests, isEmpty);
      });
    }

    test('a code prompt naming a "pin" account still asks', () async {
      final (:factory, :requests) = recordingFactory();
      final handler = factory.userInfoRequestForTesting(
        passwordHost(username: 'pin'),
      )!;

      expect(await handler(round([hidden('Verification code for pin:')])), [
        '123456',
      ]);
      expect(requests, hasLength(1));
    });

    test('sends the saved password only once per connection', () async {
      final (:factory, :requests) = recordingFactory('typed');
      final handler = factory.userInfoRequestForTesting(passwordHost())!;

      expect(await handler(round([hidden('Password:')])), ['pw']);
      // A later password prompt in the same exchange, such as a change after
      // expiry, cannot take the saved password again.
      expect(await handler(round([hidden('Password:')])), ['typed']);
      expect(requests, hasLength(1));
    });

    test('asks for visible prompts', () async {
      final (:factory, :requests) = recordingFactory('1');
      final handler = factory.userInfoRequestForTesting(passwordHost())!;

      expect(
        await handler(
          round([
            hidden('Password:'),
            SSHUserInfoPrompt('Passcode or option (1-3): ', true),
          ]),
        ),
        ['pw', '1'],
      );
      expect(requests.single.echo, isTrue);
    });

    test('asks for the password when none is saved', () async {
      final (:factory, :requests) = recordingFactory('typed');
      final handler = factory.userInfoRequestForTesting(
        passwordHost(password: ''),
      )!;

      expect(await handler(round([hidden('Password:')])), ['typed']);
      expect(requests.single.prompt, 'Password:');
    });

    test('key hosts with a saved password ask for the code', () async {
      final (:factory, :requests) = recordingFactory();
      const host = SavedHost(
        id: 'id',
        name: 'Host',
        host: 'example.com',
        port: 22,
        username: 'root',
        authMethod: SshAuthMethod.privateKey,
        privateKey: 'key',
        password: 'pw',
      );
      final handler = factory.userInfoRequestForTesting(host)!;

      expect(
        await handler(
          round([hidden('Password:'), hidden('Verification code:')]),
        ),
        ['pw', '123456'],
      );
      expect(requests.single.afterKey, isTrue);
    });

    test('cancelling the code prompt aborts', () async {
      final factory = SshClientFactory(
        NoopVerifier(),
        passwordPrompt: (_) async => null,
      );
      final handler = factory.userInfoRequestForTesting(passwordHost())!;

      expect(
        await handler(
          round([hidden('Password:'), hidden('Verification code:')]),
        ),
        isNull,
      );
    });
  });
}
