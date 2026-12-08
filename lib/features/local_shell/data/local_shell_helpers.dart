import 'dart:io';

import 'package:path/path.dart' as p;

/// Marks helper scripts Conduit owns, so it never overwrites the user's own.
const _marker = '# Installed by Conduit';

/// `imgcat FILE...`: shows images in Conduit's image viewer through the
/// iTerm2 inline image sequence (#170).
const imgcatScript =
    '''#!/bin/sh
$_marker: shows images in Conduit's viewer. Usage: imgcat FILE...
if [ \$# -eq 0 ]; then
  echo "usage: imgcat FILE..." >&2
  exit 2
fi
status=0
for f in "\$@"; do
  if [ ! -r "\$f" ]; then
    echo "imgcat: cannot read \$f" >&2
    status=1
    continue
  fi
  name=\$(basename -- "\$f" | tr -d '\\n' | base64 | tr -d '\\n')
  size=\$(wc -c < "\$f" | tr -d ' ')
  printf '\\033]1337;File=name=%s;size=%s;inline=1:' "\$name" "\$size"
  base64 < "\$f" | tr -d '\\n'
  printf '\\a\\n'
done
exit \$status
''';

/// Puts Conduit's helper commands into the rootfs at [rootfsDir]. Best
/// effort: a failure here must never stop the shell from starting.
Future<void> installLocalShellHelpers(String rootfsDir) async {
  try {
    await _install(
      p.join(rootfsDir, 'usr', 'local', 'bin', 'imgcat'),
      imgcatScript,
    );
  } on Object {
    // Read-only or odd rootfs: the shell still works without helpers.
  }
}

Future<void> _install(String path, String contents) async {
  final file = File(path);
  if (file.existsSync()) {
    final existing = await file.readAsString();
    if (existing == contents || !existing.contains(_marker)) return;
  }
  await file.parent.create(recursive: true);
  await file.writeAsString(contents, flush: true);
  await Process.run('chmod', ['755', path]);
}
