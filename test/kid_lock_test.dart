import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/parent/kid_lock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(KidLock.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('locks, unlocks and quits through the runner on a computer', () async {
    final lock = KidLock(supported: true);
    await lock.setLocked(true);
    await lock.setLocked(false);
    await lock.quit();
    expect(calls.map((c) => '${c.method}:${c.arguments}'), [
      'setLocked:true',
      'setLocked:false',
      'quit:null',
    ]);
  });

  test('does nothing on phones, tablets and the web', () async {
    final lock = KidLock(supported: false);
    await lock.setLocked(true);
    await lock.quit();
    expect(calls, isEmpty);
  });

  test('an older runner without the lock is not an error', () async {
    messenger.setMockMethodCallHandler(channel, null);
    await KidLock(supported: true).setLocked(true);
  });
}
