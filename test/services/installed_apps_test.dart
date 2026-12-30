import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/installed_apps.dart';

/// Android's side: what Windows answers is in `windows_apps_test.dart`.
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

  test('list reads each app, which a tunnel knows by its package', () async {
    answer(
      (_) => [
        {'package': 'com.bank', 'name': 'Bank'},
      ],
    );

    final app = (await apps.list()).single;

    expect(app.id, 'com.bank');
    expect(app.name, 'Bank');
    expect(app.programs, ['com.bank']);
  });

  test('programs asks for the packages and returns the ones found', () async {
    answer((_) => ['com.bank']);

    expect(await apps.programs(['com.bank', 'com.gone']), {
      'com.bank': ['com.bank'],
    });
    expect(calls.single.arguments, {
      'packages': ['com.bank', 'com.gone'],
    });
  });

  test('icon is null for an app that is gone', () async {
    answer((_) => null);

    const gone = InstalledApp(id: 'com.gone', name: 'Gone');
    expect(await apps.icon(gone, size: 96), isNull);
    expect(calls.single.arguments, {'package': 'com.gone', 'size': 96});
  });
}
