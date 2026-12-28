import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:mysterium_vpn/services/data/local/local_db_service.dart';

void main() {
  late Directory documents;
  late Directory appData;

  setUp(() async {
    documents = await Directory.systemTemp.createTemp('documents_');
    appData = await Directory.systemTemp.createTemp('app_data_');
  });

  tearDown(() async {
    await Hive.close();
    await documents.delete(recursive: true);
    await appData.delete(recursive: true);
  });

  Future<void> copy() =>
      LocalDBService.copyUserDataOnce(from: () async => documents, to: appData.path);

  File box(Directory dir) => File('${dir.path}/user_data.hive');

  group('copyUserDataOnce', () {
    test('copies the box with its data', () async {
      Hive.init(documents.path);
      await (await Hive.openBox<String>('user_data')).put('protocol', 'wireguard');
      await Hive.close();

      await copy();

      Hive.init(appData.path);
      expect((await Hive.openBox<String>('user_data')).get('protocol'), 'wireguard');
    });

    test('copies only once, without looking up Documents again', () async {
      box(documents).writeAsStringSync('settings');
      await copy();
      box(appData).writeAsStringSync('changed since');

      await LocalDBService.copyUserDataOnce(
        from: () => fail('Documents looked up again'),
        to: appData.path,
      );

      expect(box(appData).readAsStringSync(), 'changed since');
    });

    test('retries a failed copy, replacing the box that launch created', () async {
      box(documents).writeAsStringSync('settings');
      appData.deleteSync();
      await expectLater(copy(), throwsA(isA<FileSystemException>()));
      appData.createSync();
      box(appData).writeAsStringSync('empty');

      await copy();

      expect(box(appData).readAsStringSync(), 'settings');
    });

    test('creates no box that was never written', () async {
      await copy();

      expect(box(appData).existsSync(), isFalse);
    });
  });
}
