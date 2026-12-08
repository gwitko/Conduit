import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/terminal/domain/ssh_terminal_session.dart';

abstract interface class SshTerminalRepository {
  /// Opens a session. [onBanner] receives messages the server shows before
  /// login, such as Tailscale's sign-in link (#152).
  Future<SshTerminalSession> connect(
    SavedHost host, {
    required int columns,
    required int rows,
    void Function(String banner)? onBanner,
  });
}
