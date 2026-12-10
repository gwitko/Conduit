import 'package:conduit/features/sftp/presentation/sftp_browser_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

class Session extends FakeSftpSession {
  Session()
    : super(home: '/home/user', tree: {'/home/user': [], '/incoming': []});
  final resolved = <String>[];
  @override
  Future<String> resolve(String path) {
    resolved.add(path);
    return super.resolve(path);
  }
}

void main() {
  for (final folder in ['', ' /incoming ']) {
    test('starting folder "$folder" uses the expected server path', () async {
      final session = Session();
      final controller = SftpBrowserController(
        host: buildHost('files').copyWith(sftpStartDirectory: folder),
        repository: FakeSftpRepository(session),
        fileExport: RecordingFileExport(),
      );
      await controller.connect();
      expect(controller.status, SftpBrowserStatus.ready);
      expect(controller.path, folder.isEmpty ? '/home/user' : '/incoming');
      expect(session.resolved, folder.isEmpty ? ['.'] : isEmpty);
      controller.dispose();
    });
  }
}
