import 'package:conduit/features/hosts/presentation/ssh_link_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(SshLinkController.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  void mockPending(List<String> links) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takePendingLinks') {
        return links;
      }
      return null;
    });
  }

  test('collects links delivered while the app was starting', () async {
    mockPending(['ssh://alice@example.com:2222']);
    final controller = SshLinkController();

    await controller.start();

    final target = controller.takePending();
    expect(target?.host, 'example.com');
    expect(target?.port, 2222);
    expect(controller.hasPending, isFalse);
  });

  test('queues live links until they are taken', () async {
    mockPending(const []);
    final controller = SshLinkController();
    await controller.start();
    var notifications = 0;
    controller.addListener(() => notifications++);

    await messenger.handlePlatformMessage(
      SshLinkController.channelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('link', 'ssh://bob@build.example.com/#Build%20box'),
      ),
      (_) {},
    );

    expect(notifications, 1);
    final target = controller.takePending();
    expect(target?.username, 'bob');
    expect(target?.name, 'Build box');
    expect(controller.hasPending, isFalse);
  });

  test('keeps the order links were received in', () async {
    mockPending(['ssh://one.example.com', 'ssh://two.example.com']);
    final controller = SshLinkController();

    await controller.start();

    expect(controller.takePending()?.host, 'one.example.com');
    expect(controller.takePending()?.host, 'two.example.com');
  });

  test('drops links it cannot parse', () async {
    mockPending(['not a link', 'http://example.com']);
    final controller = SshLinkController();

    await controller.start();

    expect(controller.hasPending, isFalse);
    expect(controller.takePending(), isNull);
  });

  test('returns null when nothing is queued', () async {
    mockPending(const []);
    final controller = SshLinkController();

    await controller.start();

    expect(controller.takePending(), isNull);
  });

  test('start can be called more than once', () async {
    mockPending(['ssh://example.com']);
    final controller = SshLinkController();

    await controller.start();
    await controller.start();

    expect(controller.takePending()?.host, 'example.com');
    expect(controller.takePending(), isNull);
  });

  test('survives a channel that is missing', () async {
    final controller = SshLinkController(const MethodChannel('conduit/none'));

    await controller.start();

    expect(controller.hasPending, isFalse);
  });
}
