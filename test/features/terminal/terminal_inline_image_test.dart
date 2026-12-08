import 'dart:convert';

import 'package:conduit/features/local_shell/data/local_shell_helpers.dart';
import 'package:conduit/features/terminal/domain/terminal_inline_image.dart';
import 'package:conduit/features/terminal/presentation/terminal_session_controller.dart';
import 'package:conduit/features/terminal/presentation/widgets/inline_image_viewer.dart';
import 'package:conduit/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_doubles.dart';

// A 1x1 PNG, exactly as the bundled imgcat script prints "my plot.png".
const _pngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC';
const _imgcatOutput =
    '\x1b]1337;File=name=bXkgcGxvdC5wbmc=;size=69;inline=1:$_pngBase64\x07\n';

void main() {
  group('TerminalInlineImage.tryParseOsc', () {
    test('parses an inline image with its name', () {
      final image = TerminalInlineImage.tryParseOsc('1337', [
        'File=name=bXkgcGxvdC5wbmc=',
        'size=69',
        'inline=1:$_pngBase64',
      ]);
      expect(image, isNotNull);
      expect(image!.name, 'my plot.png');
      expect(image.bytes, base64.decode(_pngBase64));
    });

    test('accepts an image without a name', () {
      final image = TerminalInlineImage.tryParseOsc('1337', [
        'File=inline=1:$_pngBase64',
      ]);
      expect(image?.name, isNull);
      expect(image?.bytes.length, 69);
    });

    test('ignores downloads, other OSCs and bad data', () {
      expect(
        TerminalInlineImage.tryParseOsc('1337', ['File=name=eA==:$_pngBase64']),
        isNull,
      );
      expect(TerminalInlineImage.tryParseOsc('1337', ['SetMark']), isNull);
      expect(TerminalInlineImage.tryParseOsc('7', ['file://host/']), isNull);
      expect(
        TerminalInlineImage.tryParseOsc('1337', ['File=inline=1:%%%']),
        isNull,
      );
    });
  });

  test('the session emits images written to the terminal (#170)', () async {
    final controller = TerminalSessionController(
      host: buildHost('images'),
      repository: ImmediateTerminalRepository(TrackableTerminalSession()),
    );
    addTearDown(controller.dispose);
    final images = <TerminalInlineImage>[];
    final subscription = controller.inlineImages.listen(images.add);
    addTearDown(subscription.cancel);

    // Split mid-sequence, as it arrives over the network.
    const half = _imgcatOutput.length ~/ 2;
    controller.terminal
      ..write('before\r\n')
      ..write(_imgcatOutput.substring(0, half))
      ..write(_imgcatOutput.substring(half));
    await Future<void>.delayed(Duration.zero);

    expect(images, hasLength(1));
    expect(images.single.name, 'my plot.png');
  });

  test('imgcat helper is a POSIX sh script with the Conduit marker', () {
    expect(imgcatScript, startsWith('#!/bin/sh\n# Installed by Conduit'));
    expect(
      imgcatScript,
      contains(r"printf '\033]1337;File=name=%s;size=%s;inline=1:'"),
    );
  });

  testWidgets('viewer swaps in new images and closes', (tester) async {
    final first = TerminalInlineImage(
      bytes: base64.decode(_pngBase64),
      name: 'first.png',
    );
    final current = ValueNotifier(first);
    addTearDown(current.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showInlineImageViewer(context, current),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('first.png'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    current.value = TerminalInlineImage(bytes: first.bytes, name: 'second.png');
    await tester.pump();
    expect(find.text('second.png'), findsOneWidget);
    expect(find.text('first.png'), findsNothing);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('second.png'), findsNothing);
  });
}
