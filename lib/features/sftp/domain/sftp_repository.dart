import 'package:conduit/features/hosts/domain/saved_host.dart';
import 'package:conduit/features/sftp/domain/sftp_session.dart';

/// Startup milestones, without credentials or protocol payloads.
enum SftpConnectionStage {
  connecting,
  authenticating,
  openingSftp,
  awaitingSftpVersion,
  subsystemAccepted,
  subsystemRejected,
  receivingSftpData,
  sftpChannelClosed,
  resolvingDirectory,
  listingDirectory,
}

abstract class SftpRepository {
  /// [cancelled] completes when the caller abandons the attempt. Implementations
  /// should close partially opened connections, including during authentication.
  Future<SftpSession> connect(
    SavedHost host, {
    SftpProgressCallback? onProgress,
    Future<void>? cancelled,
  });
}

typedef SftpProgressCallback = void Function(SftpConnectionStage stage);
