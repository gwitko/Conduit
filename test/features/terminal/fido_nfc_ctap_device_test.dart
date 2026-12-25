import 'dart:convert';

import 'package:conduit/features/terminal/data/fido_nfc_ctap_device.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mimics how flutter_nfc_kit 3.6.2 tracks its reader session on iOS: a poll
/// that fails while connecting to the tag keeps the session, and only `finish`
/// releases it.
class _FakeNfcReader {
  bool sessionActive = false;
  int finishCalls = 0;
  String? lastErrorMessage;

  PlatformException? connectError;
  PlatformException? selectError;
  PlatformException? finishError;
  List<int> selectResponse = const [0x90, 0x00];

  Future<Object?> handle(MethodCall call) async {
    switch (call.method) {
      case 'poll':
        if (sessionActive) {
          throw PlatformException(
            code: '406',
            message: 'Cannot invoke poll in a active session',
          );
        }
        sessionActive = true;
        final error = connectError;
        if (error != null) throw error;
        return jsonEncode({
          'type': 'iso7816',
          'standard': 'ISO 14443-4 (Type A)',
          'id': '00',
        });
      case 'transceive':
        final error = selectError;
        if (error != null) throw error;
        return Uint8List.fromList(selectResponse);
      case 'finish':
        finishCalls++;
        final arguments = call.arguments as Map<Object?, Object?>;
        lastErrorMessage = arguments['iosErrorMessage'] as String?;
        final error = finishError;
        if (error != null) throw error;
        sessionActive = false;
        return null;
    }
    throw MissingPluginException(call.method);
  }
}

Matcher _platformError(String code) =>
    throwsA(isA<PlatformException>().having((e) => e.code, 'code', code));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_nfc_kit/method');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _FakeNfcReader reader;

  setUp(() {
    reader = _FakeNfcReader();
    messenger.setMockMethodCallHandler(channel, reader.handle);
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('scans again after connecting to the key failed', () async {
    reader.connectError = PlatformException(code: '500');
    await expectLater(FidoNfcCtapDevice.pollAndSelect(), _platformError('500'));
    expect(reader.sessionActive, isFalse);
    expect(reader.lastErrorMessage, contains('interrupted'));

    reader.connectError = null;
    expect(await FidoNfcCtapDevice.pollAndSelect(), isA<FidoNfcCtapDevice>());
  });

  test('scans again after the key moved away during applet select', () async {
    reader.selectError = PlatformException(code: '500');
    await expectLater(FidoNfcCtapDevice.pollAndSelect(), _platformError('500'));
    expect(reader.sessionActive, isFalse);

    reader.selectError = null;
    expect(await FidoNfcCtapDevice.pollAndSelect(), isA<FidoNfcCtapDevice>());
  });

  test('scans again after a tag without the FIDO applet', () async {
    reader.selectResponse = const [0x6A, 0x82];
    await expectLater(
      FidoNfcCtapDevice.pollAndSelect(),
      throwsA(isA<FormatException>()),
    );
    expect(reader.sessionActive, isFalse);
    expect(reader.lastErrorMessage, contains('6a82'));

    reader.selectResponse = const [0x90, 0x00];
    expect(await FidoNfcCtapDevice.pollAndSelect(), isA<FidoNfcCtapDevice>());
  });

  test('leaves a scan that is already running alone', () async {
    reader.sessionActive = true;
    await expectLater(FidoNfcCtapDevice.pollAndSelect(), _platformError('406'));
    expect(reader.sessionActive, isTrue);
    expect(reader.finishCalls, 0);
  });

  test('keeps the session open when the key was opened', () async {
    await FidoNfcCtapDevice.pollAndSelect();
    expect(reader.sessionActive, isTrue);
    expect(reader.finishCalls, 0);
  });

  test('reports the original error when releasing fails too', () async {
    reader.connectError = PlatformException(code: '500');
    reader.finishError = PlatformException(code: '503');
    await expectLater(FidoNfcCtapDevice.pollAndSelect(), _platformError('500'));
  });
}
