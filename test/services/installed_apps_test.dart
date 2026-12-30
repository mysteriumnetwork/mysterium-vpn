import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/installed_apps.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('network.mysterium/installed_apps');
  const apps = InstalledApps();

  late List<MethodCall> calls;

  void answer(Object? Function(MethodCall) reply) {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        return reply(call);
      },
    );
  }

  test('launchable reads each app', () async {
    answer(
      (_) => [
        {'package': 'com.bank', 'name': 'Bank'},
      ],
    );

    final app = (await apps.launchable()).single;

    expect(app.packageName, 'com.bank');
    expect(app.name, 'Bank');
  });

  test('installed passes the packages and returns the ones found', () async {
    answer((_) => ['com.bank']);

    expect(await apps.installed(['com.bank', 'com.gone']), ['com.bank']);
    expect(calls.single.arguments, {
      'packages': ['com.bank', 'com.gone'],
    });
  });

  test('icon is null for an app that is gone', () async {
    answer((_) => null);

    expect(await apps.icon('com.gone', size: 96), isNull);
    expect(calls.single.arguments, {'package': 'com.gone', 'size': 96});
  });
}
