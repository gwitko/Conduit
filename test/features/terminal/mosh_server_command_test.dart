import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/data/mosh_terminal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const host = SavedHost(
    id: 'h',
    name: 'box',
    host: 'example.com',
    port: 22,
    username: 'me',
    authMethod: SshAuthMethod.password,
    useMosh: true,
    moshPorts: '60001:60005',
  );

  test('builds the default command from locale and ports', () {
    final command = moshServerCommand(host);
    expect(command, contains('mosh-server new'));
    expect(command, contains('-p 60001:60005'));
    expect(command, contains('C.UTF-8'));
  });

  test('a custom command is run verbatim (#173)', () {
    const custom =
        'COLORTERM=truecolor mosh-server new -s -l LANG=en_US.UTF-8 -p 60001:60005';
    expect(
      moshServerCommand(host.copyWith(moshCommand: '  $custom  ')),
      custom,
    );
  });

  test('the custom command survives a JSON round trip', () {
    final restored = SavedHost.fromJson(
      host.copyWith(moshCommand: 'mosh-server new').toJson(),
    );
    expect(restored.moshCommand, 'mosh-server new');
    expect(SavedHost.fromJson(const {'id': 'x'}).moshCommand, '');
  });
}
